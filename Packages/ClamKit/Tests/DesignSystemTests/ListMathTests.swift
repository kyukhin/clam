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

  @Test func theThumbGivesItsSizeAndItsPlace() {
    let rect = ListThumb.rect(
      offset: 99, content: 759, viewport: 231, start: 260, size: PixelSize(width: 8, height: 18))
    #expect(rect == PixelRect(260, 40, 8, 18))
    #expect(
      ListThumb.rect(
        offset: 0, content: 231, viewport: 231, start: 260, size: PixelSize(width: 8, height: 18))
        == nil)
  }
}
