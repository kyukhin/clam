import DesignSystem
import Localization
import SwiftUI

/// K5. The list window of the study with seven rows of 33 pixels: a book with a second text, an end
/// text and a progress mark, and a chapter with a number and an end text, each plain, marked and
/// under the finger, and a row with a title only.
///
/// The list has 23 rows, and the page's seven are the rows 4 to 10. The list comes on the screen
/// scrolled by three rows, so the page's rows stand where the page draws them, and the thumb stands
/// where the page draws it: a list of 23 rows of which the rows 4 to 10 show puts it 40 pixels under
/// its highest place. The rest of the rows are samples. A row under the finger is a picture, as a
/// finger holds a row for a moment.
struct ListBoard: View {
  private typealias Strings = KitGalleryStrings
  private typealias Identifier = KitGalleryView.Identifier

  /// The count of rows of the list, and the row of the list that is the first row of the page.
  static let rowCount = 23
  static let firstPageRow = 3
  /// The rows of the page, and the height of a row in pixels of the look.
  static let pageRows = 7
  static let rowPixels = 33
  /// The height of the place of the rows in pixels of the look: seven rows of 33 pixels.
  static let rowsPixels = pageRows * rowPixels

  /// The rows 4 to 10 of the list are the seven rows of the page: the third and the sixth are
  /// under the finger, and the second and the fifth are marked.
  static let marked: Set<Int> = [4, 7]
  static let held: Set<Int> = [5, 8]

  var body: some View {
    PixelStage(height: 297) {
      ListWindowStack().pixelPlaced(x: 0, y: 4)
    }
  }

  /// The height of the seven rows of the page in points. A row is a count of screen pixels, the
  /// same for each row, so the place of the rows is seven of them: 630, 987 and 1,106 screen pixels
  /// at 375, 393 and 440 points wide. The page draws the rows as high as that.
  static func rowsHeight(pixel: Double, scale: Double) -> CGFloat {
    guard pixel.isFinite, pixel > 0, scale > 0 else { return 0 }
    let row = (Double(rowPixels) * pixel * scale).rounded()
    return CGFloat(Double(pageRows) * row / scale)
  }

  /// The content of a row of the list.
  static func row(_ index: Int) -> KitRowContent {
    switch index - firstPageRow {
    case 0:
      return book(
        Strings.listBook1Title, Strings.listBook1Second, Strings.listBook1End, percent: 0)
    case 1:
      return book(
        Strings.listBook2Title, Strings.listBook2Second, Strings.listBook2End, percent: 37)
    case 2:
      return book(
        Strings.listBook3Title, Strings.listBook3Second, Strings.listBook3End, percent: 12)
    case 3: return chapter(1, Strings.listChapter1Title, Strings.listChapter1End)
    case 4: return chapter(3, Strings.listChapter3Title, Strings.listChapter3End)
    case 5: return chapter(8, Strings.listChapter8Title, Strings.listChapter8End)
    case 6: return KitRowContent(title: Strings.listTitleOnly, label: Strings.listTitleOnly)
    default:
      let title = Strings.listSample(index + 1)
      return KitRowContent(title: title, label: title)
    }
  }

  private static func book(
    _ title: String, _ second: String, _ end: String, percent: Double
  ) -> KitRowContent {
    KitRowContent(
      title: title, second: second, end: end, progress: percent,
      label: [title, second, end].joined(separator: ", "))
  }

  private static func chapter(_ number: Int, _ title: String, _ end: String) -> KitRowContent {
    let numberText = Strings.listNumber(number)
    return KitRowContent(
      number: numberText, title: title, end: end,
      label: [String(number), title, end].joined(separator: ", "))
  }
}

/// The list window of the page, one under another: its top, the seven rows and its bottom. The
/// parts are pictures of the screen pixels that the rule of the edges gives them, so they stand one
/// under the other with no gap, and the rows are as high as the seven rows of the page.
private struct ListWindowStack: View {
  private typealias Strings = KitGalleryStrings
  private typealias Identifier = KitGalleryView.Identifier

  @Environment(\.pixel) private var pixel
  @Environment(\.displayScale) private var displayScale
  @Environment(\.topRowProbe) private var probe

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      Panel(.windowListTop).accessibilityHidden(true)
      KitList(
        rowCount: ListBoard.rowCount,
        rowsHeight: ListBoard.rowsHeight(pixel: pixel, scale: Double(displayScale)),
        marked: ListBoard.marked, held: ListBoard.held, initialRow: ListBoard.firstPageRow,
        row: ListBoard.row, identifier: { Identifier.listRow($0) },
        onTopRowChange: probe.map { probe in { probe.told($0) } }
      )
      Panel(.windowListBottom) {
        KitTextFieldSample(.list, prompt: Strings.fieldPrompt, hasKeyboard: false)
      }
      .accessibilityHidden(true)
    }
  }
}
