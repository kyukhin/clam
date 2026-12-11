/// The check `secrets`: the rules S1 to S3 of the spec of E-03, in a text file. It is no general
/// scanner: it covers what GitHub's scanner does not know, a Telegram key pasted next to its name
/// and a private key block. A message names the kind of secret and never repeats the matched
/// text, because a message can reach a public QA report or pull request.
struct SecretsCheck: Check {
  let name = "secrets"

  enum Rule: Sendable {
    case telegramHash
    case telegramID
    case privateKeyHeader

    var message: String {
      switch self {
      case .telegramHash: "S1 Telegram hash value next to its name"
      case .telegramID: "S2 Telegram id value next to its name"
      case .privateKeyHeader: "S3 header of a private key block"
      }
    }
  }

  func violations(in file: CheckedFile) throws -> [Violation] {
    guard let content = try file.textContent() else {
      return []
    }
    return Self.violations(path: file.path, content: content)
  }

  static func violations(path: String, content: [UInt8]) -> [Violation] {
    var found: [Violation] = []
    var lineNumber = 1
    for line in content.split(separator: UInt8(ascii: "\n"), omittingEmptySubsequences: false) {
      let bytes = Array(line)
      let lowercase = bytes.map { (0x41...0x5A).contains($0) ? $0 + 0x20 : $0 }
      let findings: [(Rule, Int)] = [
        names(in: lowercase, "api", "hash")
          ? firstRun(in: bytes, of: isHexDigit, lengths: 32...32).map { (.telegramHash, $0) } : nil,
        names(in: lowercase, "api", "id")
          ? firstRun(in: bytes, of: isDecimalDigit, lengths: 5...10).map { (.telegramID, $0) }
          : nil,
        privateKeyHeader(in: bytes).map { (.privateKeyHeader, $0) },
      ].compactMap { $0 }
      for (rule, index) in findings {
        found.append(
          Violation(
            path: path, position: .init(line: lineNumber, column: index + 1), check: "secrets",
            message: rule.message))
      }
      lineNumber += 1
    }
    return found
  }

  private static func isHexDigit(_ byte: UInt8) -> Bool {
    (0x30...0x39).contains(byte) || (0x41...0x46).contains(byte) || (0x61...0x66).contains(byte)
  }

  private static func isDecimalDigit(_ byte: UInt8) -> Bool {
    (0x30...0x39).contains(byte)
  }

  private static func hasPrefix(_ bytes: [UInt8], _ prefix: [UInt8], at index: Int) -> Bool {
    index >= 0 && index + prefix.count <= bytes.count
      && bytes[index..<(index + prefix.count)].elementsEqual(prefix)
  }

  /// Whether the line, already in lowercase, holds the two words with `_`, `-`, a space or
  /// nothing between them. Any case in the original is covered by the lowercase copy.
  private static func names(in lowercase: [UInt8], _ first: String, _ second: String) -> Bool {
    let first = Array(first.utf8)
    let second = Array(second.utf8)
    let separators = Set(Array("_- ".utf8))
    for index in lowercase.indices where hasPrefix(lowercase, first, at: index) {
      let after = index + first.count
      if hasPrefix(lowercase, second, at: after) {
        return true
      }
      if after < lowercase.count, separators.contains(lowercase[after]),
        hasPrefix(lowercase, second, at: after + 1)
      {
        return true
      }
    }
    return false
  }

  /// The start of the first run of bytes of the class that is as long as it can be and has one of
  /// the lengths: 33 digits in a row are not a run of 32.
  private static func firstRun(
    in bytes: [UInt8], of isMember: (UInt8) -> Bool, lengths: ClosedRange<Int>
  ) -> Int? {
    var index = 0
    while index < bytes.count {
      guard isMember(bytes[index]) else {
        index += 1
        continue
      }
      var end = index
      while end < bytes.count, isMember(bytes[end]) {
        end += 1
      }
      if lengths.contains(end - index) {
        return index
      }
      index = end
    }
    return nil
  }

  /// The start of the first header of a private key block: the opening dashes and the word
  /// that follows them, then nothing but capital letters and spaces, then the two words that name
  /// the key and the closing dashes. The parts are kept apart so that no line of this file is
  /// such a header.
  private static let opening = Array("-----".utf8) + Array("BEGIN".utf8)
  private static let keyWords = Array("PRIVATE".utf8) + [UInt8(ascii: " ")] + Array("KEY".utf8)
  private static let closing = Array("-----".utf8)

  private static func privateKeyHeader(in bytes: [UInt8]) -> Int? {
    for index in bytes.indices where hasPrefix(bytes, opening, at: index) {
      let start = index + opening.count
      var end = start
      while end < bytes.count, (0x41...0x5A).contains(bytes[end]) || bytes[end] == 0x20 {
        end += 1
      }
      if end - start >= keyWords.count, hasPrefix(bytes, keyWords, at: end - keyWords.count),
        hasPrefix(bytes, closing, at: end)
      {
        return index
      }
    }
    return nil
  }
}
