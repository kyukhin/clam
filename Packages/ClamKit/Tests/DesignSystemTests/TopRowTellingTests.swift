import Testing

@testable import DesignSystem

/// The row that a list tells its screen as the row at its top (`KitList`, `onTopRowChange`; spec
/// E-07, "The kit"). The list tells one time for each change of the row. A render of the unit tests
/// has no scroll view, so these tests call the value that decides it; `KitGalleryUITests` proves the
/// call on a phone.
@Suite struct TopRowTellingTests {
  @Test func aListThatComesAtRow3TellsRow3WhenItAppears() {
    var telling = TopRowTelling(initialRow: 3)
    #expect(telling.appear(lastTopRow: 16) == 3)
  }

  @Test func aListThatComesAtRow0TellsNothingWhenItAppears() {
    var telling = TopRowTelling(initialRow: 0)
    #expect(telling.appear(lastTopRow: 16) == nil)
  }

  @Test func theScrollThatLandsAtTheRowOfTheStartTellsNothingMore() {
    // A list at row 3 scrolls to row 3 when it appears, and its offset reports row 3.
    var telling = TopRowTelling(initialRow: 3)
    #expect(telling.appear(lastTopRow: 16) == 3)
    #expect(telling.change(to: 3) == nil)
  }

  @Test func aListThatDoesNotScrollTellsNothingWhatEverTheOffsetSaysAgain() {
    var telling = TopRowTelling(initialRow: 0)
    for _ in 0..<5 { #expect(telling.change(to: 0) == nil) }
    var scrolled = TopRowTelling(initialRow: 3)
    _ = scrolled.appear(lastTopRow: 16)
    for _ in 0..<5 { #expect(scrolled.change(to: 3) == nil) }
  }

  @Test func eachNewRowIsToldOneTimeAndTheSameRowAgainIsNot() {
    var telling = TopRowTelling(initialRow: 3)
    _ = telling.appear(lastTopRow: 16)
    var told: [Int] = []
    for row in [3, 4, 4, 4, 5, 5, 6, 5, 5, 4] {
      if let row = telling.change(to: row) { told.append(row) }
    }
    #expect(told == [4, 5, 6, 5, 4])
  }

  @Test func aListAtRow0ThatScrollsAwayAndBackTellsBothRows() {
    var telling = TopRowTelling(initialRow: 0)
    #expect(telling.appear(lastTopRow: 16) == nil)
    #expect(telling.change(to: 1) == 1)
    #expect(telling.change(to: 0) == 0)
  }

  @Test func theOffsetThatTheScrollViewReportsBeforeTheListAppearsIsNotTold() {
    // The scroll view reports the offset 0 first, and the scroll to row 3 comes after the list
    // appears: that report is no scroll of the user.
    var telling = TopRowTelling(initialRow: 3)
    #expect(telling.change(to: 0) == nil)
    #expect(telling.appear(lastTopRow: 16) == 3)
    #expect(telling.change(to: 3) == nil)
    #expect(telling.change(to: 4) == 4)
    var atStart = TopRowTelling(initialRow: 0)
    #expect(atStart.change(to: 0) == nil)
    #expect(atStart.appear(lastTopRow: 16) == nil)
    #expect(atStart.change(to: 1) == 1)
  }

  @Test func aListThatAppearsTwiceTellsItsStartOnce() {
    var telling = TopRowTelling(initialRow: 3)
    #expect(telling.appear(lastTopRow: 16) == 3)
    #expect(telling.appear(lastTopRow: 16) == nil)
  }

  @Test func aListThatCannotScrollToItsStartRowTellsTheRowItSettlesOn() {
    // 5 rows in a place of 7 rows: the list cannot scroll, so it stays at row 0.
    let last = TopRowTelling.lastTopRow(count: 5, rowHeight: 47, viewport: 7 * 47)
    #expect(last == 0)
    var short = TopRowTelling(initialRow: 3)
    #expect(short.appear(lastTopRow: last) == 0)
    // The scroll view reports row 0 again at that place: it was told, so it is not told again.
    #expect(short.change(to: 0) == nil)
    #expect(short.change(to: 0) == nil)
    // 23 rows in a place of 7 rows: the last top row is 16, and a start past it settles on it.
    var tall = TopRowTelling(initialRow: 20)
    #expect(tall.appear(lastTopRow: 16) == 16)
    #expect(tall.change(to: 16) == nil)
  }

  @Test func aListAtRow0ThatCannotScrollStaysSilent() {
    var telling = TopRowTelling(initialRow: 0)
    #expect(telling.appear(lastTopRow: 0) == nil)
    #expect(telling.change(to: 0) == nil)
    #expect(telling.change(to: 0) == nil)
  }

  @Test func theLastTopRowIsTheLastRowThatTheOffsetCanReach() {
    #expect(TopRowTelling.lastTopRow(count: 5, rowHeight: 47, viewport: 7 * 47) == 0)
    #expect(TopRowTelling.lastTopRow(count: 7, rowHeight: 47, viewport: 7 * 47) == 0)
    #expect(TopRowTelling.lastTopRow(count: 8, rowHeight: 47, viewport: 7 * 47) == 1)
    #expect(TopRowTelling.lastTopRow(count: 23, rowHeight: 47, viewport: 7 * 47) == 16)
    // A place of 7.5 rows: the offset reaches 15.5 rows, so row 15 is the last that is at the top.
    #expect(TopRowTelling.lastTopRow(count: 23, rowHeight: 40, viewport: 7.5 * 40) == 15)
    #expect(TopRowTelling.lastTopRow(count: 0, rowHeight: 47, viewport: 329) == 0)
    #expect(TopRowTelling.lastTopRow(count: 23, rowHeight: 0, viewport: 329) == 0)
  }
}
