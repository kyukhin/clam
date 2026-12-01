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
/// fails and cannot be listed; a package named by a path inside it is no dependency, and its own
/// manifest is read like any other.
///
/// What it reads: the manifest of the tool, every `Packages/<name>/Package.swift`, the project
/// file and every package of the repository that one of these names by a path, and so on along
/// every path; a folder is read once. It reads nothing else, so nothing below
/// `Tools/ClamChecks/Tests`. It fails on what it cannot judge: a package named by a path whose
/// `Package.swift` git would not commit, a version-specific manifest next to a manifest it reads,
/// and a manifest or a project file that is a symbolic link. The one place where it looks outside
/// the checked set is the names in the folder of a manifest it reads.
/// Spec: docs/specs/E-01-project-skeleton.md, "Checks", "Which manifests `dependencies` reads".
struct DependenciesCheck: RepositoryCheck {
  let name = "dependencies"

  static let listPath = "Config/allowed-dependencies.txt"
  static let projectPath = "Clam.xcodeproj/project.pbxproj"
  static let projectFolder = "Clam.xcodeproj"
  static let toolFolder = "Tools/ClamChecks"
  /// The most manifests a run evaluates. Each folder is evaluated once, so a repository comes
  /// nowhere near it; a walk that goes on past it has lost track of what it read, and stops with
  /// a problem instead of running for ever.
  static let maximumEvaluations = 1000

  /// What a run found, and what it could not look at.
  struct Inspection {
    var violations: [Violation] = []
    var problems: [any Error] = []
    /// The folders whose manifest was evaluated, relative to the root of the repository (the
    /// root itself is the empty string), in the order they were evaluated.
    var evaluated: [String] = []
  }

  func violations(in file: CheckedFile) throws -> [Violation] {
    []
  }

  func violations(in repository: GitRepository) throws -> [Violation] {
    let inspection = try inspect(repository)
    if inspection.problems.isEmpty {
      return inspection.violations
    }
    throw PartialResult(violations: inspection.violations, problems: inspection.problems)
  }

