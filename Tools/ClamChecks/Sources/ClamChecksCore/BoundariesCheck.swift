import Foundation

/// The check `boundaries`: the rules of ADR-0002 about which module may depend on or import which.
/// Two passes. The first reads the manifests under `Packages/` (with `swift package dump-package`),
/// computes the dependency closure of every target and holds rules 1, 2 and 7, the mark "made for
/// tests", and the rule that a target fits a row of the layer table. The second reads every import
/// declaration of every Swift file of a target under `Packages/`, of `App/` and of `UITests/` and
/// holds the layer table, rules 3, 5 and 6, and rules 1 and 2 again.
///
/// It does not read what the targets of the Xcode project link, and it holds no closed list of the
/// frameworks a layer may use (see the spec). Spec: docs/specs/E-01-project-skeleton.md, "Checks",
/// "What `boundaries` holds".
struct BoundariesCheck: RepositoryCheck {
  let name = "boundaries"

  let table: LayerTable

  init(table: LayerTable = .adr0002) {
    self.table = table
  }

  /// The name of the app target: the module whose row holds `App/`.
  static let appModule = "Clam"
  static let appFolder = "App"
  static let uiTestsFolder = "UITests"
  /// The package that holds every module but the Telegram source (rule 7).
  static let mainPackageFolder = "Packages/ClamKit"
  static let manifestRule = 7

  func violations(in file: CheckedFile) throws -> [Violation] {
    []
  }

  func violations(in repository: GitRepository) throws -> [Violation] {
    let paths = try repository.listPaths().map { String(decoding: $0, as: UTF8.self) }
    let manifests = paths.filter(Self.isPackageManifest).sorted()
    var problems: [any Error] = []
    var scratch: String?
    defer {
      if let scratch {
        try? FileManager.default.removeItem(atPath: scratch)
      }
    }
    var packages: [LoadedPackage] = []
    if !manifests.isEmpty {
      let folder = try PackageManifest.makeScratchFolder(
        command: name, environment: repository.environment)
      scratch = folder
      packages = BoundaryPackages.load(
        manifests: manifests, checkedPaths: Set(paths), in: repository, scratch: folder,
        problems: &problems)
    }

    let graph = BoundaryPackages.graph(of: packages)
    let rules = BoundaryRules(
      table: table, appModule: Self.appModule,
      projectModules: Set(graph.filter(\.held).map(\.name)))
    var violations = rules.targetViolations(in: graph, check: name)
    violations += mainPackageViolations(packages)

    for path in paths where path.hasSuffix(".swift") {
      guard let subject = Self.subject(of: path, in: graph) else {
        continue
      }
      do {
        guard
          let file = try CheckedFile.inspect(root: repository.root, pathBytes: Array(path.utf8)),
          let content = try file.textContent()
        else {
          continue
        }
        for declaration in ImportScanner.scan(content) {
          for message in rules.importMessages(for: declaration, by: subject) {
            violations.append(
              Violation(
                path: path, position: .init(line: declaration.line, column: declaration.column),
                check: name, message: message))
          }
        }
      } catch {
        problems.append(error)
      }
    }

    if problems.isEmpty {
      return violations
    }
    throw PartialResult(violations: violations, problems: problems)
  }

  /// Rule 7: the manifest of `ClamKit` names no other package of `Packages/`.
  private func mainPackageViolations(_ packages: [LoadedPackage]) -> [Violation] {
    guard let main = packages.first(where: { $0.folder == Self.mainPackageFolder }) else {
      return []
    }
    return main.localPackages.compactMap { folder in
      let parts = folder.split(separator: "/")
      guard parts.count >= 2, parts[0] == "Packages",
        "Packages/" + parts[1] != Self.mainPackageFolder
      else {
        return nil
      }
      return Violation(
        path: main.manifestPath, position: nil, check: name,
        message: "rule \(Self.manifestRule) of ADR-0002: the manifest of ClamKit names the package "
          + "Packages/\(parts[1])")
    }
  }

  /// `Packages/<name>/Package.swift`.
  private static func isPackageManifest(_ path: String) -> Bool {
    let parts = path.split(separator: "/", omittingEmptySubsequences: false)
    return parts.count == 3 && parts[0] == "Packages" && !parts[1].isEmpty
      && parts[2] == "Package.swift"
  }

  /// Who a Swift file belongs to: the app, the UI tests, or the held target whose sources lie
  /// closest around it. Nil for any other file.
  private static func subject(of path: String, in graph: [BoundaryTarget]) -> BoundarySubject? {
    if path.hasPrefix(appFolder + "/") {
      return .app
    }
    if path.hasPrefix(uiTestsFolder + "/") {
      return .uiTests
    }
    var best: (target: BoundaryTarget, length: Int)?
    for target in graph where target.held {
      for source in target.sourcePaths where path == source || path.hasPrefix(source + "/") {
        if best == nil || source.count > best!.length {
          best = (target, source.count)
        }
      }
    }
    return best.map { .target(name: $0.target.name, isTest: $0.target.isTest) }
  }
}
