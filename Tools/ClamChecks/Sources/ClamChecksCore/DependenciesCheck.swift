import Foundation

/// Violations that a repository check found, together with what it could not look at. The run
/// prints the violations, reports each problem on standard error and exits with status 2, the way
/// it does for a file of the set that cannot be read.
struct PartialResult: Error {
  let violations: [Violation]
  let problems: [any Error]
}

/// The check `dependencies`: every package that a manifest or the Xcode project names by a URL or
/// by a registry identity, and every binary target of a manifest, is listed in
/// `Config/allowed-dependencies.txt`. A package named by a path that leads outside the repository
/// fails and cannot be listed; a package named by a path inside it is no dependency.
///
/// What it reads: the manifest of the tool, every `Packages/<name>/Package.swift` and the project
/// file, when they are in the checked set. It reads nothing below `Tools/ClamChecks/Tests`.
/// Spec: docs/specs/E-01-project-skeleton.md, "Checks".
struct DependenciesCheck: RepositoryCheck {
  let name = "dependencies"

  static let listPath = "Config/allowed-dependencies.txt"
  static let projectPath = "Clam.xcodeproj/project.pbxproj"
  static let toolManifestPath = "Tools/ClamChecks/Package.swift"

  func violations(in file: CheckedFile) throws -> [Violation] {
    []
  }

  func violations(in repository: GitRepository) throws -> [Violation] {
    let paths = Set(try repository.listPaths().map { String(decoding: $0, as: UTF8.self) })
    let allowed = try Self.allowedEntries(in: repository, paths: paths)

    var violations: [Violation] = []
    var problems: [any Error] = []
    let manifests = paths.filter(Self.isManifest).sorted()
    var scratch: String?
    defer {
      if let scratch {
        try? FileManager.default.removeItem(atPath: scratch)
      }
    }
    if !manifests.isEmpty {
      scratch = try PackageManifest.makeScratchFolder(
        command: name, environment: repository.environment)
    }

    for path in manifests {
      do {
        guard let file = try Self.regularFile(path, in: repository), let scratch else {
          continue
        }
        let folder = LexicalPath.resolve(
          String(path.dropLast("Package.swift".count)), against: repository.root)
        let dump = try PackageManifest.dump(
          folder: folder, path: file.path, root: repository.root, scratch: scratch,
          environment: repository.environment)
        let declared = try PackageManifest.declaredDependencies(in: dump, path: file.path)
        violations += judge(declared, in: file.path, folder: folder, allowed, repository)
      } catch {
        problems.append(error)
      }
    }

    if paths.contains(Self.projectPath) {
      do {
        if let file = try Self.regularFile(Self.projectPath, in: repository),
          let content = try file.textContent()
        {
          let declared = try ProjectFile.declaredDependencies(
            content: content, path: file.path, folder: repository.root)
          violations += judge(declared, in: file.path, folder: repository.root, allowed, repository)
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

  /// The entries of the list: every line that is neither empty nor a comment, as written. A list
  /// that is missing, or that is not a regular text file, has no entry.
  private static func allowedEntries(in repository: GitRepository, paths: Set<String>) throws
    -> Set<String>
  {
    guard paths.contains(listPath), let file = try regularFile(listPath, in: repository),
      let content = try file.textContent()
    else {
      return []
    }
    let lines = String(decoding: content, as: UTF8.self).split(
      separator: "\n", omittingEmptySubsequences: true)
    return Set(lines.filter { !$0.hasPrefix("#") }.map(String.init))
  }

  /// `Packages/<name>/Package.swift`, and the manifest of the tool.
  private static func isManifest(_ path: String) -> Bool {
    if path == toolManifestPath {
      return true
    }
    let parts = path.split(separator: "/", omittingEmptySubsequences: false)
    return parts.count == 3 && parts[0] == "Packages" && !parts[1].isEmpty
      && parts[2] == "Package.swift"
  }

  private static func regularFile(_ path: String, in repository: GitRepository) throws
    -> CheckedFile?
  {
    guard
      let file = try CheckedFile.inspect(root: repository.root, pathBytes: Array(path.utf8)),
      case .regular = file.kind
    else {
      return nil
    }
    return file
  }

  /// One violation for each dependency that the list does not allow. `folder` is the folder of
  /// the manifest, or the folder of the project, which paths are resolved against.
  private func judge(
    _ declared: [DeclaredDependency], in path: String, folder: String, _ allowed: Set<String>,
    _ repository: GitRepository
  ) -> [Violation] {
    let list = Self.listPath
    let realRoot = URL(fileURLWithPath: repository.root).resolvingSymlinksInPath().path
    return declared.compactMap { dependency in
      let message: String
      switch dependency {
      case .remotePackage(let url):
        guard !allowed.contains(url) else {
          return nil
        }
        message = "package \(url) is not listed in \(list)"
      case .registryPackage(let identity):
        guard !allowed.contains(identity) else {
          return nil
        }
        message = "package \(identity) (a registry identity) is not listed in \(list)"
      case .binaryTargetByURL(let target, let url):
        guard !allowed.contains(url) else {
          return nil
        }
        message = "binary target \(target) at \(url): the URL is not listed in \(list)"
      case .binaryTargetByPath(let target, let binaryPath):
        guard !allowed.contains(target) else {
          return nil
        }
        message =
          "binary target \(target) at the path \(binaryPath): the name \(target) is not listed in "
          + list
      case .localPackage(let location):
        if LexicalPath.isInside(location, root: repository.root)
          || LexicalPath.isInside(location, root: realRoot)
        {
          return nil
        }
        // A path that climbs to the root of the file system was declared absolute: show it so.
        let relative = LexicalPath.relative(from: folder, to: location)
        let climbs = relative.split(separator: "/").prefix { $0 == ".." }.count
        let depth = LexicalPath.normalize(folder).split(separator: "/").count
        let shown = climbs >= depth ? location : relative
        message = "package at the path \(shown) leads outside the repository and cannot be listed"
      }
      return Violation(path: path, position: nil, check: name, message: message)
    }
  }
}
