import Testing

@testable import DesignSystem

/// A text is broken into lines that fit a width, at the spaces (spec E-05, "The kit", Message and
/// Confirmation). The skin `TestSkin.listWidths` has the widths of the alphabet of a list, so the
/// lines are those of the pages.
@MainActor
@Suite struct TextWrapTests {
  private let uniform = TestSkin.uniform(width: 4)

  private func lines(_ text: String, limit: Int, skin: any Skin) -> [String]? {
    TextWrap.lines(text, font: .fontList, limit: limit, in: skin)
  }

  @Test func aTextThatFitsIsOneLine() {
    // 35 letters of a step of 5 are 174 pixels wide.
    let text = String(repeating: "a", count: 35)
    #expect(lines(text, limit: 174, skin: uniform) == [text])
  }

  @Test func aTextThatDoesNotFitBreaksAtASpace() {
    // Five letters are 24 pixels wide and a space steps 3: two words are 51 pixels, so with a limit
    // of 30 each word has a line. "aa bb" is 22 pixels wide, and "aa bb cc" is 35.
    let result = lines("aaaaa bbbbb ccccc", limit: 30, skin: uniform)
    #expect(result == ["aaaaa", "bbbbb", "ccccc"])
    #expect(lines("aa bb cc dd", limit: 22, skin: uniform) == ["aa bb", "cc dd"])
  }

  @Test func aWordThatIsWiderThanALineIsBrokenBetweenTwoLetters() throws {
    let result = try #require(lines("abcdefghij", limit: 14, skin: uniform))
    #expect(result == ["abc", "def", "ghi", "j"])
  }

  @Test func anEmptyTextHasNoLine() {
    #expect(lines("", limit: 174, skin: uniform) == [])
  }

  @Test func aSkinWithTheSystemFontHasNoLines() {
    #expect(lines("A text", limit: 174, skin: PlainSkin()) == nil)
  }

  // MARK: The lines of the pages

  @Test func theTextOfK9BreaksWhereThePageBreaksIt() {
    let text =
      "Clam plays the audiobooks that you keep in a storage of your own. No book is here yet. "
      + "Add a book by its link."
    #expect(
      lines(text, limit: MessageArt.lineLimit, skin: TestSkin.listWidths) == [
        "Clam plays the audiobooks that you keep", "in a storage of your own. No book is",
        "here yet. Add a book by its link.",
      ])
  }

  @Test func theTextOfL4BreaksWhereThePageBreaksIt() {
    let text = "Cannot read the list of books. The storage of the phone did not answer."
    #expect(
      lines(text, limit: MessageArt.lineLimit, skin: TestSkin.listWidths) == [
        "Cannot read the list of books. The", "storage of the phone did not answer.",
      ])
  }

  @Test func theTextsOfK10BreakWhereThePageBreaksThem() {
    let first =
      "Robert Louis Stevenson - Treasure Island leaves Clam. Nothing changes in the source."
    #expect(
      lines(first, limit: ConfirmationArt.lineLimit, skin: TestSkin.listWidths) == [
        "Robert Louis Stevenson - Treasure", "Island leaves Clam. Nothing",
        "changes in the source.",
      ])
    let second = "The text of a confirmation, of one sentence or more."
    #expect(
      lines(second, limit: ConfirmationArt.lineLimit, skin: TestSkin.listWidths) == [
        "The text of a confirmation, of one", "sentence or more.",
      ])
  }
}
