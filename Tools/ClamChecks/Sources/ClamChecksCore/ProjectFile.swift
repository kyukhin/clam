import Foundation

/// The Xcode project file, `project.pbxproj`: a property list in the old text form, which
/// Foundation reads. Only the references to Swift packages matter here.
enum ProjectFile {
  /// The packages the project names. A remote reference is a package by its URL; a local one is a
  /// package by a path, resolved by its text against `folder`, the folder that holds the
  /// project. `path` names the file in a message.
  static func declaredDependencies(content: [UInt8], path: String, folder: String) throws
    -> [DeclaredDependency]
  {
    let list: Any
    do {
      list = try PropertyListSerialization.propertyList(
        from: Data(content), options: [], format: nil)
    } catch {
      throw ToolError(
        description: "\(path): cannot be read as a property list: \(error.localizedDescription)")
    }
    guard let objects = (list as? [String: Any])?["objects"] as? [String: Any] else {
      throw ToolError(description: "\(path): the property list has no objects")
    }
    var found: [DeclaredDependency] = []
    // The order of a dictionary is not stable; the output is sorted anyway.
    for case let object as [String: Any] in objects.values {
      switch object["isa"] as? String {
      case "XCRemoteSwiftPackageReference":
        guard let url = object["repositoryURL"] as? String else {
          throw ToolError(description: "\(path): a remote package reference has no repositoryURL")
        }
        found.append(.remotePackage(url: url))
      case "XCLocalSwiftPackageReference":
        guard let relativePath = object["relativePath"] as? String else {
          throw ToolError(description: "\(path): a local package reference has no relativePath")
        }
        found.append(.localPackage(path: LexicalPath.resolve(relativePath, against: folder)))
      default:
        continue
      }
    }
    return found
  }
}
