/// The check `language`: a character whose Unicode script is Cyrillic or Greek, in the path or
/// in the content of a file, except under the localization paths (CLAUDE.md, "Language").
///
/// The rule is the script of a character and not a block of code points, like `\p{Cyrillic}`
/// and `\p{Greek}` in the commands of the QA and committer skills: a letter of an extended
/// block fails, a symbol of the script Common, like the micro sign, passes.
struct LanguageCheck: Check {
  let name = "language"

  /// The places where Russian and Greek text lives: the row "Languages" of ADR-0001. This is the
  /// one place that holds the list; when the ADR changes the paths, this list changes in the
  /// same commit.
  static let exemptFiles = [
    "Packages/ClamKit/Sources/Localization/Resources/Localizable.xcstrings",
    "App/InfoPlist.xcstrings",
  ]
  static let exemptDirectories = [
    "AppStore/metadata/ru/",
    "AppStore/metadata/el/",
  ]

  /// A path is exempt as a whole, its name and its content. Paths are compared as git stores
  /// them, from the root, and a directory counts only with its slash.
  static func isExempt(_ path: String) -> Bool {
    exemptFiles.contains(path) || exemptDirectories.contains { path.hasPrefix($0) }
  }

  enum Script: String, Sendable {
    case cyrillic = "Cyrillic"
    case greek = "Greek"
  }

  /// The script of a scalar when it is one of the two that the rule bans.
  struct ScriptLookup {
    private let cyrillic = /\p{Script=Cyrillic}/
    private let greek = /\p{Script=Greek}/
    private var known: [UInt32: Script?] = [:]

    mutating func script(of scalar: Unicode.Scalar) -> Script? {
      if scalar.value < 0x80 {
        return nil
      }
      if let cached = known[scalar.value] {
        return cached
      }
      let text = String(scalar)
      let script: Script? =
        text.contains(cyrillic) ? .cyrillic : (text.contains(greek) ? .greek : nil)
      known[scalar.value] = script
      return script
    }
  }

  func violations(in file: CheckedFile) throws -> [Violation] {
    if Self.isExempt(file.path) {
      return []
    }
    var lookup = ScriptLookup()
    var found: [Violation] = []
    for scalar in file.path.unicodeScalars {
      if let script = lookup.script(of: scalar) {
        found.append(
          Violation(
            path: file.path, position: nil, check: name,
            message: "path has \(Self.describe(script, scalar))"))
        break
      }
    }
    if let content = try file.textContent() {
      found += Self.contentViolations(path: file.path, content: content, lookup: &lookup)
    }
    return found
  }

  /// The first banned character of each line, with its position.
  private static func contentViolations(
    path: String, content: [UInt8], lookup: inout ScriptLookup
  ) -> [Violation] {
    var found: [Violation] = []
    var parser = Unicode.UTF8.ForwardParser()
    var bytes = content.makeIterator()
    var offset = 0
    var lineStart = 0
    var line = 1
    var reportedOnLine = false
    while true {
      switch parser.parseScalar(from: &bytes) {
      case .emptyInput:
        return found
      case .error(let length):
        offset += length
      case .valid(let encoded):
        let scalar = Unicode.UTF8.decode(encoded)
        if scalar == "\n" {
          line += 1
          lineStart = offset + 1
          reportedOnLine = false
        } else if !reportedOnLine, let script = lookup.script(of: scalar) {
          found.append(
            Violation(
              path: path, position: .init(line: line, column: offset - lineStart + 1),
              check: "language", message: "content has \(describe(script, scalar))"))
          reportedOnLine = true
        }
        offset += encoded.count
      }
    }
  }

  /// Names the code point and not the letter, so that the output stays ASCII.
  private static func describe(_ script: Script, _ scalar: Unicode.Scalar) -> String {
    let digits = String(scalar.value, radix: 16, uppercase: true)
    let padded = String(repeating: "0", count: max(0, 4 - digits.count)) + digits
    return "the \(script.rawValue) character U+\(padded) outside the localization paths"
  }
}
