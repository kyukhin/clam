import CoreGraphics
import DesignSystem
import Foundation

/// The sums of the list window that no piece of the kit does for it: how high the place of the rows
/// is, how many pixels of the look a stage needs, and where the confirmation stands. The
/// numbers are those of `docs/design/skin.md` and of `docs/design/screens/library.html`, "The
/// layout" and "The place of the confirmation". A function here has no state, so a test calls it.
public enum LibraryLayout {
  /// The height of `window-list-top` and of `window-list-bottom` in pixels of the look
  /// (`docs/design/skin.md`, "Numbers": `list-top-height` and `list-bottom-height`).
  static let topPixels = 20
  static let bottomPixels = 38

  /// The height of the picture `window-main` in pixels of the look.
  static var mainWindowPixels: Int { PictureName.windowMain.pixelSize.height }

  /// The place in points of the edge that is `n` pixels of the look from the top left pixel of a
  /// picture: the nearest screen pixel, as `PixelGrid` of the kit puts it.
  public static func edge(_ n: Int, pixel: Double, scale: Double) -> CGFloat {
    guard scale > 0 else { return 0 }
    return CGFloat((Double(n) * pixel * scale).rounded() / scale)
  }

  /// The height of the place of the rows, in points: the window less its top and its bottom. A
  /// window that is not as high as the two pictures has no place for rows.
  public static func rowsHeight(window: CGFloat, pixel: Double, scale: Double) -> CGFloat {
    let top = edge(topPixels, pixel: pixel, scale: scale)
    let bottom = edge(bottomPixels, pixel: pixel, scale: scale)
    return max(0, window - top - bottom)
  }

  /// The count of pixels of the look that a stage needs to hold `height` points: it is a whole
  /// count, up. A pixel that is not above 0 gives 0.
  public static func stageRows(height: CGFloat, pixel: Double) -> Int {
    guard pixel > 0, pixel.isFinite, height > 0, height.isFinite else { return 0 }
    return Int((Double(height) / pixel).rounded(.up)) + 1
  }

  /// The top of the confirmation in points from the top of the screen, by the place `list-confirm`
  /// of `docs/design/skin.md`. `placeTop` is the top of that place in pixels of the look, and it is
  /// negative: the top of the confirmation is that many pixels over the end of the rows. Each line
  /// of the text over three puts it `linePixels` higher, so the actions stay where they are. It is
  /// never over the top of the rows. Each distance is moved to the nearest screen pixel, as `edge`
  /// does.
  ///
  /// The end of the rows is the top of `window-list-bottom`: the screen less the bottom inset and
  /// the picture. The top of the rows is the top inset, the main window and `window-list-top`.
  public static func confirmationTop(
    placeTop: Int, screenHeight: CGFloat, topInset: CGFloat, bottomInset: CGFloat,
    extraLines: Int, linePixels: Int, pixel: Double, scale: Double
  ) -> CGFloat {
    guard screenHeight > 0, screenHeight.isFinite, scale > 0 else { return 0 }
    let rowsEnd = screenHeight - bottomInset - edge(bottomPixels, pixel: pixel, scale: scale)
    let rowsTop =
      topInset + edge(mainWindowPixels, pixel: pixel, scale: scale)
      + edge(topPixels, pixel: pixel, scale: scale)
    let distance = edge(
      -placeTop + max(0, extraLines) * linePixels, pixel: pixel, scale: scale)
    return max(rowsTop, rowsEnd - distance)
  }

  /// How many lines of text the confirmation has over its three, from its height in points. The
  /// kit draws the picture `baseRows` pixels high for three lines and `lineRows` pixels more for
  /// each line over them, and `PixelGrid` moves each height to a screen pixel.
  public static func extraLines(
    height: CGFloat, baseRows: Int, lineRows: Int, pixel: Double, scale: Double
  ) -> Int {
    guard height.isFinite, lineRows > 0, pixel > 0 else { return 0 }
    let base = edge(baseRows, pixel: pixel, scale: scale)
    return max(0, Int(((Double(height - base)) / (Double(lineRows) * pixel)).rounded()))
  }
}
