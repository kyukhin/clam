import Foundation

/// A target of a package, with the targets it depends on, as the check `boundaries` sees it. The
/// targets of the packages under `Packages/` are held to the rules; the targets of other packages
/// of the repository, which a manifest names by a path, only make up the closure.
struct BoundaryTarget {
  let name: String
  let isTest: Bool
  /// True for a target of a package under `Packages/`.
  let held: Bool
  /// The manifest of its package, relative to the root of the repository.
  let manifestPath: String
  /// The indexes of the targets it depends on, in the list that holds it.
  let dependencies: [Int]
  /// The folders and files, relative to the root of the repository, that hold its sources.
  let sourcePaths: [String]

  var label: String {
    (isTest ? "test target " : "target ") + name
  }
}

/// One entry of the `dependencies` of a target in the output of `dump-package`.
enum TargetDependency: Equatable {
  case target(String)
  /// A name that is a target of the package or, failing that, a product of a package it names.
  case byName(String)
  case product(name: String, package: String?)
}

/// A package read with `swift package dump-package`.
struct LoadedPackage {
  struct Target {
    let name: String
    let isTest: Bool
    let path: String?
    let sources: [String]
    let dependencies: [TargetDependency]
  }

  /// Relative to the root of the repository.
  let folder: String
  let manifestPath: String
  let name: String
  /// True for a package under `Packages/`.
  let held: Bool
  let targets: [Target]
  /// The targets of each product, by the name of the product.
  let products: [String: [String]]
  /// The packages of the repository that the manifest names by a path, as folders relative to the
  /// root of the repository.
  let localPackages: [String]

  /// The name that SwiftPM gives a package named by a path: the last component, in lower case.
  var identity: String {
    folder.split(separator: "/").last.map { $0.lowercased() } ?? ""
  }
}

enum BoundaryPackages {
  /// Reads the packages under `Packages/` that `manifests` name, and every package of the
  /// repository that they name by a path, with `swift package dump-package`. A manifest that
  /// cannot be read is a problem and the package is left out. A package named by a path whose
  /// `Package.swift` is not in the checked set (`checkedPaths`, git's list: a file that git
  /// ignores is not in it) is no package: the check runs no code of a file outside the set.
  static func load(
    manifests: [String], checkedPaths: Set<String>, in repository: GitRepository, scratch: String,
    problems: inout [any Error]
  ) -> [LoadedPackage] {
    var loaded: [LoadedPackage] = []
    var seen: Set<String> = []
    var queue: [(folder: String, held: Bool)] = manifests.map {
      (String($0.dropLast("/Package.swift".count)), true)
    }
    while !queue.isEmpty {
      let item = queue.removeFirst()
      guard seen.insert(item.folder).inserted else {
        continue
      }
      do {
        guard checkedPaths.contains(item.folder + "/Package.swift"),
          let package = try read(folder: item.folder, held: item.held, repository, scratch)
        else {
          continue
        }
        loaded.append(package)
        queue += package.localPackages.map { ($0, false) }
      } catch {
        problems.append(error)
      }
    }
    return loaded
  }

  private static func read(
    folder: String, held: Bool, _ repository: GitRepository, _ scratch: String
  ) throws -> LoadedPackage? {
    let manifestPath = folder + "/Package.swift"
    guard
      let file = try CheckedFile.inspect(
        root: repository.root, pathBytes: Array(manifestPath.utf8)),
      case .regular = file.kind
    else {
      return nil
    }
    let absolute = LexicalPath.resolve(folder, against: repository.root)
    let dump = try PackageManifest.dump(
      folder: absolute, path: manifestPath, root: repository.root, scratch: scratch,
      environment: repository.environment)
    let declared = try PackageManifest.declaredDependencies(in: dump, path: manifestPath)
    var local: [String] = []
    for case .localPackage(let location) in declared {
      if let relative = relativeFolder(of: location, in: repository), !local.contains(relative) {
        local.append(relative)
      }
    }
    var products: [String: [String]] = [:]
    for product in dump["products"] as? [[String: Any]] ?? [] {
      if let name = product["name"] as? String {
        products[name] = product["targets"] as? [String] ?? []
      }
    }
    var targets: [LoadedPackage.Target] = []
    for target in dump["targets"] as? [[String: Any]] ?? [] {
      guard let name = target["name"] as? String else {
        throw ToolError(description: "\(manifestPath): a target has no name")
      }
      targets.append(
        LoadedPackage.Target(
          name: name, isTest: target["type"] as? String == "test",
          path: target["path"] as? String, sources: target["sources"] as? [String] ?? [],
          dependencies: dependencies(of: target)))
    }
    return LoadedPackage(
      folder: folder, manifestPath: manifestPath, name: dump["name"] as? String ?? "",
      held: held, targets: targets, products: products, localPackages: local)
  }

