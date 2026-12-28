import CoreGraphics
import Testing

@testable import DesignSystem

/// The areas of a text field that answer a tap, at 375, 393 and 440 points wide (spec E-07, C11;
/// the places `list-tap-field` and `list-tap-clear` of `docs/design/skin.md`, "Places"). A field
/// under the list has the rectangle of its place, to the screen pixel, and ends where the control
/// that clears its text starts. A field of a task window keeps `tap-min` around its box.
@MainActor
@Suite struct FieldAreaTests {
  private let skin = TestSkin.uniform(width: 4)

  private func areas(
    _ style: KitTextField.Style, text: String, phone: Phone, keyboard: Bool = false,
    skin custom: (any Skin)? = nil
  ) -> (area: FieldArea, corner: CGPoint) {
    let used = custom ?? skin
    let art = FieldArt(
      style, skin: used, text: text, prompt: "Search", hidesLetters: false, hasKeyboard: keyboard)
    return (
      FieldArea(art: art, grid: phone.grid, pixel: phone.pixel, skin: used),
      phone.grid.point(PixelPoint(art.rect.x, art.rect.y))
    )
  }

  /// The screen pixels of a frame in the window: left, top, right and bottom.
  private func screen(_ frame: CGRect, corner: CGPoint, _ phone: Phone) -> [Int] {
    func pixels(_ points: CGFloat) -> Int { Int((Double(points) * phone.scale).rounded()) }
    return [
      pixels(frame.minX + corner.x), pixels(frame.minY + corner.y),
      pixels(frame.maxX + corner.x), pixels(frame.maxY + corner.y),
    ]
  }

  @Test(arguments: Phone.all)
  func withNoTextTheAreaOfTheFieldIsItsPlaceToTheScreenPixel(phone: Phone) {
    for keyboard in [false, true] {
      let found = areas(.list, text: "", phone: phone, keyboard: keyboard)
      #expect(!found.area.hasClear)
      #expect(
        screen(found.area.input, corner: found.corner, phone)
          == [phone.edge(130), phone.edge(0), phone.edge(222), phone.edge(33)],
        "\(phone), keyboard \(keyboard)")
    }
  }

  @Test(arguments: Phone.all)
  func withTheClearControlTheFieldIs72PixelsWideAndTheControlHasItsPlace(phone: Phone) {
    for keyboard in [false, true] {
      let found = areas(.list, text: "sea", phone: phone, keyboard: keyboard)
      #expect(found.area.hasClear)
      #expect(
        screen(found.area.input, corner: found.corner, phone)
          == [phone.edge(130), phone.edge(0), phone.edge(202), phone.edge(33)],
        "the field, \(phone), keyboard \(keyboard)")
      #expect(
        screen(found.area.clear, corner: found.corner, phone)
          == [phone.edge(202), phone.edge(0), phone.edge(235), phone.edge(33)],
        "the control, \(phone), keyboard \(keyboard)")
      #expect(
        phone.edge(202) - phone.edge(130) == phone.screenPixels(72, from: 130), "\(phone)")
    }
  }

  @Test(arguments: Phone.all)
  func theTwoAreasShareNoPointAndEachIs44PointsOrMore(phone: Phone) {
    let found = areas(.list, text: "sea", phone: phone)
    #expect(found.area.input.maxX <= found.area.clear.minX, "\(phone)")
    for frame in [found.area.input, found.area.clear] {
      #expect(frame.height >= 44, "\(phone): \(frame.height) points high")
    }
    #expect(found.area.clear.width >= 44, "\(phone): \(found.area.clear.width) points wide")
  }

  @Test(arguments: Phone.all)
  func theMiddleOfTheControlIsTheMiddleOfItsPicture(phone: Phone) {
    // The picture of the control is 5 pixels wide at 216 (`list-field-clear`) and the area is 33
    // pixels wide at 202: both middles are at 218.5 pixels.
    let found = areas(.list, text: "sea", phone: phone)
    let area = found.area.clear.offsetBy(dx: found.corner.x, dy: found.corner.y)
    let picture = (phone.grid.edge(216) + phone.grid.edge(221)) / 2
    #expect(abs(area.midX - picture) < 0.5, "\(phone)")
  }

  @Test(arguments: Phone.all)
  func theAreasReadTheirPlacesFromTheSkin(phone: Phone) {
    let moved = MovedPlaceSkin(name: .listTapField, place: Place(120, 2, 100, 30))
    let found = areas(.list, text: "", phone: phone, skin: moved)
    #expect(
      screen(found.area.input, corner: found.corner, phone)
        == [phone.edge(120), phone.edge(2), phone.edge(220), phone.edge(32)], "\(phone)")
    let clearMoved = MovedPlaceSkin(name: .listTapClear, place: Place(190, 1, 30, 31))
    let withText = areas(.list, text: "sea", phone: phone, skin: clearMoved)
    #expect(
      screen(withText.area.input, corner: withText.corner, phone)
        == [phone.edge(130), phone.edge(0), phone.edge(190), phone.edge(33)], "\(phone)")
    #expect(
      screen(withText.area.clear, corner: withText.corner, phone)
        == [phone.edge(190), phone.edge(1), phone.edge(220), phone.edge(32)], "\(phone)")
  }

  @Test(arguments: Phone.all)
  func theFieldOfATaskWindowKeepsTapMinAroundItsBox(phone: Phone) {
    let side = PixelRule.tapMinPoints(pixel: phone.pixel, in: skin)
    for text in ["", "abc"] {
      let found = areas(.task, text: text, phone: phone)
      let art = FieldArt(
        .task, skin: skin, text: text, prompt: "Search", hidesLetters: false, hasKeyboard: false)
      let box = phone.grid.rect(art.box).offsetBy(dx: -found.corner.x, dy: -found.corner.y)
      #expect(found.area.input.height == max(box.height, side), "\(phone)")
      #expect(found.area.input.minX == box.minX, "\(phone)")
      #expect(abs(found.area.input.midY - box.midY) < 1e-9, "\(phone)")
      #expect(found.area.clear.width == side && found.area.clear.height == side, "\(phone)")
      if text.isEmpty {
        #expect(found.area.input.width == box.width, "\(phone)")
      } else {
        // The field ends where the control starts.
        #expect(abs(found.area.input.maxX - found.area.clear.minX) < 1e-9, "\(phone)")
      }
    }
  }
}
