import CoreGraphics
import Testing

@testable import DesignSystem

/// The area of a slider that answers a finger, at 375, 393 and 440 points wide (spec E-05, C8; the
/// slider of `docs/design/skin.md`, "The phones"). It is as high as `tap-min` or more, and a finger
/// at a place of it gives the share of that place.
@MainActor
@Suite struct SliderAreaTests {
  private let skin = TestSkin()
  private let kinds: [SliderKind] = [.long, .volume, .balance]

  private func area(_ kind: SliderKind, _ phone: Phone, bandShift: CGFloat = 0) -> SliderArea {
    SliderArea(
      art: SliderArt(kind, skin: skin), grid: phone.grid, pixel: phone.pixel, skin: skin,
      bandShift: bandShift)
  }

  @Test(arguments: Phone.all)
  func theAreaOfEachKindIs44PointsHighAndWideOrMore(phone: Phone) {
    for kind in kinds {
      let frame = area(kind, phone).frame
      #expect(frame.height >= 44, "\(kind) \(phone): \(frame.height) points high")
      #expect(frame.width >= 44, "\(kind) \(phone): \(frame.width) points wide")
    }
  }

  @Test func theHeightIsTapMinInPointsAtEachWidth() {
    // 33, 31 and 28 pixels of the look: 45.0, 44.3 and 44.8 points.
    let wanted = [375.0: 45.0, 393: 31 * 393.0 / 275, 440: 28 * 440.0 / 275]
    for phone in Phone.all {
      for kind in kinds {
        #expect(
          abs(Double(area(kind, phone).frame.height) - (wanted[phone.width] ?? 0)) < 1e-9,
          "\(kind) \(phone)")
      }
    }
  }

  @Test(arguments: Phone.all)
  func theAreaStandsAroundTheMiddleOfTheThumb(phone: Phone) {
    for kind in kinds {
      let art = SliderArt(kind, skin: skin)
      let frame = area(kind, phone).frame
      let top = phone.grid.edge(art.start.y)
      let middle = top + (phone.grid.edge(art.start.y + art.thumbSize.height) - top) / 2
      #expect(abs(frame.midY - middle) < 1e-9, "\(kind) \(phone)")
      // From side to side it is the travel and the thumb, on the grid of the window.
      #expect(frame.minX == phone.grid.edge(art.start.x), "\(kind) \(phone)")
      #expect(
        frame.maxX == phone.grid.edge(art.start.x + art.areaWidth), "\(kind) \(phone)")
    }
  }

  @Test(arguments: Phone.all)
  func aBandShiftMovesTheAreaDownAndLeavesItsSize(phone: Phone) {
    let plain = area(.long, phone).frame
    let shifted = area(.long, phone, bandShift: -7).frame
    #expect(shifted.minY == plain.minY - 7, "\(phone)")
    #expect(shifted.size == plain.size, "\(phone)")
  }

  @Test(arguments: Phone.all)
  func aFingerAtEachPlaceOfTheAreaGivesTheShareOfThatPlace(phone: Phone) {
    for kind in kinds {
      let art = SliderArt(kind, skin: skin)
      let frame = area(kind, phone).frame
      // The width of the area in pixels of the look is the width of the area in points over
      // `pixel`, and the finger counts from the start of the area.
      let width = Double(frame.width) / phone.pixel
      #expect(abs(width - Double(art.areaWidth)) < 1, "\(kind) \(phone)")
      #expect(art.share(atFinger: 0) == 0, "\(kind) \(phone)")
      #expect(art.share(atFinger: width) == 1, "\(kind) \(phone)")
      // The middle of the thumb stands at the middle of the area, so the share there is a half.
      #expect(abs(art.share(atFinger: width / 2) - 0.5) < 0.01, "\(kind) \(phone)")
    }
  }
}
