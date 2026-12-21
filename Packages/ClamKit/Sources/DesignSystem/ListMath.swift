import CoreGraphics

/// Which rows of a list are built. A list builds a row when the row comes on the screen, so a list
/// of 3,000 rows holds a few rows at a time (PRD section 10; spec E-05, "The kit", List and row).
enum ListWindow {
  /// The rows built over the first row on the screen and under the last one, so that a row is there
  /// before the finger brings it in.
  static let overscan = 2

  /// The first row that shows, for the offset of the list in points. A list pulled over its top
  /// edge shows its first row.
  static func firstRow(offset: Double, rowHeight: Double, count: Int) -> Int {
    guard count > 0, rowHeight > 0 else { return 0 }
    return min(max(Int((offset / rowHeight).rounded(.down)), 0), count - 1)
  }

  /// The rows to build when `first` is the first row on the screen: the rows of the viewport, a
  /// row for the part of a row at its end, and `overscan` rows at each side.
  static func rows(first: Int, viewport: Double, rowHeight: Double, count: Int) -> Range<Int> {
    guard count > 0, rowHeight > 0 else { return 0..<0 }
    // The tiny allowance keeps 7.0000000001 rows, which a division of points can give, from being
    // 8 rows: the rows of the screen are seven, and the row for the part of a row is one more.
    let onScreen = Int((viewport / rowHeight - 1e-9).rounded(.up)) + 1
    let low = min(max(first - overscan, 0), count)
    let high = min(max(first + onScreen + overscan, low), count)
    return low..<high
  }
}

/// The thumb at the side of a list: its place for the list and its offset (spec E-05, "The kit",
/// List and row; `docs/design/screens/library.html`, "Not in a picture": "A list with no row out of
/// the screen has no thumb"). The thumb is one picture that moves by whole screen pixels, as a row
/// does (`docs/design/skin.md`, "The thumb of a list moves with the rows").
enum ListThumb {
  /// The thumb on the screen: its top from the top of the rows, and its height, in screen pixels.
  struct Place: Equatable {
    let top: Int
    let height: Int
  }

  /// The top of the thumb, from the top of the rows, or nil when no row is out of the screen. The
  /// thumb is at its highest place for the offset 0, at its lowest place for the last offset, and
  /// it moves in proportion between them, to the nearest unit. `offset`, `content`, `viewport` and
  /// `thumbHeight` count in one unit, whatever it is: screen pixels for the thumb of a screen.
  static func top(offset: Double, content: Int, viewport: Int, thumbHeight: Int) -> Int? {
    guard content > viewport, viewport > thumbHeight else { return nil }
    let scrollable = Double(content - viewport)
    let share = min(max(offset, 0), scrollable) / scrollable
    return Int((share * Double(viewport - thumbHeight)).rounded())
  }

  /// The height in screen pixels of the place of rows that is `points` high. The place is a whole
  /// count of screen pixels, so it takes the height down to one. The tiny allowance keeps
  /// 307.99999999 points from losing a screen pixel.
  static func rowsScreenHeight(points: CGFloat, scale: Double) -> Int {
    guard points.isFinite, scale > 0 else { return 0 }
    return Int((Double(points) * scale + 1e-6).rounded(.down))
  }

  /// The place of the thumb of a list on the screen, or nil when no row is out of the screen. All
  /// the numbers of the view are here, so that a test can call them.
  ///
  /// The thumb is a picture from top to bottom: it counts its rows from its own top, so its height
  /// is the screen pixels of its pixels from the top, and it is the same at each place. Its top is
  /// the share of the list that is scrolled, times the travel of the thumb in the rows, to the
  /// nearest screen pixel. No place has a rule of its own: the thumb touches the top of the rows at
  /// the start of the list and the end of the rows at its end.
  ///
  /// - Parameters:
  ///   - grid: How a pixel of the look lands on the screen, with the origin of the window.
  ///   - rowCount: The rows of the list.
  ///   - rowPixels: The height of a row in pixels of the look.
  ///   - thumbPixels: The height of the picture of the thumb in pixels of the look.
  ///   - rowsHeight: The height of the place of the rows in points.
  ///   - offset: The offset of the list in points.
  static func place(
    grid: PixelGrid, rowCount: Int, rowPixels: Int, thumbPixels: Int, rowsHeight: CGFloat,
    offset: Double
  ) -> Place? {
    let height = grid.screenEdge(thumbPixels) - grid.screenEdge(0)
    let viewport = rowsScreenHeight(points: rowsHeight, scale: grid.scale)
    let content = rowCount * grid.screenEdge(rowPixels)
    guard
      let top = top(
        offset: offset * grid.scale, content: content, viewport: viewport, thumbHeight: height)
    else { return nil }
    return Place(top: top, height: height)
  }
}
