import CoreGraphics
import Testing

@testable import DesignSystem

/// The area of a button that answers a tap, at 375, 393 and 440 points wide (spec E-07, C11; the
/// places `list-tap-button-1` to `-3` of `docs/design/skin.md`, "Places"). A button under the list
/// has the rectangle of its place, to the screen pixel. Each other button keeps `tap-min` around the
/// middle of its picture.
@MainActor
@Suite struct ButtonAreaTests {
  private let skin = TestSkin()
  /// The faces under the list: each index, and both ways to draw it.
  private let faces: [KitButton.Face] = [
    .listOriginal(index: 0, text: "add"), .listOriginal(index: 1, text: "REm"),
    .listOriginal(index: 2, text: "RE"), .listNew(index: 0, text: "BAR"),
    .listNew(index: 1, text: "REm"), .listNew(index: 2, text: "RE"),
  ]
  /// The place of a button under the list from its index, as `skin.md` gives it: start, width.
  private let tapStarts = [7, 40, 69]

  private func area(_ face: KitButton.Face, _ phone: Phone, skin custom: (any Skin)? = nil)
    -> (frame: CGRect, corner: CGPoint)
  {
    let art = ButtonArt(face, skin: custom ?? skin)
    let frame = ButtonArea(art: art, grid: phone.grid, pixel: phone.pixel, skin: custom ?? skin)
      .frame
    return (frame, phone.grid.point(art.origin ?? PixelPoint(0, 0)))
  }

  private func index(of face: KitButton.Face) -> Int {
    switch face {
    case .listOriginal(let index, _), .listNew(let index, _): index
    default: -1
    }
  }

  /// The screen pixels of an area in its window: left, top, right and bottom.
  private func screen(_ found: (frame: CGRect, corner: CGPoint), _ phone: Phone)
    -> [Int]
  {
    func pixels(_ points: CGFloat) -> Int { Int((Double(points) * phone.scale).rounded()) }
    return [
      pixels(found.frame.minX + found.corner.x), pixels(found.frame.minY + found.corner.y),
      pixels(found.frame.maxX + found.corner.x), pixels(found.frame.maxY + found.corner.y),
    ]
  }

