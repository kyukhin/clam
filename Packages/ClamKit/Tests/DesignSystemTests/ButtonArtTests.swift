import SwiftUI
import Testing

@testable import DesignSystem

/// What a button of the kit draws in each state (spec E-05, "The kit", Button, C8). The skin of the
/// tests has letters with known widths, so the places of the texts are known too.
@MainActor
@Suite struct ButtonArtTests {
  private let skin = TestSkin(letters: [
    " ": 2, "T": 3, "R": 3, "Y": 3, "A": 3, "G": 3, "I": 3, "N": 3, "E": 3, "M": 3, "O": 3,
    "V": 3, "S": 3, "B": 3, "C": 3, "K": 3, "m": 5,
  ])
  private let play = KitButton.Face.mainWindow(index: 1, glyph: .iconPlay)

  private func fills(_ ops: [PixelOp]) -> [(PixelRect, ColorName)] {
    ops.compactMap {
      if case .fill(let rect, let color) = $0 { return (rect, color) }
      return nil
    }
  }

  private func firstFill(_ ops: [PixelOp]) -> (PixelRect, ColorName)? { fills(ops).first }

  private func shapes(_ ops: [PixelOp]) -> [(PixelPoint, ColorName)] {
    ops.compactMap {
      if case .shape(_, let at, let color) = $0 { return (at, color) }
      return nil
    }
  }

  // MARK: The place of a button of a window

  @Test func theButtonsOfTheMainWindowStandInARowAtAStepOf23() {
    let first = ButtonArt(.mainWindow(index: 0, glyph: .iconPrevious), skin: skin)
    let play = ButtonArt(play, skin: skin)
    #expect(first.rect == PixelRect(16, 88, 22, 17))
    #expect(play.rect == PixelRect(39, 88, 22, 17))
    #expect(play.origin == PixelPoint(39, 88))
  }

  @Test func theButtonsUnderTheListStandInARowAtAStepOf29() {
    let rem = ButtonArt(.listOriginal(index: 1, text: "REm"), skin: skin)
    let sort = ButtonArt(.listNew(index: 2, text: "SORT"), skin: skin)
    #expect(rem.rect == PixelRect(43, 8, 22, 18))
    #expect(sort.rect == PixelRect(72, 8, 22, 18))
  }

  // MARK: A button of the main window

  @Test func aPlainButtonOfAWindowDrawsNothingAndLeavesThePictureAlone() {
    let ops = ButtonArt(play, skin: skin).ops(isPressed: false, isOn: false, isEnabled: true)
    #expect(ops.isEmpty)
  }

