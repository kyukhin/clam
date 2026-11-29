/// One line of a `.gitignore` in the root of a repository, read the way git reads it, for the
/// subset of the syntax that the table of `tracked-files` uses: `*` and `?` inside one name, a
/// backslash that makes the next character literal, a leading slash, and a trailing slash for a
/// directory. Brackets and `**` are not supported and are read as plain characters; a test
/// keeps the table within the subset and compares this matcher with git itself.
///
/// Like git with `core.ignorecase` off, a match is case sensitive, so that the answer is the same
/// on every machine.
struct GitIgnorePattern: Sendable {
  private enum Token: Sendable {
    case anyRun
    case anyOne
    case literal(Unicode.Scalar)
  }

  let text: String
  private let anchored: Bool
  private let directoryOnly: Bool
  private let names: [[Token]]

  init(_ line: String) {
    text = line
    var rest = Substring(line)
    var directoryOnly = false
    if rest.hasSuffix("/") {
      directoryOnly = true
      rest = rest.dropLast()
    }
    var anchored = false
    if rest.hasPrefix("/") {
      anchored = true
      rest = rest.dropFirst()
    }
    let parts = rest.split(separator: "/", omittingEmptySubsequences: false)
    self.directoryOnly = directoryOnly
    self.anchored = anchored || parts.count > 1
    names = parts.map(Self.tokens)
  }

  private static func tokens(_ name: Substring) -> [Token] {
    var result: [Token] = []
    var scalars = name.unicodeScalars.makeIterator()
    while let scalar = scalars.next() {
      switch scalar {
      case "*":
        if case .anyRun? = result.last {
          continue
        }
        result.append(.anyRun)
      case "?":
        result.append(.anyOne)
      case "\\":
        result.append(.literal(scalars.next() ?? scalar))
      default:
        result.append(.literal(scalar))
      }
    }
    return result
  }

  /// Whether the pattern ignores `path`, a path relative to the root with `/` between its
  /// names. A path that ends with `/` is a directory. A name that matches a directory ignores
  /// everything below it, as in git.
  func matches(path: String) -> Bool {
    let isDirectory = path.hasSuffix("/")
    let parts = path.split(separator: "/", omittingEmptySubsequences: true).map {
      Array($0.unicodeScalars)
    }
    guard !parts.isEmpty else {
      return false
    }
    if anchored {
      guard parts.count >= names.count else {
        return false
      }
      for (index, name) in names.enumerated() where !Self.matches(name, parts[index]) {
        return false
      }
      return directoryOnly ? (names.count < parts.count || isDirectory) : true
    }
    let candidates = directoryOnly && !isDirectory ? parts.count - 1 : parts.count
    return parts[..<candidates].contains { Self.matches(names[0], $0) }
  }

  private static func matches(_ glob: [Token], _ name: [Unicode.Scalar]) -> Bool {
    var globIndex = 0
    var nameIndex = 0
    var starGlob = -1
    var starName = 0
    while nameIndex < name.count {
      if globIndex < glob.count, case .anyRun = glob[globIndex] {
        starGlob = globIndex
        starName = nameIndex
        globIndex += 1
      } else if globIndex < glob.count, accepts(glob[globIndex], name[nameIndex]) {
        globIndex += 1
        nameIndex += 1
      } else if starGlob >= 0 {
        globIndex = starGlob + 1
        starName += 1
        nameIndex = starName
      } else {
        return false
      }
    }
    while globIndex < glob.count, case .anyRun = glob[globIndex] {
      globIndex += 1
    }
    return globIndex == glob.count
  }

  private static func accepts(_ token: Token, _ scalar: Unicode.Scalar) -> Bool {
    switch token {
    case .anyRun: false
    case .anyOne: true
    case .literal(let expected): expected == scalar
    }
  }
}
