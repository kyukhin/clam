import SwiftUI
import Synchronization
import Testing

@testable import DesignSystem

/// A word that is wider than a line is broken between two letters, and the work grows with the
/// length of the word, not with its cube (spec E-07, C10). The search of the list window gives the
/// message the whole query, which has no limit of length.
@MainActor
@Suite struct TextWrapLongWordTests {
  /// A skin that keeps one alphabet and counts the calls of `alphabet`. `TextLayout.init` makes one
  /// call, so the count is the count of layouts. `TestSkin` draws a new sheet for each call.
  final class CountingSkin: Skin {
    private let base: TestSkin
    private let sheet: Alphabet
    private let calls = Mutex(0)

    init(_ base: TestSkin) {
      self.base = base
      self.sheet = base.alphabet(.fontList)
    }

    var appearance: SkinAppearance { base.appearance }
    var layouts: Int { calls.withLock { $0 } }

    func color(_ name: ColorName) -> Color { base.color(name) }
    func picture(_ name: PictureName) -> Image? { base.picture(name) }
    func alphabet(_ name: AlphabetName) -> Alphabet {
      calls.withLock { $0 += 1 }
      return sheet
    }
  }

  /// The loop that `TextWrap.lines` had before #192: a new layout for each shorter start of a word
  /// that is wider than a line. It is the expected value of the tests below.
  private func referenceLines(_ text: String, limit: Int, in skin: any Skin) -> [String] {
    func fits(_ line: String) -> Bool { (skin.textWidth(line, font: .fontList) ?? 0) <= limit }
    var lines: [String] = []
    var line = ""
    for word in text.split(separator: " ", omittingEmptySubsequences: true) {
      var rest = Substring(word)
      let joined = line.isEmpty ? String(rest) : line + " " + rest
      if fits(joined) {
        line = joined
        continue
      }
      if !line.isEmpty {
        lines.append(line)
        line = ""
      }
      while !fits(String(rest)) {
        var count = rest.count - 1
        while count > 1 && !fits(String(rest.prefix(count))) { count -= 1 }
        lines.append(String(rest.prefix(max(count, 1))))
        rest = rest.dropFirst(max(count, 1))
      }
      line = String(rest)
    }
    if !line.isEmpty { lines.append(line) }
    return lines
  }

  private func lines(_ text: String, limit: Int, in skin: any Skin) -> [String]? {
    TextWrap.lines(text, font: .fontList, limit: limit, in: skin)
  }

  // MARK: The work

  @Test func aWordOf2000LettersMakesAtMost2000Layouts() throws {
    let skin = CountingSkin(TestSkin.uniform(width: 4))
    let word = String(repeating: "a", count: 2_000)
    let result = try #require(lines(word, limit: 174, in: skin))
    // 35 letters of a step of 5 are 174 pixels wide, so a line has 35 letters.
    #expect(result.count == 58)
    #expect(result.dropLast().allSatisfy { $0.count == 35 })
    #expect(result.joined() == word)
    #expect(skin.layouts <= 2_000)
  }

  // MARK: The lines

  /// The letters of the words below, of 1 to 5 pixels, with the 1-pixel letters `!` and `i`.
  private static let letters: [String] = [
    "a", "b", "!", "i", "W", "m", ".", "T", "l", "k", "o", "r", "s", "c", "p", "n", "d", "u",
  ]

  /// A word of `count` letters, the same for each run. From 2 letters on it has a letter that the
  /// alphabet lacks (`é` has no place in Basic Latin) and a letter of two code points (`e` and the
  /// acute accent).
  private static func word(_ count: Int) -> String {
    var state = UInt64(count) &* 2_654_435_761 &+ 12_345
    var letters: [String] = []
    for _ in 0..<count {
      state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
      letters.append(Self.letters[Int((state >> 33) % UInt64(Self.letters.count))])
    }
    if count >= 2 {
      letters[count / 3] = "é"
      letters[count - 1 - count / 3] = "e\u{301}"
    }
    return letters.joined()
  }

  @Test func theLettersAreAsTheOldLoopMadeThemForWordsOf1To300Letters() throws {
    let skin = CountingSkin(.listWidths)
    // The test needs a 1-pixel letter, a letter that the alphabet lacks and a letter of two code
    // points.
    #expect(skin.textWidth("!", font: .fontList) == 1)
    #expect(skin.textWidth("i", font: .fontList) == 1)
    #expect(TestSkin.listWidths.alphabetHas("é") == false)
    #expect("e\u{301}".count == 1 && "e\u{301}".unicodeScalars.count == 2)
    for count in 1...300 {
      let word = Self.word(count)
      // The old loop is slow, so a narrow line goes with a short word only.
      for (limit, longest) in [(174, 300), (60, 150), (12, 21)] where count <= longest {
        let result = try #require(lines(word, limit: limit, in: skin))
        #expect(result == referenceLines(word, limit: limit, in: skin), "\(count), \(limit)")
        #expect(result.joined() == word, "\(count), \(limit)")
      }
    }
  }

  @Test func theLettersOfASentenceWithLongWordsAreAsTheOldLoopMadeThem() throws {
    let skin = CountingSkin(.listWidths)
    for count in [20, 80, 170] {
      let long = Self.word(count)
      let text = "a ba \(long) m \(Self.word(count / 2)) i  !  \(long)\u{301} é"
      for limit in [174, 60] {
        let result = try #require(lines(text, limit: limit, in: skin))
        #expect(result == referenceLines(text, limit: limit, in: skin), "\(count), \(limit)")
      }
    }
  }

  @Test func eachLineOfABrokenWordHasTheMostLettersThatFit() throws {
    let skin = TestSkin.uniform(width: 4)
    // A letter steps 5, so 35 letters are 174 pixels wide and 36 are 179.
    let result = try #require(lines(String(repeating: "a", count: 100), limit: 174, in: skin))
    #expect(result.map(\.count) == [35, 35, 30])
    #expect(skin.textWidth(result[0], font: .fontList) == 174)
    #expect(skin.textWidth(result[0] + "a", font: .fontList) == 179)
  }

  @Test func aLetterWiderThanTheLimitHasALineOfItsOwn() throws {
    let skin = TestSkin.uniform(width: 4)
    #expect(try #require(lines("abc", limit: 3, in: skin)) == ["a", "b", "c"])
    #expect(
      try #require(lines("xx abc yy", limit: 3, in: skin)) == ["x", "x", "a", "b", "c", "y", "y"])
  }

  @Test func aLetterOfTwoCodePointsIsWholeInOneLine() throws {
    let skin = TestSkin.uniform(width: 4)
    let accented = "e\u{301}"
    #expect(try #require(lines("a\(accented)b", limit: 3, in: skin)) == ["a", accented, "b"])
    // 34 letters of a step of 5 are 169 pixels wide. The letter `e` would still fit (174), but its
    // accent is a letter of its own in the layout and does not, so the two code points go together
    // to the next line.
    let word = String(repeating: "a", count: 34) + accented + "b"
    #expect(
      try #require(lines(word, limit: 174, in: skin))
        == [String(repeating: "a", count: 34), accented + "b"])
  }
}

extension TestSkin {
  /// Whether the alphabet of `font-list` has a letter for `character`, one scalar.
  fileprivate func alphabetHas(_ character: Character) -> Bool {
    guard let scalar = character.unicodeScalars.first, character.unicodeScalars.count == 1 else {
      return false
    }
    return letters[scalar] != nil
  }
}