  @Test func aButtonUnderTheFingerHasTheFacePressedAndItsPictureOnePixelRightAndDown() throws {
    let ops = ButtonArt(play, skin: skin).ops(isPressed: true, isOn: false, isEnabled: true)
    let first = try #require(firstFill(ops))
    #expect(first.0 == PixelRect(0, 0, 22, 17))
    #expect(first.1 == .buttonFacePressed)
    #expect(
      ops.last
        == .picture(
          .iconPlay, source: PixelRect(0, 0, 11, 10), at: PixelPoint(6 + 1, 4 + 1)))
  }

  @Test func theEdgesOfAButtonPressedInAreInTheOtherPlaces() {
    let ops = ButtonArt.pressedIn(width: 22, height: 17, face: .buttonFacePressed)
    #expect(
      ops == [
        .fill(PixelRect(0, 0, 22, 17), .buttonFacePressed),
        .fill(PixelRect(0, 0, 22, 1), .buttonDark),
        .fill(PixelRect(0, 0, 1, 17), .buttonDark),
        .fill(PixelRect(1, 1, 20, 1), .buttonShade),
        .fill(PixelRect(1, 1, 1, 15), .buttonShade),
        .fill(PixelRect(21, 1, 1, 16), .buttonLight),
        .fill(PixelRect(1, 16, 21, 1), .buttonLight),
        .fill(PixelRect(20, 2, 1, 14), .buttonEdge),
        .fill(PixelRect(2, 15, 19, 1), .buttonEdge),
      ])
  }

  @Test func aButtonThatIsOnStaysPressedInWithTheFaceOfAPlainButton() throws {
    let ops = ButtonArt(play, skin: skin).ops(isPressed: false, isOn: true, isEnabled: true)
    #expect(try #require(firstFill(ops)).1 == .buttonFace)
    #expect(ops.count == ButtonArt.pressedIn(width: 22, height: 17, face: .buttonFace).count + 1)
  }

  @Test func aDisabledButtonHasItsFaceOverItsPictureAndTheFlatFormOfThePicture() throws {
    let ops = ButtonArt(play, skin: skin).ops(isPressed: false, isOn: false, isEnabled: true)
    #expect(ops.isEmpty)
    let disabled = ButtonArt(play, skin: skin).ops(
      isPressed: true, isOn: true, isEnabled: false)
    let first = try #require(firstFill(disabled))
    #expect(first.0 == PixelRect(2, 2, 17, 13))
    #expect(first.1 == .buttonFace)
    let flat = try #require(shapes(disabled).first)
    #expect(flat.0 == PixelPoint(6, 4))
    #expect(flat.1 == .buttonTextDisabled)
    // The test picture is one color over its whole file, so each pixel of it is painted.
    guard case .shape(let shape, _, _) = disabled.last else {
      Issue.record("the last op is not the flat picture")
      return
    }
    #expect(shape.runs.reduce(0) { $0 + $1.length } == 11 * 10)
  }

  // MARK: A button with a text

  @Test func aButtonWithATextIsAsWideAsItsTextAndTheSpaceAtEachSide() throws {
    let art = ButtonArt(.text("Try again", removes: false, width: .fitsText), skin: skin)
    // T R Y space A G A I N: eight letters of 3 and a space of 2, one pixel after each but the last.
    let textWidth = 8 * 3 + 2 + 8
    #expect(art.rect == PixelRect(0, 0, textWidth + 12, 17))
    let ops = art.ops(isPressed: false, isOn: false, isEnabled: true)
    #expect(shapes(ops).first?.0 == PixelPoint(6, 6))
    #expect(shapes(ops).first?.1 == .buttonText)
  }

  @Test func theTextOfAButtonIsInCapitalLetters() throws {
    let art = ButtonArt(.text("Try again", removes: false, width: .fitsText), skin: skin)
    let ops = art.ops(isPressed: false, isOn: false, isEnabled: true)
    // A lower case letter has no picture in the skin of the tests, so none is drawn as a letter.
    #expect(shapes(ops).count == 8)
  }

  @Test func theTextOfAButtonUnderTheFingerMovesOnePixelRightAndDown() throws {
    let art = ButtonArt(.text("Try again", removes: false, width: .fitsText), skin: skin)
    let ops = art.ops(isPressed: true, isOn: false, isEnabled: true)
    #expect(try #require(firstFill(ops)).1 == .buttonFacePressed)
    #expect(shapes(ops).first?.0 == PixelPoint(7, 7))
  }

  @Test func aDisabledButtonWithATextKeepsItsFaceAndHasADisabledText() throws {
    let art = ButtonArt(.text("Try again", removes: false, width: .fitsText), skin: skin)
    let ops = art.ops(isPressed: false, isOn: false, isEnabled: false)
    #expect(try #require(firstFill(ops)).1 == .buttonFace)
    #expect(shapes(ops).allSatisfy { $0.1 == .buttonTextDisabled })
    #expect(shapes(ops).first?.0 == PixelPoint(6, 6))
  }

  @Test func theButtonOfAnActionThatRemovesHasTheDangerColorsAndAWhiteText() throws {
    let art = ButtonArt(.text("Remove", removes: true, width: .confirm), skin: skin)
    #expect(art.rect == PixelRect(0, 0, 96, 17))
    let ops = art.ops(isPressed: false, isOn: false, isEnabled: true)
    #expect(try #require(firstFill(ops)).1 == .dangerFace)
    let colors = Set(fills(ops).map(\.1))
    #expect(
      colors == [.dangerFace, .dangerEdge, .dangerLight, .dangerShade, .dangerDark])
    #expect(shapes(ops).allSatisfy { $0.1 == .dangerText })
    // R E M O V E: six letters of 3 and five steps of 1; in the middle of 96.
    #expect(shapes(ops).first?.0 == PixelPoint((96 - (6 * 3 + 5)) / 2, 6))
  }

  // MARK: A button under the list

  @Test func theTextOfAButtonUnderTheListStandsInTheMiddleOfItRoundedDown() throws {
    let rem = ButtonArt(.listOriginal(index: 1, text: "REm"), skin: skin)
    // R E m: 3, 3 and 5 wide, two steps of 1: 13 pixels in 22.
    let pressed = rem.ops(isPressed: false, isOn: true, isEnabled: true)
    #expect(shapes(pressed).first?.0 == PixelPoint(4 + 1, 6 + 1))
    let sort = ButtonArt(.listNew(index: 2, text: "SORT"), skin: skin)
    let plain = sort.ops(isPressed: false, isOn: false, isEnabled: true)
    // S O R T: 15 pixels in 22.
    #expect(shapes(plain).first?.0 == PixelPoint(3, 6))
  }

  @Test func theWordAddStartsAtThreeAsTheWordOfTheWindowPictureDoes() {
    // a, d and d are 4 pixels wide: with their two steps the word is 14 pixels, so in the middle of
    // 22 it would start at 4. The page starts it at 3 (`skin.md`, `list-button-text`). Another word
    // of the same width stays in the middle.
    let wide = TestSkin(letters: ["a": 4, "d": 4])
    let add = ButtonArt(.listNew(index: 0, text: "add"), skin: wide)
    let dad = ButtonArt(.listNew(index: 0, text: "dad"), skin: wide)
    #expect(
      shapes(add.ops(isPressed: false, isOn: false, isEnabled: true)).first?.0 == PixelPoint(3, 6))
    #expect(
      shapes(dad.ops(isPressed: false, isOn: false, isEnabled: true)).first?.0 == PixelPoint(4, 6))
    // A pressed button moves the text one pixel right and down, from its place.
    #expect(
      shapes(add.ops(isPressed: true, isOn: false, isEnabled: true)).first?.0 == PixelPoint(4, 7))
  }

  @Test func aNewTextHasTheBackOfTheListButtonBehindIt() throws {
    let art = ButtonArt(.listNew(index: 0, text: "BACK"), skin: skin)
    let ops = art.ops(isPressed: false, isOn: false, isEnabled: true)
    let first = try #require(firstFill(ops))
    #expect(first.0 == PixelRect(2, 4, 17, 9))
    #expect(first.1 == .listButtonFace)
    #expect(shapes(ops).first?.1 == .buttonText)
  }

  @Test func aButtonUnderTheListThatIsOnHasTheFaceOfAPlainButton() throws {
    let art = ButtonArt(.listNew(index: 2, text: "SORT"), skin: skin)
    let ops = art.ops(isPressed: false, isOn: true, isEnabled: true)
    let first = try #require(firstFill(ops))
    #expect(first.0 == PixelRect(0, 0, 22, 18))
    #expect(first.1 == .buttonFace)
    #expect(shapes(ops).first?.0 == PixelPoint(3 + 1, 6 + 1))
  }

  @Test func aSkinWithoutLettersOrPicturesHasNoLookForAButton() {
    let plain = PlainSkin()
    #expect(!ButtonArt(play, skin: plain).hasLook)
    #expect(!ButtonArt(.text("Try again", removes: false, width: .fitsText), skin: plain).hasLook)
    #expect(ButtonArt(play, skin: skin).hasLook)
    #expect(ButtonArt(.text("Try again", removes: false, width: .fitsText), skin: skin).hasLook)
  }
}

