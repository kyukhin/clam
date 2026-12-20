import DesignSystem
import SwiftUI
import Testing

@testable import DesignSystem
@testable import SkinRetro

/// A row of a list is a picture for the rule of the edges: each row is the same count of screen
/// pixels high, 90, 141 and 158 at 375, 393 and 440 points wide, and the place of seven rows is
/// 630, 987 and 1106 screen pixels high (spec E-05, C6; `docs/design/skin.md`, "The phones").
@MainActor
@Suite struct RetroListTests {
  private let skin = RetroSkin()
  private let rowBar: UInt32 = 0x0000c6
  private let frameFace: UInt32 = 0x292940

  /// The screen pixels that a row of 33 pixels of the look has.
  private func rowScreenPixels(_ phone: Phone) -> Int { phone.edge(33) }

  /// The first and the last screen row, and the count of rows, where the column `x` of the render
  /// has the color.
  private func rows(of color: UInt32, in screen: Pixels, x: Int) -> (
    count: Int, first: Int?, last: Int?
  ) {
    let found = (0..<screen.height).filter { screen.color(x: x, y: $0) == color }
    return (found.count, found.first, found.last)
  }

  @Test(arguments: Phone.all)
  func aMarkedRowIs90Or141Or158ScreenPixelsHigh(phone: Phone) throws {
    let height = rowScreenPixels(phone)
    #expect(height == [375.0: 90, 393: 141, 440: 158][phone.width], "\(phone)")
    let row = KitRowFace(content: KitRowContent(title: "", label: "Row"), look: .marked)
    let screen = try renderStage(row, rows: 40, phone: phone, skin: skin)
    // The bar of a marked row is as high as the row, in the middle of the row.
    let found = rows(of: rowBar, in: screen, x: phone.edge(100))
    #expect(found.count == height, "\(phone)")
    #expect(found.first == 0, "\(phone)")
    #expect(found.last == height - 1, "\(phone)")
  }

  @Test(arguments: Phone.all)
  func thePlaceOfSevenRowsIsAWholeCountOfScreenPixelsAndTheListEndsThere(phone: Phone) throws {
    let height = rowScreenPixels(phone)
    let place = [375.0: 630, 393: 987, 440: 1106][phone.width] ?? 0
    #expect(7 * height == place, "\(phone)")
    let points = CGFloat(place) / CGFloat(phone.scale)
    let list = KitList(
      rowCount: 9, rowsHeight: points, row: { _ in KitRowContent(title: "", label: "Row") })
    let screen = try renderStage(list, rows: 260, phone: phone, skin: skin)
    // The frame at the side of the rows ends where the place of the rows ends.
    let found = rows(of: frameFace, in: screen, x: phone.edge(8))
    #expect(found.first == 0, "\(phone)")
    #expect(found.last == place - 1, "\(phone)")
    #expect(found.count == place, "\(phone)")
  }
}
