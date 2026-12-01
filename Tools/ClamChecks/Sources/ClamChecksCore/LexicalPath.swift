/// Paths worked out by their text: `.` and `..` are folded away, no link is followed and no file
/// is looked at. The `dependencies` check uses it to tell where a package named by a path lies.
enum LexicalPath {
  /// The absolute path with its `.` and `..` components and repeated slashes folded away. A `..`
  /// at the root stays at the root.
  static func normalize(_ path: String) -> String {
    var parts: [Substring] = []
    for part in path.split(separator: "/", omittingEmptySubsequences: true) {
      if part == "." {
        continue
      }
      if part == ".." {
        if !parts.isEmpty {
          parts.removeLast()
        }
        continue
      }
      parts.append(part)
    }
    return "/" + parts.joined(separator: "/")
  }

  /// `text` as a path of its own when it is absolute, otherwise below `folder`.
  static func resolve(_ text: String, against folder: String) -> String {
    normalize(text.hasPrefix("/") ? text : folder + "/" + text)
  }

  /// True when `path` is `root` or lies below it. Both are folded first.
  static func isInside(_ path: String, root: String) -> Bool {
    let path = normalize(path)
    let root = normalize(root)
    if path == root || root == "/" {
      return true
    }
    return path.hasPrefix(root + "/")
  }

  /// The path from `folder` to `path`, both absolute and folded: `../Outside`, or `.` for the
  /// folder itself.
  static func relative(from folder: String, to path: String) -> String {
    let from = normalize(folder).split(separator: "/")
    let to = normalize(path).split(separator: "/")
    var common = 0
    while common < from.count && common < to.count && from[common] == to[common] {
      common += 1
    }
    let parts =
      [Substring](repeating: "..", count: from.count - common) + to[common...]
    return parts.isEmpty ? "." : parts.joined(separator: "/")
  }
}
