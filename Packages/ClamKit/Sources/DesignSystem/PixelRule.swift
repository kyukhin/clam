import SwiftUI

/// The rule of `pixel` (`docs/design/skin.md`, "Numbers"; spec E-05, "The skin contract"): one
/// pixel of the look is the width of the screen divided by `window-width`, so each window fills the
/// width of each phone. No skin gives it: the view that holds a window (`PixelStage`) sets the
/// environment value `pixel` from its width, and a piece reads it from there.
public enum PixelRule {
  /// The width of the reference phone, the iPhone 16, in points.
  public static let referenceWidth = 393.0

  /// `pixel` of a piece outside a view that holds a window: the width of the reference phone
  /// divided by `window-width`, which is 393/275 points.
  public static var referencePixel: Double {
    referenceWidth / NumberName.windowWidth.standard.value
  }

  /// `pixel` of a screen `width` points wide, for the skin.
  public static func pixel(width: Double, in skin: any Skin) -> Double {
    width / skin.number(.windowWidth).value
  }

  /// The most pixels of the look that `tap-min` is, so a window of a narrow screen, as Display Zoom
  /// makes it, keeps its tap areas inside it: 33 pixels, which is 38.4 points at 320 points wide.
  public static let tapMinMostPixels = 33

  /// `tap-min` as a whole count of pixels of the look: its points divided by `pixel`, up to a whole
  /// count, and `tapMinMostPixels` at most. It is 33, 31 and 28 at 375, 393 and 440 points wide.
  /// A `pixel` that is not finite or not above 0, as a stage of width 0 gives, has no points to
  /// divide by: it is `tapMinMostPixels`.
  public static func tapMinPixels(pixel: Double, in skin: any Skin) -> Int {
    guard pixel.isFinite, pixel > 0 else { return tapMinMostPixels }
    // The tiny allowance keeps 33.0000001 from becoming 34.
    let wanted = Int((skin.number(.tapMin).value / pixel - 1e-9).rounded(.up))
    return min(wanted, tapMinMostPixels)
  }

  /// The side in points of a tap area of `tap-min`: its pixels of the look.
  public static func tapMinPoints(pixel: Double, in skin: any Skin) -> CGFloat {
    CGFloat(Double(tapMinPixels(pixel: pixel, in: skin)) * pixel)
  }
}

private struct PixelKey: EnvironmentKey {
  static let defaultValue = PixelRule.referencePixel
}

extension EnvironmentValues {
  /// The points in one pixel of the look. `PixelStage` sets it from its width. It is the pixel of
  /// the reference phone (`PixelRule.referencePixel`) for a piece outside such a view. Only
  /// `DesignSystem` sets it: the setter is internal.
  public internal(set) var pixel: Double {
    get { self[PixelKey.self] }
    set { self[PixelKey.self] = newValue }
  }

  /// The place of the top left pixel of a content in pixels of the picture under it: `(0, 0)` for a
  /// picture itself, and for a content what `pixelPlaced` adds up (`PixelGrid`).
  @Entry var pixelOrigin: PixelPoint = PixelPoint(0, 0)

  /// How a pixel of the look lands on the screen here.
  var pixelGrid: PixelGrid {
    PixelGrid(pixel: pixel, scale: displayScale, origin: pixelOrigin)
  }

  /// The grid of a picture itself: the origin is its own top left pixel, whatever it stands in.
  var pictureGrid: PixelGrid {
    PixelGrid(pixel: pixel, scale: displayScale)
  }
}

extension View {
  /// Makes the view a picture for the rule of the edges: its content counts its pixels from the top
  /// left pixel of the view. A window, a message, a confirmation, a task window and a row are
  /// pictures.
  func pixelPicture() -> some View {
    environment(\.pixelOrigin, PixelPoint(0, 0))
  }
}
