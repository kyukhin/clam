import CoreGraphics

@testable import DesignSystem

/// A phone of the tests: the width of its screen in points and its screen pixels for a point. One
/// pixel of the look is the width divided by 275 (`docs/design/skin.md`, "The windows and the pixel
/// of the look"). The three phones are the smallest one (375 points, 2 screen pixels for a point),
/// the reference phone (393, 3) and the widest one (440, 3).
struct Phone: CustomStringConvertible, Sendable {
  let width: Double
  let scale: Double

  static let smallest = Phone(width: 375, scale: 2)
  static let reference = Phone(width: 393, scale: 3)
  static let widest = Phone(width: 440, scale: 3)
  static let all = [smallest, reference, widest]

  var description: String { "\(Int(width)) points, \(Int(scale)) screen pixels for a point" }

  /// Points in a pixel of the look.
  var pixel: Double { width / 275 }

  var grid: PixelGrid { PixelGrid(pixel: pixel, scale: scale) }

  /// The screen pixel at which edge `n` of a picture is: `n` times `pixel` from the top left pixel
  /// of the picture, in screen pixels, moved to the nearest screen pixel.
  func edge(_ n: Int) -> Int {
    Int((Double(n) * width * scale / 275).rounded())
  }

  /// Screen pixels in `n` pixels of the look that start at the pixel `from` of the picture.
  func screenPixels(_ n: Int, from: Int = 0) -> Int { edge(from + n) - edge(from) }
}
