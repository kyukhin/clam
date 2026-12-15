import Testing

@testable import DesignSystem

/// What a confirmation draws and where its parts stand (spec E-05, "The kit", Confirmation, C10).
/// The places are those of `kit.html`, board K10, counted from the corner of the confirmation.
@MainActor
@Suite struct ConfirmationArtTests {
  private let skin = TestSkin.listWidths
  private let removeText =
    "Robert Louis Stevenson - Treasure Island leaves Clam. Nothing changes in the source."

  @Test func aConfirmationWithThreeLinesIs220By78AndHasTheActionsAt55() {
    let art = ConfirmationArt(title: "REMOVE THE BOOK?", text: removeText, skin: skin)
    #expect(art.lines?.count == 3)
    #expect(art.width == 220)
    #expect(art.height == 78)
    // The page puts the corner at 37, 8, the buttons at 47, 63 and 151, 63: 10, 55 and 114, 55.
    #expect(art.actionAt(0) == PixelPoint(10, 55))
    #expect(art.actionAt(1) == PixelPoint(114, 55))
    #expect(art.textAt == PixelPoint(10, 20))
  }

  @Test func aConfirmationWithTwoLinesHasTheSameHeightAndTheSameActions() {
    let text = "The text of a confirmation, of one sentence or more."
    let art = ConfirmationArt(title: "A TITLE", text: text, skin: skin)
    #expect(art.lines?.count == 2)
    #expect(art.height == 78)
    #expect(art.actionAt(0).y == 55)
  }

  @Test func eachLineOverThreeMakesTheConfirmationElevenPixelsHigher() {
    let text = String(repeating: "aaaa ", count: 30)
    let art = ConfirmationArt(title: "A TITLE", text: text, skin: skin)
    let lines = art.lines?.count ?? 0
    #expect(lines > 3)
    #expect(art.height == 78 + 11 * (lines - 3))
    #expect(art.actionsTop == 55 + 11 * (lines - 3))
  }

  @Test func theTitleStandsInTheMiddleOfTheWidth() {
    let uniform = TestSkin.uniform(width: 4)
    // "ABC": three letters of 4 and two pixels between them, 14 pixels.
    let art = ConfirmationArt(title: "ABC", text: "Text", skin: uniform)
    #expect(art.titleAt == PixelPoint((220 - 14) / 2, 6))
    // An odd rest goes after the title: 220 - 9 = 211, and 105 stands before the title.
    let odd = ConfirmationArt(title: "AB", text: "Text", skin: uniform)
    #expect(odd.titleAt.x == (220 - 9) / 2)
  }

  @Test func theWindowHasThreeFramesOfTheConfirmColors() {
    let art = ConfirmationArt(title: "A TITLE", text: "Text", skin: skin)
    #expect(
      art.frame() == [
        .fill(PixelRect(0, 0, 220, 78), .confirmEdgeDark),
        .fill(PixelRect(1, 1, 218, 76), .confirmEdgeLight),
        .fill(PixelRect(2, 2, 216, 74), .confirmFace),
      ])
  }
}
