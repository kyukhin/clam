import Testing

@testable import DesignSystem

/// The rows that a list builds and the thumb at its side (spec E-05, "The kit", List and row, C7;
/// PRD section 10: a list of 3,000 rows scrolls).
@Suite struct ListMathTests {
  // MARK: The rows that are built

  @Test func theFirstRowIsTheRowAtTheTopOfTheScreen() {
    #expect(ListWindow.firstRow(offset: 0, rowHeight: 44, count: 3000) == 0)
    #expect(ListWindow.firstRow(offset: 43.9, rowHeight: 44, count: 3000) == 0)
    #expect(ListWindow.firstRow(offset: 44, rowHeight: 44, count: 3000) == 1)
    #expect(ListWindow.firstRow(offset: 132, rowHeight: 44, count: 3000) == 3)
  }

  @Test func aListPulledOverItsEdgesShowsItsFirstAndItsLastRow() {
    #expect(ListWindow.firstRow(offset: -80, rowHeight: 44, count: 3000) == 0)
    #expect(ListWindow.firstRow(offset: 10_000_000, rowHeight: 44, count: 3000) == 2999)
    #expect(ListWindow.firstRow(offset: 5, rowHeight: 44, count: 0) == 0)
  }

  @Test func aListOf3000RowsBuildsTheRowsOfTheScreenAndNoMore() {
    // A screen of 7 rows (308 points) has 7, one for the part of a row, and two over and under.
    let most = 7 + 1 + 2 * ListWindow.overscan
    for first in stride(from: 0, to: 3000, by: 7) {
      let built = ListWindow.rows(first: first, viewport: 308, rowHeight: 44, count: 3000)
      #expect(built.count <= most, "first row \(first)")
      #expect(built.contains(first), "first row \(first)")
      #expect(built.contains(min(first + 6, 2999)), "last row of the screen at \(first)")
    }
  }

  @Test func aScreenOfSevenRowsBuildsTheSameRowsAtEachWidthOfAPhone() {
    // At 440 points a row is 158 screen pixels, which is 52.666... points, and seven rows are
    // 1,106 screen pixels, which is 368.666... points. The division of the two must not be more
    // than 7, or the list builds a row more than the 7, 1, and 2 at each end.
    for phone in Phone.all {
      let rowHeight = Double(phone.edge(33)) / phone.scale
      let viewport = Double(7 * phone.edge(33)) / phone.scale
      let built = ListWindow.rows(first: 3, viewport: viewport, rowHeight: rowHeight, count: 23)
      #expect(built == 1..<13, "\(phone)")
    }
  }

  @Test func theRowsBuiltAtEachOffsetOfAListOf3000RowsCoverTheScreen() {
    // The finger moves the list by 5 points at a time, over the whole list.
    var built = Set<Int>()
    for step in 0..<(3000 * 44 / 5) {
      let offset = Double(step) * 5
      let first = ListWindow.firstRow(offset: offset, rowHeight: 44, count: 3000)
      let rows = ListWindow.rows(first: first, viewport: 308, rowHeight: 44, count: 3000)
      #expect(rows.count <= 12)
      let lastOnScreen = min(Int((offset + 307) / 44), 2999)
      #expect(rows.contains(first))
      #expect(rows.contains(lastOnScreen), "offset \(offset)")
      built.formUnion(rows)
    }
    #expect(built.count == 3000, "each row is built when it comes on the screen")
  }

  @Test func aListThatHoldsFewerRowsThanTheScreenBuildsThemAll() {
    #expect(ListWindow.rows(first: 0, viewport: 308, rowHeight: 44, count: 3) == 0..<3)
    #expect(ListWindow.rows(first: 0, viewport: 308, rowHeight: 44, count: 0) == 0..<0)
  }

  @Test func theRowsBuiltStayInsideTheList() {
    for first in [0, 1, 2, 2997, 2998, 2999] {
      let rows = ListWindow.rows(first: first, viewport: 308, rowHeight: 44, count: 3000)
      #expect(rows.lowerBound >= 0)
      #expect(rows.upperBound <= 3000)
    }
  }

  // MARK: The thumb

  @Test func theThumbIsAtItsHighestPlaceForTheOffsetZeroAndAtItsLowestForTheLastOffset() {
    #expect(ListThumb.top(offset: 0, content: 759, viewport: 231, thumbHeight: 18) == 0)
    // The last offset is the content less the screen, and the thumb ends at the end of the rows.
    #expect(ListThumb.top(offset: 528, content: 759, viewport: 231, thumbHeight: 18) == 213)
  }

  @Test func theThumbMovesInProportionToTheOffset() {
    // The page puts the thumb 40 pixels under its highest place for a list of 23 rows of 33 pixels
    // scrolled by 3 rows.
    #expect(ListThumb.top(offset: 99, content: 759, viewport: 231, thumbHeight: 18) == 40)
    #expect(ListThumb.top(offset: 264, content: 759, viewport: 231, thumbHeight: 18) == 107)
  }

