import DesignSystem
import SwiftUI
import Testing
import UIKit

@testable import DesignSystem
@testable import SkinRetro

/// A button of the kit is drawn in the colors of the retro skin, each pixel of the look a block of
/// screen pixels on the grid of the picture under it, with no soft edge (spec E-05, C6 and C8). The
/// test draws what `ButtonArt` lists into flat pixels by itself, and compares it with the render of
/// the piece.
@MainActor
@Suite struct RetroButtonTests {
  private let skin = RetroSkin()

  private func hex(_ name: ColorName) -> UInt32 {
    var red: CGFloat = 0
    var green: CGFloat = 0
    var blue: CGFloat = 0
    var alpha: CGFloat = 0
    UIColor(skin.color(name)).getRed(&red, green: &green, blue: &blue, alpha: &alpha)
    func byte(_ value: CGFloat) -> UInt32 { UInt32((value * 255).rounded()) }
    return byte(red) << 16 | byte(green) << 8 | byte(blue)
  }

  /// The flat pixels that the ops make, in the order they are listed.
  private func flat(_ ops: [PixelOp], width: Int, height: Int) throws -> Pixels {
    var pixels = Pixels(width: width, height: height)
    for op in ops {
      switch op {
      case .fill(let rect, let color):
        pixels.fill(
          x: rect.x, y: rect.y, width: rect.width, height: rect.height, color: hex(color))
      case .shape(let shape, let at, let color):
        for run in shape.runs {
          pixels.fill(
            x: at.x + run.column, y: at.y + run.row, width: run.length, height: 1,
            color: hex(color))
        }
      case .picture(let name, _, let at):
        // The picture of a button: its file, from the pixel `at` of the button.
        pixels = pixels.overlaid(try Pixels.fromSVG(named: name.skinName), x: at.x, y: at.y)
      case .system:
        Issue.record("this test draws no letter of the system")
      }
    }
    return pixels
  }

  private let tryAgain = KitButton.Face.text("Try again", removes: false, width: .fitsText)
  private let remove = KitButton.Face.text("Remove", removes: true, width: .confirm)

  private func check(
    _ face: KitButton.Face, _ state: KitButtonSample.State, phone: Phone,
    sourceLocation: SourceLocation = #_sourceLocation
  ) throws {
    let art = ButtonArt(face, skin: skin)
    let expected = try flat(
      art.ops(
        isPressed: state == .pressed, isOn: state == .on, isEnabled: state != .disabled),
      width: art.rect.width, height: art.rect.height)
    let screen = try renderStage(
      KitButtonSample(face, label: "Label", state: state), rows: art.rect.height, phone: phone,
      skin: skin)
    #expect(
      screen.firstBlockDifference(from: expected, phone: phone) == nil,
      "\(face) \(state) \(phone)", sourceLocation: sourceLocation)
  }

  @Test(arguments: Phone.all)
  func aButtonWithATextIsDrawnInFlatBlocksInEachState(phone: Phone) throws {
    try check(tryAgain, .plain, phone: phone)
    try check(tryAgain, .pressed, phone: phone)
    try check(tryAgain, .disabled, phone: phone)
    try check(tryAgain, .on, phone: phone)
  }

  @Test(arguments: Phone.all)
  func theButtonOfAnActionThatRemovesIsDrawnInTheDangerColors(phone: Phone) throws {
    try check(remove, .plain, phone: phone)
  }

  @Test(arguments: Phone.all)
  func aButtonOfTheMainWindowIsOnTheGridOfThatWindow(phone: Phone) throws {
    // The second button stands at 39 of the main window, 88 under its top. Each edge of its pressed
    // state is the edge `39 + n` of the window, not `n` counted from the button.
    let face = KitButton.Face.mainWindow(index: 1, glyph: .iconPlay)
    let art = ButtonArt(face, skin: skin)
    let pressed = try flat(
      art.ops(isPressed: true, isOn: false, isEnabled: true), width: art.rect.width,
      height: art.rect.height)
    let expected = try Pixels.fromSVG(named: "window-main")
      .overlaid(pressed, x: art.rect.x, y: art.rect.y)
    let screen = try renderStage(
      Panel(.windowMain) { KitButtonSample(face, label: "Play", state: .pressed) }, rows: 116,
      phone: phone, skin: skin)
    #expect(screen.firstBlockDifference(from: expected, phone: phone) == nil, "\(phone)")
  }

  @Test func theFaceOfAPlainButtonIsTheFaceColorAndTheEdgesAreAroundIt() throws {
    let phone = Phone.reference
    let screen = try renderStage(
      KitButtonSample(tryAgain, label: "Label", state: .plain), rows: 17, phone: phone, skin: skin)
    // The middle of the face, the corner pixel and the first pixel of the lit line.
    #expect(screen.color(x: phone.edge(27) + 1, y: phone.edge(2) + 1) == hex(.buttonFace))
    #expect(screen.color(x: phone.edge(1) + 1, y: phone.edge(1) + 1) == hex(.buttonLight))
    #expect(screen.color(x: phone.edge(0) + 1, y: phone.edge(5) + 1) == hex(.buttonEdge))
  }

  @Test func aTextButtonHasTheWidthThatItsTextAndTheSpaceAtEachSideHave() throws {
    let art = ButtonArt(tryAgain, skin: skin)
    // The page draws the button of "TRY AGAIN" 55 pixels wide, and the button of a confirmation 96.
    #expect(art.rect == PixelRect(0, 0, 55, 17))
    #expect(ButtonArt(remove, skin: skin).rect == PixelRect(0, 0, 96, 17))
  }

  @Test func theWordsOfTheButtonsUnderTheListStartWhereThePageStartsThem() throws {
    let rem = ButtonArt(.listOriginal(index: 1, text: "REm"), skin: skin)
    let sort = ButtonArt(.listNew(index: 2, text: "SORT"), skin: skin)
    func first(_ art: ButtonArt, on: Bool) -> PixelPoint? {
      for op in art.ops(isPressed: false, isOn: on, isEnabled: true) {
        if case .shape(_, let at, _) = op { return at }
      }
      return nil
    }
    // REm pressed in: 5 pixels from the start of its button (4, and the shift); SORT: 4 (3 and 1).
    #expect(first(rem, on: true) == PixelPoint(5, 7))
    #expect(first(sort, on: true) == PixelPoint(4, 7))
    #expect(first(sort, on: false) == PixelPoint(3, 6))
  }
}
