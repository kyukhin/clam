/// One import declaration found in a Swift file.
struct ImportDeclaration: Equatable {
  /// The first component of the module path: `import A.B` names `A`.
  let module: String
  /// Starts at 1.
  let line: Int
  /// Starts at 1 and counts the bytes of the line; the position of the module name.
  let column: Int
  /// True when the declaration has the attribute `@_exported`.
  let isExported: Bool
}

/// Finds the import declarations of a Swift file by its text: the text is read after comments and
/// string literals are taken out, so that no declaration is found in them. Spec
/// docs/specs/E-01-project-skeleton.md, "Checks", and ADR-0002, "Harder": the scan is textual, so an
/// import that a macro adds is not in the text and is not found.
///
/// A declaration is the word `import` that is not after a dot, not in backticks and not followed
/// by a colon, with an optional kind and a module path. Attributes and access modifiers before it
/// are skipped by their shape; the one name the scan knows is `@_exported`. A regex literal is not
/// read as one: a quote or a comment sign inside it is read as in code.
enum ImportScanner {
  static func scan(_ text: String) -> [ImportDeclaration] {
    scan(Array(text.utf8))
  }

  static func scan(_ source: [UInt8]) -> [ImportDeclaration] {
    let tokens = tokenize(maskedText(of: source))
    let lineStarts = lineStarts(of: source)
    var found: [ImportDeclaration] = []
    var exported = false
    var index = 0
    while index < tokens.count {
      let token = tokens[index]
      switch token.kind {
      case .attribute(let name):
        exported = exported || name == "_exported"
        index += 1
        // The arguments of an attribute: `@_spi(Name)`.
        if index < tokens.count, tokens[index].kind == .symbol(UInt8(ascii: "(")) {
          index = indexAfterGroup(opening: index, in: tokens)
        }
      case .word(let text, escaped: false) where accessModifiers.contains(text):
        index += 1
      case .word("import", escaped: false):
        let isExported = exported
        exported = false
        if index > 0, tokens[index - 1].kind == .symbol(UInt8(ascii: ".")) {
          index += 1
          continue
        }
        if let (module, next) = declaration(after: index, in: tokens) {
          let (line, column) = position(of: module.start, lineStarts: lineStarts)
          found.append(
            ImportDeclaration(
              module: module.name, line: line, column: column, isExported: isExported))
          index = next
        } else {
          index += 1
        }
      default:
        exported = false
        index += 1
      }
    }
    return found
  }

  // MARK: Reading a declaration

  private static let accessModifiers: Set<String> = [
    "public", "package", "internal", "fileprivate", "private",
  ]
  private static let kinds: Set<String> = [
    "typealias", "struct", "class", "enum", "protocol", "let", "var", "func",
  ]

  /// The module path after the `import` at `index`, and the index of the token after the path;
  /// nil when no declaration follows.
  private static func declaration(after index: Int, in tokens: [Token])
    -> (module: (name: String, start: Int), next: Int)?
  {
    var position = index + 1
    if position < tokens.count, case .word(let kind, escaped: false) = tokens[position].kind,
      kinds.contains(kind)
    {
      position += 1
    }
    guard position < tokens.count, case .word(let name, _) = tokens[position].kind else {
      return nil
    }
    let start = tokens[position].start
    position += 1
    // `A.B.C`: every component after the first is part of the path.
    while position + 1 < tokens.count, tokens[position].kind == .symbol(UInt8(ascii: ".")),
      case .word = tokens[position + 1].kind
    {
      position += 2
    }
    // `import` as the label of an argument, `f(import path: String)`, is no declaration.
    if position < tokens.count, tokens[position].kind == .symbol(UInt8(ascii: ":")) {
      return nil
    }
    return ((name, start), position)
  }

  /// The index of the token after the group of parentheses that opens at `opening`.
  private static func indexAfterGroup(opening: Int, in tokens: [Token]) -> Int {
    var depth = 0
    var index = opening
    while index < tokens.count {
      if tokens[index].kind == .symbol(UInt8(ascii: "(")) {
        depth += 1
      } else if tokens[index].kind == .symbol(UInt8(ascii: ")")) {
        depth -= 1
        if depth == 0 {
          return index + 1
        }
      }
      index += 1
    }
    return index
  }

