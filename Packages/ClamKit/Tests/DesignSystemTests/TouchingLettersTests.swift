import Testing

@testable import DesignSystem

/// The letters `T`, `*` and `/` of `font-display` are 5 pixels wide and have the step 5 in a text
/// with the step `line-step`: a scrolling title, a number and the text of a text field. Each
/// touches the next letter. On a button each letter keeps its width and 1 pixel
/// (`docs/design/skin.md`, `line-step`).
@MainActor
@Suite struct TouchingLettersTests {
  /// T, *, / and M are 5 wide, A is 4 wide: the step of A is 5 and the step of M is 6.
  private let skin = TestSkin(letters: ["T": 5, "*": 5, "/": 5, "M": 5, "A": 4, " ": 2])

  private func xs(_ text: String, font: AlphabetName = .fontDisplay, touching: Bool) -> [Int] {
    TextLayout(text, font: font, touching: touching, in: skin)?.items.map(\.x) ?? []
  }

  @Test func theThreeLettersHaveTheStepFiveInATextWithTheStepOfALine() {
    #expect(xs("TA", touching: true) == [0, 5])
    #expect(xs("*A", touching: true) == [0, 5])
    #expect(xs("/A", touching: true) == [0, 5])
    #expect(xs("ATAT", touching: true) == [0, 5, 10, 15])
  }

  @Test func withoutTheRuleTheyHaveTheirWidthAndOnePixel() {
    #expect(xs("TA", touching: false) == [0, 6])
    #expect(xs("*A", touching: false) == [0, 6])
    #expect(xs("/A", touching: false) == [0, 6])
  }

  @Test func eachOtherLetterKeepsItsStep() {
    // A wide letter that is no exception has its width and 1 pixel.
    #expect(xs("MA", touching: true) == [0, 6])
    #expect(xs("AM", touching: true) == [0, 5])
    #expect(xs("AA", touching: true) == [0, 5])
  }

  @Test func theRuleIsForFontDisplayOnly() {
    #expect(xs("TA", font: .fontList, touching: true) == [0, 6])
    #expect(xs("TA", font: .fontTitle, touching: true) == [0, 6])
  }

  @Test func aScrollingTitleStepsTheThreeLettersByFive() throws {
    let title = try #require(TitleScroll("TA*/A", letters: 31, skin: skin))
    #expect(title.visible(steps: 0).map(\.x) == [0, 5, 10, 15, 20])
    let line = try #require(TitleScroll("MA", letters: 31, skin: skin))
    #expect(line.visible(steps: 0).map(\.x) == [0, 6])
  }

  @Test func aNumberAndTheTextOfAFieldStepTheThreeLettersByFive() {
    let field = FieldArt(
      .task, skin: skin, text: "T/A", prompt: "", hidesLetters: false, hasKeyboard: false)
    // The ops stand over the corner of the field: the letters come first, then the control that
    // clears the text.
    let xs = field.ops().compactMap { op -> Int? in
      if case .shape(_, let place, .displayText) = op { return place.x }
      return nil
    }
    #expect(xs.count == 4)
    #expect(xs.prefix(3).map { $0 - xs[0] } == [0, 5, 10])
  }

  @Test func aButtonKeepsTheWidthAndOnePixelForEachLetterTIncluded() {
    let art = ButtonArt(.text("TA", removes: false, width: .fitsText), skin: skin)
    let ops = art.ops(isPressed: false, isOn: false, isEnabled: true)
    let xs = ops.compactMap { op -> Int? in
      if case .shape(_, let place, _) = op { return place.x }
      return nil
    }
    #expect(xs.count == 2)
    #expect(xs[1] - xs[0] == 6)
  }
}
