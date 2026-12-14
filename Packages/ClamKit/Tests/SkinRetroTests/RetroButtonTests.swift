import DesignSystem
import SwiftUI
import Testing
import UIKit

@testable import DesignSystem
@testable import SkinRetro

/// A button of the kit is drawn in the colors of the retro skin, each pixel of the look 4 by 4
/// screen pixels on a phone of 3 screen pixels for a point, with no soft edge (spec E-05, C6 and
/// C8). The test draws what `ButtonArt` lists into flat pixels by itself, and compares it with the
/// render of the piece.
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
  private func flat(_ ops: [PixelOp], width: Int, height: Int) -> Pixels {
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
      case .picture, .system:
        Issue.record("this test draws no picture and no letter of the system")
      }
    }
    return pixels
  }

  private func render(_ view: some View) throws -> Pixels {
    let renderer = ImageRenderer(
      content: view.environment(\.skin, skin).environment(\.displayScale, 3))
    renderer.scale = 3
    return try Pixels.fromImage(try #require(renderer.cgImage))
  }

  private func firstBlockDifference(_ screen: Pixels, _ expected: Pixels) -> String? {
    guard screen.width == expected.width * 4, screen.height == expected.height * 4 else {
      return "the screen is \(screen.width) by \(screen.height)"
    }
    for y in 0..<expected.height {
      for x in 0..<expected.width {
        for (dx, dy) in [(0, 0), (3, 0), (0, 3), (3, 3), (1, 2)]
        where screen.color(x: x * 4 + dx, y: y * 4 + dy) != expected.color(x: x, y: y) {
          return "pixel \(x), \(y), screen offset \(dx), \(dy)"
        }
      }
    }
    return nil
  }

  private let tryAgain = KitButton.Face.text("Try again", removes: false, width: .fitsText)
  private let remove = KitButton.Face.text("Remove", removes: true, width: .confirm)

  private func check(
    _ face: KitButton.Face, _ state: KitButtonSample.State,
    sourceLocation: SourceLocation = #_sourceLocation
  ) throws {
    let art = ButtonArt(face, skin: skin)
    let expected = flat(
      art.ops(
        isPressed: state == .pressed, isOn: state == .on, isEnabled: state != .disabled),
      width: art.rect.width, height: art.rect.height)
    let screen = try render(KitButtonSample(face, label: "Label", state: state))
    #expect(
      firstBlockDifference(screen, expected) == nil, "\(face) \(state)",
      sourceLocation: sourceLocation)
  }

  @Test func aButtonWithATextIsDrawnInFlatBlocksInEachState() throws {
    try check(tryAgain, .plain)
    try check(tryAgain, .pressed)
    try check(tryAgain, .disabled)
    try check(tryAgain, .on)
  }

  @Test func theButtonOfAnActionThatRemovesIsDrawnInTheDangerColors() throws {
    try check(remove, .plain)
  }

  @Test func theFaceOfAPlainButtonIsTheFaceColorAndTheEdgesAreAroundIt() throws {
    let screen = try render(KitButtonSample(tryAgain, label: "Label", state: .plain))
    // The middle of the face, the corner pixel and the first pixel of the lit line.
    #expect(screen.color(x: 4 * 27 + 1, y: 4 * 2 + 1) == hex(.buttonFace))
    #expect(screen.color(x: 4 * 1 + 1, y: 4 * 1 + 1) == hex(.buttonLight))
    #expect(screen.color(x: 4 * 0 + 1, y: 4 * 5 + 1) == hex(.buttonEdge))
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
