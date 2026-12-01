import Foundation

/// Something a manifest or the Xcode project brings in from outside the code of the repository,
/// as it is declared (spec E-01, "Checks", "What `dependencies` counts").
enum DeclaredDependency: Equatable {
  /// A package named by a URL.
  case remotePackage(url: String)
  /// A package named by a registry identity.
  case registryPackage(identity: String)
  /// A package named by a path, absolute and folded by its text. It is a dependency only when it
  /// leads outside the repository.
  case localPackage(path: String)
  /// A binary target that a manifest names by a URL.
  case binaryTargetByURL(name: String, url: String)
  /// A binary target that a manifest names by a path, as the manifest writes it.
  case binaryTargetByPath(name: String, path: String)
}

/// A `Package.swift`, read the way ADR-0002 reads manifests for the boundary check: with
/// `swift package dump-package`, which compiles the manifest and resolves nothing.
enum PackageManifest {
  /// True for the name of a manifest: `Package.swift`, compared without case for the letters A to
  /// Z only, as the volume of the Mac does (SwiftPM reads `package.swift` there). The name is
  /// compared by its bytes, so no other letter changes its case.
  static func isManifestName(_ name: String) -> Bool {
    asciiLowercased(name) == Array("package.swift".utf8)
  }

  /// True for the name of a version-specific manifest, `Package@swift-….swift`, compared like
  /// `isManifestName`. Whatever the version part holds, it counts: SwiftPM takes such a file in
  /// place of `Package.swift` depending on the toolchain.
  static func isVersionSpecificName(_ name: String) -> Bool {
    let prefix = Array("package@swift-".utf8)
    let suffix = Array(".swift".utf8)
    let folded = asciiLowercased(name)
    return folded.count >= prefix.count + suffix.count && folded.starts(with: prefix)
      && folded.suffix(suffix.count).elementsEqual(suffix)
  }

  private static func asciiLowercased(_ name: String) -> [UInt8] {
    name.utf8.map { (UInt8(ascii: "A")...UInt8(ascii: "Z")).contains($0) ? $0 + 32 : $0 }
  }

  /// A scratch folder under the temporary folder that the caller removes: the command must write
  /// nothing into the tree. The temporary folder is the one the environment of the caller names
  /// (`TMPDIR`), as for the command itself. It holds a folder `tmp`, which `swift package` gets as
  /// its own temporary folder, so that nothing it makes outlives the run. `command` names the
  /// command that asks for it, in the name of the folder. Returns the path.
  static func makeScratchFolder(command: String, environment: [String: String]) throws -> String {
    let named = environment["TMPDIR"].flatMap { $0.isEmpty ? nil : $0 }
    let base = URL(fileURLWithPath: named ?? NSTemporaryDirectory(), isDirectory: true)
    let folder = base.appendingPathComponent("clam-checks-\(command)-\(UUID().uuidString)")
    do {
      try FileManager.default.createDirectory(
        at: folder.appendingPathComponent("tmp"), withIntermediateDirectories: true)
    } catch {
      throw ToolError(description: "cannot make a scratch folder: \(error.localizedDescription)")
    }
    return folder.path
  }

  /// The JSON that `dump-package` prints for the manifest in `folder`. `path` names the manifest
  /// in a message. A manifest that cannot be evaluated throws.
  static func dump(
    folder: String, path: String, root: String, scratch: String, environment: [String: String]
  ) throws -> [String: Any] {
    // SwiftPM leaves a lock file and a folder per manifest in its temporary folder; that folder is
    // inside the scratch folder, which the caller removes.
    var childEnvironment = environment
    childEnvironment["TMPDIR"] = scratch + "/tmp"
    let outcome = try ProcessRunner.run(
      "swift",
      [
        "package", "--package-path", folder, "--scratch-path", scratch + "/build", "dump-package",
      ],
      in: root, environment: childEnvironment,
      standardErrorFile: scratch + "/standard-error-\(UUID().uuidString)")
    guard outcome.status == 0 else {
      let reason = String(decoding: outcome.standardError, as: UTF8.self)
        .split(separator: "\n").prefix(3).joined(separator: " ")
      throw ToolError(
        description: "\(path): the manifest cannot be evaluated (swift package dump-package "
          + "exited with status \(outcome.status)): \(reason)")
    }
    guard
      let object = try? JSONSerialization.jsonObject(with: Data(outcome.standardOutput))
        as? [String: Any]
    else {
      throw ToolError(description: "\(path): dump-package did not print a JSON object")
    }
    return object
  }

  /// The dependencies and the binary targets in the output of `dump-package`.
  static func declaredDependencies(in dump: [String: Any], path: String) throws
    -> [DeclaredDependency]
  {
    var found: [DeclaredDependency] = []
    for entry in dump["dependencies"] as? [[String: Any]] ?? [] {
      for (kind, items) in entry {
        for item in items as? [[String: Any]] ?? [] {
          found.append(try dependency(kind: kind, item: item, path: path))
        }
      }
    }
    for target in dump["targets"] as? [[String: Any]] ?? []
    where target["type"] as? String == "binary" {
      guard let name = target["name"] as? String else {
        throw ToolError(description: "\(path): a binary target has no name")
      }
      if let url = target["url"] as? String {
        found.append(.binaryTargetByURL(name: name, url: url))
      } else if let binaryPath = target["path"] as? String {
        found.append(.binaryTargetByPath(name: name, path: binaryPath))
      } else {
        throw ToolError(description: "\(path): the binary target \(name) has no URL and no path")
      }
    }
    return found
  }

  private static func dependency(kind: String, item: [String: Any], path: String) throws
    -> DeclaredDependency
  {
    switch kind {
    case "sourceControl":
      let location = item["location"] as? [String: Any]
      if let remote = (location?["remote"] as? [Any])?.first {
        // The URL is a string, or an object that holds it, depending on the Swift version.
        if let url = (remote as? [String: Any])?["urlString"] as? String ?? remote as? String {
          return .remotePackage(url: url)
        }
      }
      if let local = (location?["local"] as? [Any])?.first as? String {
        return .localPackage(path: LexicalPath.normalize(local))
      }
    case "registry":
      if let identity = item["identity"] as? String {
        return .registryPackage(identity: identity)
      }
    case "fileSystem":
      if let folder = item["path"] as? String {
        return .localPackage(path: LexicalPath.normalize(folder))
      }
    default:
      throw ToolError(description: "\(path): a dependency of the unknown kind \(kind)")
    }
    throw ToolError(description: "\(path): a dependency of the kind \(kind) cannot be read")
  }
}