  // MARK: Positions

  private static func lineStarts(of source: [UInt8]) -> [Int] {
    var starts = [0]
    for (offset, byte) in source.enumerated() where byte == newline {
      starts.append(offset + 1)
    }
    return starts
  }

  private static func position(of offset: Int, lineStarts: [Int]) -> (line: Int, column: Int) {
    var low = 0
    var high = lineStarts.count - 1
    while low < high {
      let middle = (low + high + 1) / 2
      if lineStarts[middle] <= offset {
        low = middle
      } else {
        high = middle - 1
      }
    }
    return (low + 1, offset - lineStarts[low] + 1)
  }

  // MARK: Tokens

  private struct Token {
    enum Kind: Equatable {
      /// An identifier or a keyword; `escaped` when it was written in backticks.
      case word(String, escaped: Bool)
      /// `@name`.
      case attribute(String)
      /// `#name`, such as `#if` and `#endif`.
      case directive(String)
      case symbol(UInt8)
      /// A number.
      case other
    }

    let kind: Kind
    /// The offset of the first byte of the token in the text.
    let start: Int
  }

  private static func isIdentifierStart(_ byte: UInt8) -> Bool {
    (byte >= UInt8(ascii: "a") && byte <= UInt8(ascii: "z"))
      || (byte >= UInt8(ascii: "A") && byte <= UInt8(ascii: "Z")) || byte == UInt8(ascii: "_")
      || byte >= 0x80
  }

  private static func isIdentifierContinue(_ byte: UInt8) -> Bool {
    isIdentifierStart(byte) || (byte >= UInt8(ascii: "0") && byte <= UInt8(ascii: "9"))
  }

  private static func tokenize(_ text: [UInt8]) -> [Token] {
    var tokens: [Token] = []
    var index = 0
    func word(from start: Int) -> (String, end: Int) {
      var end = start
      while end < text.count, isIdentifierContinue(text[end]) {
        end += 1
      }
      return (String(decoding: text[start..<end], as: UTF8.self), end)
    }
    while index < text.count {
      let byte = text[index]
      if byte == UInt8(ascii: " ") || byte == UInt8(ascii: "\t") || byte == newline
        || byte == UInt8(ascii: "\r")
      {
        index += 1
      } else if isIdentifierStart(byte) {
        let (name, end) = word(from: index)
        tokens.append(Token(kind: .word(name, escaped: false), start: index))
        index = end
      } else if byte == UInt8(ascii: "`") {
        // An identifier in backticks, on one line.
        var end = index + 1
        while end < text.count, text[end] != UInt8(ascii: "`"), text[end] != newline {
          end += 1
        }
        if end < text.count, text[end] == UInt8(ascii: "`"), end > index + 1 {
          let name = String(decoding: text[(index + 1)..<end], as: UTF8.self)
          tokens.append(Token(kind: .word(name, escaped: true), start: index + 1))
          index = end + 1
        } else {
          tokens.append(Token(kind: .symbol(byte), start: index))
          index += 1
        }
      } else if byte == UInt8(ascii: "@"), index + 1 < text.count,
        isIdentifierStart(text[index + 1])
      {
        let (name, end) = word(from: index + 1)
        tokens.append(Token(kind: .attribute(name), start: index))
        index = end
      } else if byte == UInt8(ascii: "#"), index + 1 < text.count,
        isIdentifierStart(text[index + 1])
      {
        let (name, end) = word(from: index + 1)
        tokens.append(Token(kind: .directive(name), start: index))
        index = end
      } else if byte >= UInt8(ascii: "0") && byte <= UInt8(ascii: "9") || byte == UInt8(ascii: "$")
      {
        var end = index + 1
        while end < text.count, isIdentifierContinue(text[end]) {
          end += 1
        }
        tokens.append(Token(kind: .other, start: index))
        index = end
      } else {
        tokens.append(Token(kind: .symbol(byte), start: index))
        index += 1
      }
    }
    return tokens
  }

  // MARK: Comments and string literals