/// The actions of a task window (spec E-05, "The kit", Button; `skin.md`, `task-buttons`). The skin
/// has letters of 4 pixels, so "Cancel" is 29 pixels wide as in the retro skin.
@MainActor
@Suite struct TaskActionArtTests {
  private let skin = TestSkin.uniform(width: 4)

  @Test func theActionThatLeavesStandsAtTheStartOfTheRow() {
    let art = ButtonArt(.taskAction("Cancel", end: .leaving, top: 107), skin: skin)
    // Six letters of a step of 5: 29 pixels and 6 at each side, as the page draws CANCEL.
    #expect(art.rect == PixelRect(11, 107, 41, 17))
    #expect(art.origin == PixelPoint(11, 107))
  }

  @Test func theActionThatGoesOnEndsAtTheEndOfTheRowAndIs33PixelsWideAtLeast() {
    let art = ButtonArt(.taskAction("Next", end: .proceeding, top: 107), skin: skin)
    // Four letters are 19 pixels and 12 pixels go around them: 31, under the 33 pixels of
    // `task-buttons`.
    #expect(art.rect == PixelRect(231, 107, 33, 17))
    #expect(art.rect.x + art.rect.width == 264)
    #expect(art.origin == PixelPoint(231, 107))
  }

  @Test(arguments: [320.0, 375, 393, 440])
  func anActionIs33PixelsWideAtLeastAtEachWidthEvenWhereTapMinHasFewerPixels(width: Double) {
    // `tap-min` is 33, 31 and 28 pixels at 375, 393 and 440 points, and 33 at 320. The least width
    // of an action is 33 pixels at each width.
    let tapMin = PixelRule.tapMinPixels(pixel: width / 275, in: skin)
    #expect(tapMin <= 33)
    for text in ["OK", "Next", "Back"] {
      let art = ButtonArt(.taskAction(text, end: .proceeding, top: 107), skin: self.skin)
      #expect(art.rect.width >= 33, "\(text) \(width)")
    }
  }