  @Test func aListWithNoRowOutOfTheScreenHasNoThumb() {
    #expect(ListThumb.top(offset: 0, content: 231, viewport: 231, thumbHeight: 18) == nil)
    #expect(ListThumb.top(offset: 0, content: 100, viewport: 231, thumbHeight: 18) == nil)
    #expect(ListThumb.top(offset: 0, content: 0, viewport: 231, thumbHeight: 18) == nil)
    #expect(ListThumb.top(offset: 0, content: 232, viewport: 231, thumbHeight: 18) == 0)
  }

  @Test func anOffsetOverTheEdgesKeepsTheThumbInItsTravel() {
    #expect(ListThumb.top(offset: -50, content: 759, viewport: 231, thumbHeight: 18) == 0)
    #expect(ListThumb.top(offset: 9_000, content: 759, viewport: 231, thumbHeight: 18) == 213)
  }

  @Test func theThumbOfAListOf3000RowsNeverLeavesTheRows() {
    for step in 0...300 {
      let offset = Double(step) / 300 * Double(3000 * 33 - 231)
      let top = ListThumb.top(offset: offset, content: 3000 * 33, viewport: 231, thumbHeight: 18)
      #expect(top != nil)
      #expect((0...213).contains(top ?? -1))
    }
  }

  // MARK: The thumb on the screen pixels

  /// The thumb of a list of 23 rows of 33 pixels of the look, with seven rows on the screen, which
  /// is the list of the kit gallery. A row is 90, 141 and 158 screen pixels high at 375, 393 and 440
  /// points wide, so the place of the rows is 630, 987 and 1,106 screen pixels high and the list is
  /// scrolled by whole rows. The number of the screen pixels of a row is a literal.
  private func place(
    _ phone: Phone, rows: Int = 23, scrolled: Int = 0, offsetScreen: Double? = nil,
    rowsHeightScreen: Int? = nil
  ) -> ListThumb.Place? {
    let row = [375.0: 90, 393: 141, 440: 158][phone.width] ?? 0
    let height = Double(rowsHeightScreen ?? 7 * row) / phone.scale
    let offset = (offsetScreen ?? Double(scrolled * row)) / phone.scale
    return ListThumb.place(
      grid: phone.grid, rowCount: rows, rowPixels: 33, thumbPixels: 18, rowsHeight: height,
      offset: offset)
  }

  @Test func theThumbIs49And77And86ScreenPixelsHigh() {
    #expect(place(.smallest)?.height == 49)
    #expect(place(.reference)?.height == 77)
    #expect(place(.widest)?.height == 86)
  }

  @Test func theThumbStartsAtTheTopOfTheRowsOnEveryPhone() {
    #expect(place(.smallest)?.top == 0)
    #expect(place(.reference)?.top == 0)
    #expect(place(.widest)?.top == 0)
  }

  @Test func theThumbEndsAtTheLastScreenPixelOfTheRowsOnEveryPhone() {
    // 23 rows scrolled by 16 rows show the last seven.
    #expect(place(.smallest, scrolled: 16)?.top == 581)
    #expect(place(.reference, scrolled: 16)?.top == 910)
    #expect(place(.widest, scrolled: 16)?.top == 1_020)
    #expect(581 + 49 == 630)
    #expect(910 + 77 == 987)
    #expect(1_020 + 86 == 1_106)
    // A list pulled over its end has the thumb at the end.
    #expect(place(.reference, scrolled: 20)?.top == 910)
  }

  @Test func aListOf23RowsScrolledBy3RowsHasTheThumbInProportionToTheNearestScreenPixel() {
    // The share is 3 rows of 16, which is 3/16. 581 * 3/16 is 108.94, 910 * 3/16 is 170.63 and
    // 1,020 * 3/16 is 191.25.
    #expect(place(.smallest, scrolled: 3)?.top == 109)
    #expect(place(.reference, scrolled: 3)?.top == 171)
    #expect(place(.widest, scrolled: 3)?.top == 191)
  }

  @Test func theThumbAtHalfOfTheListIsAtHalfOfItsTravel() {
    // 8 rows of 16 are half. The travel is 910 and 1,020 screen pixels. At 375 points the half of
    // 581 is a tie, so there is no test of it.
    #expect(place(.reference, scrolled: 8)?.top == 455)
    #expect(place(.widest, scrolled: 8)?.top == 510)
  }

  @Test func aPlaceOfRowsThatIsNotWholeRowsStillEndsTheThumbAtTheEndOfTheRows() {
    // 1,000 screen pixels at 440 points and 636 at 375 are not seven rows. The thumb at the end of
    // the list is 86 and 49 screen pixels high, so its top is 914 and 587.
    #expect(place(.widest, offsetScreen: 100_000, rowsHeightScreen: 1_000)?.top == 914)
    #expect(place(.smallest, offsetScreen: 100_000, rowsHeightScreen: 636)?.top == 587)
    #expect(place(.widest, offsetScreen: 0, rowsHeightScreen: 1_000)?.top == 0)
  }

