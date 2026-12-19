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
    let onScreen = Int((viewport / rowHeight).rounded(.up)) + 1
    let low = min(max(first - overscan, 0), count)
    let high = min(max(first + onScreen + overscan, low), count)
    return low..<high
  }
}

/// The thumb at the side of a list: its place for the list and its offset (spec E-05, "The kit",
/// List and row; `docs/design/screens/library.html`, "Not in a picture": "A list with no row out of
/// the screen has no thumb"). Every number is in pixels of the look.
enum ListThumb {
  /// The top of the thumb, from the top of the rows, or nil when no row is out of the screen. The
  /// thumb is at its highest place for the offset 0, at its lowest place for the last offset, and
  /// it moves in proportion between them, to the nearest pixel.
  static func top(offset: Double, content: Int, viewport: Int, thumbHeight: Int) -> Int? {
    guard content > viewport, viewport > thumbHeight else { return nil }
    let scrollable = Double(content - viewport)
    let share = min(max(offset, 0), scrollable) / scrollable
    return Int((share * Double(viewport - thumbHeight)).rounded())
  }

  /// The thumb as a rectangle from the top left of the rows: its start, its top, its width and its
  /// height. The size is that of the picture of the thumb.
  static func rect(
    offset: Double, content: Int, viewport: Int, start: Int, size: PixelSize
  ) -> PixelRect? {
    guard
      let top = top(offset: offset, content: content, viewport: viewport, thumbHeight: size.height)
    else { return nil }
    return PixelRect(start, top, size.width, size.height)
  }
}
