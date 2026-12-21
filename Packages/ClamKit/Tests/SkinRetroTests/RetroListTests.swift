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

/// The thumb of a list as `ListThumbView` draws it, which is the view that `KitList` puts at the
/// side of its rows. A render of a scroll view has no offset, so the thumb is drawn here at the
/// top that `ListThumb.place` gives for a list at a place (spec E-05, C7). At the end of a list of
/// 23 rows the thumb is 49, 77 and 86 screen pixels high, and its top is 581, 910 and 1,020.
@MainActor
@Suite struct RetroThumbTests {
  private let skin = RetroSkin()

  /// The first and the last screen row and column that are not the black of the stage.
  private func box(of screen: Pixels) -> (top: Int, bottom: Int, left: Int, right: Int)? {
    var found: (top: Int, bottom: Int, left: Int, right: Int)?
    for y in 0..<screen.height {
      for x in 0..<screen.width where screen.color(x: x, y: y) != 0 {
        let now = found ?? (top: y, bottom: y, left: x, right: x)
        found = (
          top: min(now.top, y), bottom: max(now.bottom, y), left: min(now.left, x),
          right: max(now.right, x)
        )
      }
    }
    return found
  }

  /// The top of the thumb for a list of 23 rows of 33 pixels, with seven rows on the screen,
  /// scrolled by `rows` rows.
  private func top(scrolled rows: Int, phone: Phone) throws -> ListThumb.Place {
    let row = phone.edge(33)
    let grid = PixelGrid(pixel: phone.width / 275, scale: phone.scale)
    return try #require(
      ListThumb.place(
        grid: grid, rowCount: 23, rowPixels: 33, thumbPixels: 18,
        rowsHeight: CGFloat(7 * row) / CGFloat(phone.scale),
        offset: Double(rows * row) / phone.scale))
  }

  @Test(arguments: Phone.all)
  func theThumbAtTheEndOfAListIsAtItsTopAndHasItsHeightAndItsColumns(phone: Phone) throws {
    let wanted: [Double: (top: Int, height: Int, left: Int, right: Int)] = [
      375: (581, 49, 709, 730), 393: (910, 77, 1_115, 1_148), 440: (1_020, 86, 1_248, 1_285),
    ]
    let expected = try #require(wanted[phone.width])
    let place = try top(scrolled: 16, phone: phone)
    #expect(place.top == expected.top, "\(phone)")
    #expect(place.height == expected.height, "\(phone)")
    let art = ListArt(skin: skin, rowsHeight: 0)
    let screen = try renderStage(
      ListThumbView(art: art, top: place.top), rows: 240, phone: phone, skin: skin)
    let found = try #require(box(of: screen), "\(phone)")
    #expect(found.top == expected.top, "\(phone)")
    #expect(found.bottom - found.top + 1 == expected.height, "\(phone)")
    #expect(found.left == expected.left, "\(phone)")
    #expect(found.right == expected.right, "\(phone)")
  }

  @Test(arguments: Phone.all)
  func theThumbHasTheSameHeightAndTheSameLinesAtEachPlace(phone: Phone) throws {
    let art = ListArt(skin: skin, rowsHeight: 0)
    var heights = Set<Int>()
    var shapes = Set<[UInt32?]>()
    for scrolled in [0, 3, 8, 16] {
      let place = try top(scrolled: scrolled, phone: phone)
      let screen = try renderStage(
        ListThumbView(art: art, top: place.top), rows: 240, phone: phone, skin: skin)
      let found = try #require(box(of: screen), "\(phone) \(scrolled)")
      #expect(found.top == place.top, "\(phone) \(scrolled)")
      heights.insert(found.bottom - found.top + 1)
      // The colors of one column of the thumb, from its top: its lines.
      shapes.insert((found.top...found.bottom).map { screen.color(x: found.left + 3, y: $0) })
    }
    #expect(heights.count == 1, "\(phone)")
    #expect(shapes.count == 1, "\(phone)")
  }
}
