import SwiftUI
import Testing

@testable import DesignSystem

/// A list builds a row when the row comes on the screen (spec E-05, "The kit", List and row, C7;
/// PRD section 10): a list of 3,000 rows asks its screen for the content of the rows of the screen only.
/// The place of the rows is 329 points high: seven rows of 47 points, on a phone of 393 points.
@MainActor
@Suite struct KitListTests {
  /// The rows that the list asked for.
  private final class Asked {
    var rows: Set<Int> = []
    var calls = 0
  }

  private func render(
    rowCount: Int, rowsHeight: CGFloat = 329, initialRow: Int = 0, asked: Asked
  ) {
    let list = KitList(
      rowCount: rowCount, rowsHeight: rowsHeight, initialRow: initialRow,
      row: { index in
        asked.rows.insert(index)
        asked.calls += 1
        return KitRowContent(title: "Row \(index)", label: "Row \(index)")
      })
    let renderer = ImageRenderer(
      content: list.environment(\.skin, TestSkin.listWidths).environment(\.displayScale, 3))
    renderer.scale = 3
    _ = renderer.cgImage
  }

  @Test func aListOf3000RowsAsksForTheRowsOfTheScreenAndTheNearOnesOnly() {
    let asked = Asked()
    render(rowCount: 3000, asked: asked)
    // Seven rows of the screen, one for the part of a row, and two rows at the end of the screen.
    #expect(!asked.rows.isEmpty)
    #expect(asked.rows.count <= 7 + 1 + 2 * ListWindow.overscan)
    #expect(asked.rows.contains(0))
    #expect(asked.rows.contains(6))
    #expect(!asked.rows.contains(40))
    #expect(!asked.rows.contains(2999))
  }

  @Test func aListThatComesOnTheScreenScrolledAsksForTheRowsAtThatPlaceFirst() {
    // A render has no scroll view that reports its offset, so the list asks for the rows at the
    // place first and for the rows of the start of the list after: a screen of a phone reports the
    // place, and only the first window is asked for.
    let asked = Asked()
    render(rowCount: 3000, initialRow: 1500, asked: asked)
    #expect(asked.rows.contains(1500))
    #expect(asked.rows.contains(1506))
    #expect(asked.rows.count <= 2 * (7 + 1 + 2 * ListWindow.overscan))
    #expect(!asked.rows.contains(2999))
  }

  @Test func aShortListAsksForAllItsRows() {
    let asked = Asked()
    render(rowCount: 5, asked: asked)
    #expect(asked.rows == [0, 1, 2, 3, 4])
  }

  @Test func theBuildOfTheFirstScreenOfAListOf3000RowsIsAsFastAsOneOf30Rows() {
    // The cost of a list does not grow with its rows: the time of 3,000 rows is within a few times
    // the time of 30. A list that builds each row would be about 100 times slower.
    let clock = ContinuousClock()
    let small = Asked()
    let large = Asked()
    let timeSmall = clock.measure { render(rowCount: 30, asked: small) }
    let timeLarge = clock.measure { render(rowCount: 3000, asked: large) }
    #expect(large.rows.count == small.rows.count)
    #expect(timeLarge < timeSmall * 10 + .milliseconds(500))
  }
}
