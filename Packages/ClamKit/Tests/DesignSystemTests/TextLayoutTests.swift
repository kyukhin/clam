import SwiftUI
import Testing

@testable import DesignSystem

/// A text is set letter by letter from the alphabet of the skin (spec E-05, "The kit": a piece draws
/// a text letter by letter; a letter that the alphabet lacks comes from the system font).
@MainActor
@Suite struct TextLayoutTests {
  private let skin = TestSkin()

  private func layout(_ text: String, font: AlphabetName = .fontDisplay) throws -> TextLayout {
    try #require(TextLayout(text, font: font, in: skin))
  }

  @Test func theStepFromALetterToTheNextIsItsWidthAndOnePixel() throws {
    let laid = try layout("ABA")
    // A is 4 wide, B is 3 wide.
    #expect(laid.items.map(\.x) == [0, 5, 9])
    #expect(laid.width == 9 + 4)
  }

  @Test func aSpaceTakesItsWidthAndOnePixel() throws {
    let laid = try layout("A A")
    #expect(laid.items.map(\.x) == [0, 5, 8])
  }

  @Test func inTheListAlphabetASpaceAndALetterOfOneColumnStepThreePixels() throws {
    let list = try layout("A i A", font: .fontList)
    // A (4 wide) steps 5; each space and the letter of one column step 3.
    #expect(list.items.map(\.x) == [0, 5, 8, 11, 14])
    let display = try layout("A i A", font: .fontDisplay)
    #expect(display.items.map(\.x) == [0, 5, 8, 10, 13])
  }

  @Test func aLetterThatTheAlphabetLacksComesFromTheSystemFont() throws {
    let laid = try layout("AZ")
    #expect(laid.items.count == 2)
    guard case .bitmap = laid.items[0].kind else {
      Issue.record("A is not a bitmap letter")
      return
    }
    guard case .system(let letter, let points) = laid.items[1].kind else {
      Issue.record("Z is not from the system font")
      return
    }
    #expect(letter == "Z")
    // The height of the letters of the alphabet: its rows, in points.
    #expect(abs(points - Double(AlphabetName.fontDisplay.letterRows) * 4.0 / 3.0) < 1e-9)
    #expect(laid.items[1].width >= 1)
    #expect(laid.width == laid.items[1].x + laid.items[1].width)
  }

  @Test func aSkinWithTheSystemFontHasNoLayout() {
    #expect(TextLayout("A", font: .fontDisplay, in: PlainSkin()) == nil)
    #expect(PlainSkin().textWidth("A", font: .fontDisplay) == nil)
  }

  @Test func theTextWidthIsTheWidthOfTheLayout() {
    #expect(skin.textWidth("ABA", font: .fontDisplay) == 13)
  }

  @Test func anEmptyTextHasNoWidth() throws {
    let laid = try layout("")
    #expect(laid.items.isEmpty)
    #expect(laid.width == 0)
  }

  @Test func theOpsOfATextStartAtItsPlaceAndSkipASpace() throws {
    let laid = try layout("A A")
    let ops = laid.ops(at: PixelPoint(10, 20), color: .displayText)
    #expect(ops.count == 2)
    guard case .shape(_, let first, let color) = ops[0], case .shape(_, let second, _) = ops[1]
    else {
      Issue.record("the ops are not two letters")
      return
    }
    #expect(first == PixelPoint(10, 20))
    #expect(second == PixelPoint(18, 20))
    #expect(color == .displayText)
  }
}