  @MainActor @Test func theLinesOfTheThumbAreTheSameAtEachPlace() {
    let lines: [Double: [Int]] = [
      375: [3, 2, 3, 3, 3, 2, 3, 3, 3, 2, 3, 3, 2, 3, 3, 3, 2, 3],
      393: [4, 5, 4, 4, 4, 5, 4, 4, 5, 4, 4, 4, 5, 4, 4, 5, 4, 4],
      440: [5, 5, 4, 5, 5, 5, 5, 4, 5, 5, 5, 5, 4, 5, 5, 5, 5, 4],
    ]
    for phone in Phone.all {
      let wanted = lines[phone.width] ?? []
      #expect(wanted.reduce(0, +) == place(phone)?.height, "\(phone)")
      // The origin of the thumb is its own top, so its rows count from there, at each place.
      let origin = ListArt(skin: TestSkin.listWidths, rowsHeight: 0).thumbOrigin
      #expect(origin.y == 0)
      let grid = PixelGrid(pixel: phone.pixel, scale: phone.scale, origin: origin)
      let own = (0..<18).map { Int(((grid.y($0 + 1) - grid.y($0)) * phone.scale).rounded()) }
      #expect(own == wanted, "\(phone)")
      for scrolled in 0...16 {
        #expect(place(phone, scrolled: scrolled)?.height == wanted.reduce(0, +), "\(phone)")
      }
    }
  }

  @MainActor @Test func theColumnsOfTheThumbStayOnTheGridOfTheWindow() {
    // The thumb starts at the pixel 260 of the window and is 8 pixels wide.
    let columns: [Double: (Int, Int)] = [375: (709, 731), 393: (1_115, 1_149), 440: (1_248, 1_286)]
    let art = ListArt(skin: TestSkin.listWidths, rowsHeight: 0)
    #expect(art.thumbOrigin.x == 260)
    #expect(art.thumbSize.width == 8)
    for phone in Phone.all {
      let wanted = columns[phone.width] ?? (0, 0)
      let grid = PixelGrid(pixel: phone.pixel, scale: phone.scale, origin: art.thumbOrigin)
      #expect(phone.grid.screenEdge(art.thumbStart) == wanted.0, "\(phone)")
      #expect(phone.grid.screenEdge(art.thumbStart + art.thumbSize.width) == wanted.1, "\(phone)")
      // The surface of the thumb is as wide as those columns.
      #expect(
        Int(((grid.x(art.thumbSize.width) - grid.x(0)) * phone.scale).rounded())
          == wanted.1 - wanted.0, "\(phone)")
    }
  }

  @Test func theThumbStaysInTheRowsNeverMovesBackAndKeepsItsHeight() {
    for phone in Phone.all {
      let first = place(phone)
      var before = -1
      // The list moves by one screen pixel at a time, over its whole length and a little beyond.
      let viewport = (phone.width == 375 ? 630 : phone.width == 393 ? 987 : 1_106)
      let rowHeight = viewport / 7
      for offset in 0...(16 * rowHeight + 5) {
        guard let thumb = place(phone, offsetScreen: Double(offset)) else {
          Issue.record("no thumb at \(offset), \(phone)")
          continue
        }
        #expect(thumb.top >= before, "\(offset), \(phone)")
        #expect(thumb.top >= 0, "\(offset), \(phone)")
        #expect(thumb.top + thumb.height <= viewport, "\(offset), \(phone)")
        #expect(thumb.height == first?.height, "\(offset), \(phone)")
        before = thumb.top
      }
    }
  }

  @Test func aListWithNoRowOutOfTheScreenHasNoThumbAtAnyWidth() {
    for phone in Phone.all {
      #expect(place(phone, rows: 7) == nil, "\(phone)")
      #expect(place(phone, rows: 3) == nil, "\(phone)")
      #expect(place(phone, rows: 0) == nil, "\(phone)")
      #expect(place(phone, rows: 8) != nil, "\(phone)")
    }
  }

  @Test func aStageOfWidth0HasNoThumbAndNoDivision() {
    let grid = PixelGrid(pixel: 0, scale: 3)
    #expect(
      ListThumb.place(
        grid: grid, rowCount: 23, rowPixels: 33, thumbPixels: 18, rowsHeight: 329, offset: 50)
        == nil)
    #expect(
      ListThumb.place(
        grid: PixelGrid(pixel: 1.4, scale: 0), rowCount: 23, rowPixels: 33, thumbPixels: 18,
        rowsHeight: 329, offset: 50) == nil)
  }
}