  private static let newline = UInt8(ascii: "\n")
  private static let slash = UInt8(ascii: "/")
  private static let star = UInt8(ascii: "*")
  private static let quote = UInt8(ascii: "\"")
  private static let hash = UInt8(ascii: "#")
  private static let backslash = UInt8(ascii: "\\")

  /// The text with every comment and every string literal replaced by spaces, newlines kept, so
  /// that an offset in the result is the offset in the source.
  private static func maskedText(of source: [UInt8]) -> [UInt8] {
    var masked = source
    var index = 0
    func blank(_ range: Range<Int>) {
      for offset in range where masked[offset] != newline {
        masked[offset] = UInt8(ascii: " ")
      }
    }
    while index < source.count {
      let byte = source[index]
      let next: UInt8? = index + 1 < source.count ? source[index + 1] : nil
      if byte == slash, next == slash {
        var end = index
        while end < source.count, source[end] != newline {
          end += 1
        }
        blank(index..<end)
        index = end
      } else if byte == slash, next == star {
        let end = blockCommentEnd(from: index, in: source)
        blank(index..<end)
        index = end
      } else if let end = stringEnd(at: index, in: source) {
        blank(index..<end)
        index = end
      } else {
        index += 1
      }
    }
    return masked
  }

  /// The offset after the block comment that starts at `start`; comments nest.
  private static func blockCommentEnd(from start: Int, in source: [UInt8]) -> Int {
    var depth = 0
    var index = start
    while index < source.count {
      if index + 1 < source.count, source[index] == slash, source[index + 1] == star {
        depth += 1
        index += 2
      } else if index + 1 < source.count, source[index] == star, source[index + 1] == slash {
        depth -= 1
        index += 2
        if depth == 0 {
          return index
        }
      } else {
        index += 1
      }
    }
    return source.count
  }

  /// The offset after the string literal that starts at `start`, or nil when none does. A literal
  /// is a quote, or one or more `#` and a quote (a raw string), and its body ends with the same
  /// number of `#` after the closing quote. Three quotes open a multi-line literal. A literal on
  /// one line that is not closed ends at the end of the line, so that one stray quote does not hide
  /// the rest of the file.
  private static func stringEnd(at start: Int, in source: [UInt8]) -> Int? {
    var hashes = 0
    var index = start
    while index < source.count, source[index] == hash {
      hashes += 1
      index += 1
    }
    guard index < source.count, source[index] == quote else {
      return nil
    }
    let multiline =
      index + 2 < source.count && source[index + 1] == quote && source[index + 2] == quote
    index += multiline ? 3 : 1
    func hashesFollow(_ offset: Int) -> Bool {
      offset + hashes <= source.count && (0..<hashes).allSatisfy { source[offset + $0] == hash }
    }
    while index < source.count {
      let byte = source[index]
      if byte == backslash, hashesFollow(index + 1) {
        let escaped = index + 1 + hashes
        if escaped < source.count, source[escaped] == UInt8(ascii: "(") {
          index = interpolationEnd(from: escaped + 1, in: source)
        } else if escaped < source.count, source[escaped] == newline, !multiline {
          index = escaped
        } else {
          index = escaped + 1
        }
      } else if byte == newline, !multiline {
        return index
      } else if byte == quote {
        if multiline {
          if index + 2 < source.count, source[index + 1] == quote, source[index + 2] == quote,
            hashesFollow(index + 3)
          {
            return index + 3 + hashes
          }
        } else if hashesFollow(index + 1) {
          return index + 1 + hashes
        }
        index += 1
      } else {
        index += 1
      }
    }
    return source.count
  }

  /// The offset after the parenthesis that closes an interpolation whose body starts at `start`.
  /// The body is code: it can hold parentheses and string literals of its own.
  private static func interpolationEnd(from start: Int, in source: [UInt8]) -> Int {
    var depth = 1
    var index = start
    while index < source.count {
      if let end = stringEnd(at: index, in: source) {
        index = end
        continue
      }
      if source[index] == UInt8(ascii: "(") {
        depth += 1
      } else if source[index] == UInt8(ascii: ")") {
        depth -= 1
        if depth == 0 {
          return index + 1
        }
      }
      index += 1
    }
    return source.count
  }
}
