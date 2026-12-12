import Foundation

/// Where the files of the repository are, found from the place of this source file, so that a test
/// reads `docs/design/skin.md` and the SVG files themselves and not a copy of their values.
enum Repository {
  static func root(file: StaticString = #filePath) -> URL {
    var url = URL(fileURLWithPath: "\(file)")
    for _ in 0..<5 { url.deleteLastPathComponent() }
    return url
  }

  static func url(_ path: String, file: StaticString = #filePath) -> URL {
    root(file: file).appending(path: path)
  }

  /// Every regular file below a folder of the repository, but the build output and git's own
  /// folder, as paths from the root of the repository.
  static func files(below folder: String, file: StaticString = #filePath) -> [String] {
    let start = root(file: file).appending(path: folder).path
    guard let walk = FileManager.default.enumerator(atPath: start) else { return [] }
    var found: [String] = []
    for case let relative as String in walk {
      let kind = walk.fileAttributes?[.type] as? FileAttributeType
      if kind == .typeDirectory {
        if [".build", ".git", "DerivedData"].contains((relative as NSString).lastPathComponent) {
          walk.skipDescendants()
        }
      } else if kind == .typeRegular {
        found.append("\(folder)/\(relative)")
      }
    }
    return found.sorted()
  }
}