  @Test func aWideActionKeepsItsOwnWidthAndEndsAtTheSamePlace() {
    let art = ButtonArt(.taskAction("Add a book", end: .proceeding, top: 176), skin: skin)
    #expect(art.rect.width == 49 + 12)
    #expect(art.rect.x + art.rect.width == 264)
    #expect(art.rect.y == 176)
  }

  @Test func theTextStandsInTheMiddleOfTheButton() {
    let art = ButtonArt(.taskAction("Next", end: .proceeding, top: 107), skin: skin)
    let ops = art.ops(isPressed: false, isOn: false, isEnabled: true)
    let first = ops.compactMap { op -> PixelPoint? in
      if case .shape(_, let at, _) = op { return at }
      return nil
    }.first
    #expect(first == PixelPoint((33 - 19) / 2, 6))
  }

  @Test func anActionOfATaskWindowIsARaisedButtonThatPressesIn() {
    let art = ButtonArt(.taskAction("Cancel", end: .leaving, top: 107), skin: skin)
    let plain = art.ops(isPressed: false, isOn: false, isEnabled: true)
    #expect(plain.first == .fill(PixelRect(0, 0, 41, 17), .buttonFace))
    let pressed = art.ops(isPressed: true, isOn: false, isEnabled: true)
    #expect(pressed.first == .fill(PixelRect(0, 0, 41, 17), .buttonFacePressed))
    let disabled = art.ops(isPressed: false, isOn: false, isEnabled: false)
    #expect(
      disabled.contains { if case .shape(_, _, .buttonTextDisabled) = $0 { true } else { false } })
  }

  @Test func theActionOfASkinWithTheSystemFontHasNoLook() {
    let art = ButtonArt(.taskAction("Next", end: .proceeding, top: 107), skin: PlainSkin())
    #expect(art.hasLook == false)
  }
}