  func inspect(_ repository: GitRepository, maximumEvaluations: Int = Self.maximumEvaluations)
    throws -> Inspection
  {
    let paths = Set(try repository.listPaths().map { String(decoding: $0, as: UTF8.self) })
    let allowed = try Self.allowedEntries(in: repository, paths: paths)
    let walk = ManifestWalk(
      check: self, repository: repository, paths: paths, allowed: allowed,
      maximumEvaluations: maximumEvaluations)
    defer {
      walk.removeScratchFolder()
    }
    walk.refuseLinkedFolders()
    walk.readProjectFile()
    walk.queueInitialPackages()
    walk.run()
    return walk.inspection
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
  /// the manifest, or the folder of the project, which paths are resolved against. A package
  /// named by a path inside the repository is no dependency: the walk reads its manifest.
  fileprivate func judge(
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

/// The walk over the manifests that `dependencies` reads: it starts from the manifest of the tool,
/// the packages under `Packages/` and the project file, and follows every package of the
/// repository that a manifest it evaluated names by a path.
private final class ManifestWalk {
  private struct Pending {
    let folder: String
    let manifest: CheckedFile
  }

  private let check: DependenciesCheck
  private let repository: GitRepository
  private let paths: Set<String>
  private let allowed: Set<String>
  private let realRoot: String
  /// The name of the manifest in each folder, as git lists it: `Package.swift`, or another
  /// spelling of it that differs by the case of the letters A to Z.
  private let manifestNames: [String: String]
  private var queue: [Pending] = []
  private var seen: Set<String> = []
  private let maximumEvaluations: Int
  private var scratch: String?
  private(set) var inspection = DependenciesCheck.Inspection()

  init(
    check: DependenciesCheck, repository: GitRepository, paths: Set<String>, allowed: Set<String>,
    maximumEvaluations: Int
  ) {
    self.check = check
    self.maximumEvaluations = maximumEvaluations
    self.repository = repository
    self.paths = paths
    self.allowed = allowed
    self.realRoot = URL(fileURLWithPath: repository.root).resolvingSymlinksInPath().path
    var spellings: [String: [String]] = [:]
    for path in paths {
      let (folder, file) = Self.split(path)
      if PackageManifest.isManifestName(file) {
        spellings[folder, default: []].append(file)
      }
    }
    manifestNames = spellings.mapValues { names in
      names.contains("Package.swift")
        ? "Package.swift" : names.sorted { $0.utf8.lexicographicallyPrecedes($1.utf8) }[0]
    }
  }

  func removeScratchFolder() {
    if let scratch {
      try? FileManager.default.removeItem(atPath: scratch)
    }
  }

  // MARK: Where the walk starts

  /// `Clam.xcodeproj` and `Tools/ClamChecks` that are symbolic links: the files below them are
  /// not in the checked set, and SwiftPM and Xcode follow the link.
  func refuseLinkedFolders() {
    for folder in [DependenciesCheck.projectFolder, DependenciesCheck.toolFolder]
    where paths.contains(folder) {
      do {
        if let file = try CheckedFile.inspect(root: repository.root, pathBytes: Array(folder.utf8)),
          file.kind == .symbolicLink
        {
          refuseLink(file)
        }
      } catch {
        inspection.problems.append(error)
      }
    }
  }

  /// Judges the project file and queues the packages it names by a path.
  func readProjectFile() {
    let path = DependenciesCheck.projectPath
    guard paths.contains(path) else {
      return
    }
    do {
      guard let file = try CheckedFile.inspect(root: repository.root, pathBytes: Array(path.utf8))
      else {
        return
      }
      if file.kind == .symbolicLink {
        refuseLink(file)
        return
      }
      guard let content = try file.textContent() else {
        return
      }
      let declared = try ProjectFile.declaredDependencies(
        content: content, path: file.path, folder: repository.root)
      inspection.violations += check.judge(
        declared, in: file.path, folder: repository.root, allowed, repository)
      follow(declared, namedBy: file.path, from: "")
    } catch {
      inspection.problems.append(error)
    }
  }

  /// Queues the manifest of the tool and of every folder `Packages/<name>/`.
  func queueInitialPackages() {
    let packages = manifestNames.keys.filter { folder in
      let parts = folder.split(separator: "/", omittingEmptySubsequences: false)
      return parts.count == 2 && parts[0] == "Packages" && !parts[1].isEmpty
    }
    for folder in [DependenciesCheck.toolFolder] + packages.sorted() {
      do {
        if let manifest = try locateManifest(in: folder) {
          enqueue(folder, manifest)
        }
      } catch {
        inspection.problems.append(error)
      }
    }
  }

  // MARK: The walk

  func run() {
    while !queue.isEmpty {
      guard inspection.evaluated.count < maximumEvaluations else {
        inspection.problems.append(
          ToolError(
            description: "the walk over the manifests evaluated \(maximumEvaluations) of them and "
              + "did not end: a folder was read more than once"))
        return
      }
      let item = queue.removeFirst()
      do {
        try process(item)
      } catch {
        inspection.problems.append(error)
      }
    }
  }

  private func process(_ item: Pending) throws {
    let folderPath = LexicalPath.resolve(item.folder, against: repository.root)
    // The names in the folder, whatever git says about them: SwiftPM takes a version-specific
    // manifest in place of `Package.swift` also when git ignores it. Nothing is evaluated here
    // then, so the result does not depend on the toolchain and no ignored file is run.
    let versionSpecific = try FileManager.default.contentsOfDirectory(atPath: folderPath)
      .filter(PackageManifest.isVersionSpecificName)
      .sorted { $0.utf8.lexicographicallyPrecedes($1.utf8) }
    for name in versionSpecific {
      inspection.violations.append(
        violation(
          Self.join(item.folder, name),
          "a version-specific manifest: SwiftPM may take it in place of Package.swift, depending "
            + "on the toolchain, so the check refuses it and evaluates no manifest in this folder"
        ))
    }
    if !versionSpecific.isEmpty {
      return
    }
    if item.manifest.kind == .symbolicLink {
      refuseLink(item.manifest)
      return
    }
    let scratch = try scratchFolder()
    let dump = try PackageManifest.dump(
      folder: folderPath, path: item.manifest.path, root: repository.root, scratch: scratch,
      environment: repository.environment)
    let declared = try PackageManifest.declaredDependencies(in: dump, path: item.manifest.path)
    inspection.evaluated.append(item.folder)
    inspection.violations += check.judge(
      declared, in: item.manifest.path, folder: folderPath, allowed, repository)
    follow(declared, namedBy: item.manifest.path, from: item.folder)
  }

  /// Queues every package of the repository that `declared` names by a path. One whose manifest
  /// is not in the checked set is a violation on the file that names it.
  private func follow(_ declared: [DeclaredDependency], namedBy path: String, from folder: String) {
    var named: Set<String> = []
    for case .localPackage(let location) in declared {
      guard let target = relativeFolder(of: location), named.insert(target).inserted else {
        continue
      }
      do {
        if let manifest = try locateManifest(in: target) {
          enqueue(target, manifest)
        } else {
          let shown = LexicalPath.relative(from: "/" + folder, to: "/" + target)
          inspection.violations.append(
            violation(
              path,
              "package at the path \(shown) has no Package.swift in the checked set: the folder "
                + "or the file is missing, git ignores the file, or the way to it passes a "
                + "symbolic link"))
        }
      } catch {
        inspection.problems.append(error)
      }
    }
  }

  private func enqueue(_ folder: String, _ manifest: CheckedFile) {
    if seen.insert(folder).inserted {
      queue.append(Pending(folder: folder, manifest: manifest))
    }
  }

  // MARK: Helpers

  /// The manifest of a package folder, when git would commit one and it is a regular file or a
  /// link; nil when the folder holds none, the file is gone from the disk or the way to it
  /// passes a link.
  private func locateManifest(in folder: String) throws -> CheckedFile? {
    guard let name = manifestNames[folder] else {
      return nil
    }
    let path = Self.join(folder, name)
    guard let file = try CheckedFile.inspect(root: repository.root, pathBytes: Array(path.utf8))
    else {
      return nil
    }
    switch file.kind {
    case .regular, .symbolicLink:
      return file
    case .other:
      return nil
    }
  }

  /// The folder of a package that is named by an absolute path, relative to the root of the
  /// repository (the empty string for the root itself), or nil when it lies outside. SwiftPM may
  /// name it from the real path of the root, so both the root as git gives it and its real path
  /// are tried.
  private func relativeFolder(of location: String) -> String? {
    for root in [repository.root, realRoot] where LexicalPath.isInside(location, root: root) {
      let relative = LexicalPath.relative(from: root, to: location)
      return relative == "." ? "" : relative
    }
    return nil
  }

  private func refuseLink(_ file: CheckedFile) {
    inspection.violations.append(
      violation(
        file.path,
        "a symbolic link: the check opens no link, and SwiftPM and Xcode follow it, so what it "
          + "points to is not judged"))
  }

  private func violation(_ path: String, _ message: String) -> Violation {
    Violation(path: path, position: nil, check: check.name, message: message)
  }

  private static func join(_ folder: String, _ name: String) -> String {
    folder.isEmpty ? name : folder + "/" + name
  }

  /// The folder of a path and its last component; the folder of a path in the root is empty.
  private static func split(_ path: String) -> (folder: String, name: String) {
    guard let slash = path.utf8.lastIndex(of: UInt8(ascii: "/")) else {
      return ("", path)
    }
    return (String(path[..<slash]), String(path[path.index(after: slash)...]))
  }

  private func scratchFolder() throws -> String {
    if let scratch {
      return scratch
    }
    let folder = try PackageManifest.makeScratchFolder(
      command: check.name, environment: repository.environment)
    scratch = folder
    return folder
  }
}