  /// The folder of a package that `dump-package` names by an absolute path, relative to the root of
  /// the repository, or nil when it lies outside. SwiftPM may name it from the real path of the
  /// root, so both the root as git gives it and its real path are tried.
  private static func relativeFolder(of location: String, in repository: GitRepository) -> String? {
    let realRoot = URL(fileURLWithPath: repository.root).resolvingSymlinksInPath().path
    for root in [repository.root, realRoot] where LexicalPath.isInside(location, root: root) {
      let relative = LexicalPath.relative(from: root, to: location)
      return relative == "." ? nil : relative
    }
    return nil
  }

  private static func dependencies(of target: [String: Any]) -> [TargetDependency] {
    var found: [TargetDependency] = []
    for entry in target["dependencies"] as? [[String: Any]] ?? [] {
      if let values = entry["target"] as? [Any], let name = values.first as? String {
        found.append(.target(name))
      } else if let values = entry["byName"] as? [Any], let name = values.first as? String {
        found.append(.byName(name))
      } else if let values = entry["product"] as? [Any], let name = values.first as? String {
        found.append(
          .product(name: name, package: values.count > 1 ? values[1] as? String : nil))
      }
    }
    return found
  }

  // MARK: The graph

  /// Every target of the packages, with its dependencies resolved to other targets. A dependency
  /// that names nothing the packages hold (a package that is not in the repository, a system
  /// library) is left out.
  static func graph(of packages: [LoadedPackage]) -> [BoundaryTarget] {
    var indexes: [String: [String: Int]] = [:]
    var count = 0
    for package in packages {
      for target in package.targets {
        indexes[package.folder, default: [:]][target.name] = count
        count += 1
      }
    }
    let byFolder = Dictionary(uniqueKeysWithValues: packages.map { ($0.folder, $0) })
    var graph: [BoundaryTarget] = []
    for package in packages {
      let neighbours = package.localPackages.compactMap { byFolder[$0] }
      for target in package.targets {
        var resolved: [Int] = []
        func add(_ index: Int?) {
          if let index, !resolved.contains(index) {
            resolved.append(index)
          }
        }
        func product(_ name: String, in neighbour: LoadedPackage) {
          for targetName in neighbour.products[name] ?? [] {
            add(indexes[neighbour.folder]?[targetName])
          }
        }
        for dependency in target.dependencies {
          switch dependency {
          case .target(let name):
            add(indexes[package.folder]?[name])
          case .byName(let name):
            if let own = indexes[package.folder]?[name] {
              add(own)
            } else {
              for neighbour in neighbours {
                product(name, in: neighbour)
              }
            }
          case .product(let name, let packageName):
            for neighbour in neighbours
            where packageName.map({ named($0, neighbour) }) ?? true {
              product(name, in: neighbour)
            }
          }
        }
        graph.append(
          BoundaryTarget(
            name: target.name, isTest: target.isTest, held: package.held,
            manifestPath: package.manifestPath, dependencies: resolved,
            sourcePaths: package.held ? sourcePaths(of: target, in: package) : []))
      }
    }
    return graph
  }

  /// True when `name`, as `.product(name:package:)` writes it, names the package.
  private static func named(_ name: String, _ package: LoadedPackage) -> Bool {
    name.lowercased() == package.identity || name.lowercased() == package.name.lowercased()
  }

  /// Where the sources of a target are, as SwiftPM looks for them: its `path`, or a folder named
  /// like the target in one of the folders SwiftPM knows; `sources` narrows it to some entries.
  private static func sourcePaths(of target: LoadedPackage.Target, in package: LoadedPackage)
    -> [String]
  {
    var bases: [String]
    if let path = target.path {
      bases = [path]
    } else {
      let folders =
        target.isTest
        ? ["Tests", "Sources", "Source", "src", "srcs"] : ["Sources", "Source", "src", "srcs"]
      bases = folders.map { "\($0)/\(target.name)" }
    }
    if !target.sources.isEmpty {
      bases = bases.flatMap { base in target.sources.map { base + "/" + $0 } }
    }
    // Folded, as a path below the root: `Packages/A/Sources/../Sources/A` is `Packages/A/Sources/A`.
    return bases.map { String(LexicalPath.normalize("/" + package.folder + "/" + $0).dropFirst()) }
  }
}