  @Test(arguments: Phone.all)
  func theAreaOfAButtonUnderTheListIsTheRectangleOfItsPlaceToTheScreenPixel(phone: Phone) {
    for face in faces {
      let start = tapStarts[index(of: face)]
      #expect(
        screen(area(face, phone), phone)
          == [phone.edge(start), phone.edge(0), phone.edge(start + 33), phone.edge(33)],
        "\(face) \(phone)")
    }
  }

  @Test func theAreaIs33PixelsHighAndWideAtEachWidthSoItIs44PointsOrMore() {
    for phone in Phone.all {
      for face in faces {
        let frame = area(face, phone).frame
        #expect(frame.width >= 44, "\(face) \(phone): \(frame.width) points wide")
        #expect(frame.height >= 44, "\(face) \(phone): \(frame.height) points high")
      }
    }
  }

  @Test(arguments: Phone.all)
  func theAreaOfAButtonReadsItsPlaceFromTheSkin(phone: Phone) {
    let moved = MovedPlaceSkin(name: .listTapButton2, place: Place(50, 3, 40, 30))
    let found = screen(area(.listOriginal(index: 1, text: "REm"), phone, skin: moved), phone)
    #expect(found == [phone.edge(50), phone.edge(3), phone.edge(90), phone.edge(33)], "\(phone)")
    // The two others keep their places.
    let other = screen(area(.listOriginal(index: 0, text: "add"), phone, skin: moved), phone)
    #expect(other == [phone.edge(7), phone.edge(0), phone.edge(40), phone.edge(33)], "\(phone)")
  }

  @Test(arguments: Phone.all)
  func theAreaOfAddEndsWhereTheAreaOfRemStartsAndTheAreaOfSortSharesNoPointWithAdd(phone: Phone) {
    // REM and SORT are never on the screen together: the level of the books has REM and the level
    // of the chapters has SORT (`library.html`, the two drawings of the tap areas). Their places
    // meet at 4 pixels, so the test does not ask for a gap between those two.
    let areas = (0..<3).map { screen(area(.listNew(index: $0, text: "RE"), phone), phone) }
    #expect(areas[0][2] == areas[1][0], "ADD ends where REM starts, \(phone)")
    #expect(areas[0][2] <= areas[2][0], "ADD and SORT, \(phone)")
  }

  @Test(arguments: Phone.all)
  func theAreaOfAButtonUnderTheListHoldsTheCenterOfItsPicture(phone: Phone) {
    // The picture of a button is 22 by 18 pixels at 14 + 29 * index and 8 (`list-buttons`).
    for face in faces {
      let found = area(face, phone)
      let start = 14 + 29 * index(of: face)
      let middleX = (phone.grid.edge(start) + phone.grid.edge(start + 22)) / 2
      let middleY = (phone.grid.edge(8) + phone.grid.edge(8 + 18)) / 2
      let window = found.frame.offsetBy(dx: found.corner.x, dy: found.corner.y)
      #expect(window.contains(CGPoint(x: middleX, y: middleY)), "\(face) \(phone)")
    }
  }

  @Test(arguments: Phone.all)
  func aButtonOfTheMainWindowKeepsTapMinAroundTheMiddleOfItsPicture(phone: Phone) {
    let face = KitButton.Face.mainWindow(index: 1, glyph: .iconPlay)
    let art = ButtonArt(face, skin: skin)
    let frame = ButtonArea(art: art, grid: phone.grid, pixel: phone.pixel, skin: skin).frame
    let side = PixelRule.tapMinPoints(pixel: phone.pixel, in: skin)
    let picture = phone.grid.placed(at: art.origin ?? PixelPoint(0, 0))
      .size(width: art.rect.width, height: art.rect.height)
    #expect(frame.width == max(picture.width, side), "\(phone)")
    #expect(frame.height == max(picture.height, side), "\(phone)")
    #expect(abs(frame.midX - picture.width / 2) < 1e-9, "\(phone)")
    #expect(abs(frame.midY - picture.height / 2) < 1e-9, "\(phone)")
  }

  @Test(arguments: Phone.all)
  func aTextButtonAndAnActionOfATaskWindowKeepTapMinAroundTheirPicture(phone: Phone) {
    let faces: [KitButton.Face] = [
      .text("OK", removes: false, width: .fitsText), .text("OK", removes: true, width: .confirm),
      .taskAction("Next", end: .proceeding, top: 107),
    ]
    let side = PixelRule.tapMinPoints(pixel: phone.pixel, in: skin)
    for face in faces {
      let art = ButtonArt(face, skin: skin)
      let frame = ButtonArea(art: art, grid: phone.grid, pixel: phone.pixel, skin: skin).frame
      let picture = phone.grid.placed(at: art.origin ?? PixelPoint(0, 0))
        .size(width: art.rect.width, height: art.rect.height)
      #expect(frame.width == max(picture.width, side), "\(face) \(phone)")
      #expect(frame.height == max(picture.height, side), "\(face) \(phone)")
      #expect(abs(frame.midX - picture.width / 2) < 1e-9, "\(face) \(phone)")
      #expect(abs(frame.midY - picture.height / 2) < 1e-9, "\(face) \(phone)")
    }
  }

  @Test(arguments: Phone.all)
  func aButtonUnderTheListWithNoPlaceKeepsTapMinAroundItsPicture(phone: Phone) {
    // Only three buttons have a place `list-tap-button-N`.
    let face = KitButton.Face.listNew(index: 3, text: "RE")
    let art = ButtonArt(face, skin: skin)
    #expect(art.tapRect == nil)
    let frame = ButtonArea(art: art, grid: phone.grid, pixel: phone.pixel, skin: skin).frame
    #expect(frame.width >= 44 && frame.height >= 44, "\(phone)")
  }
}
