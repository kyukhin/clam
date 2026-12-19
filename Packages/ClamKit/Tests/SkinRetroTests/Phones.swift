import DesignSystem
import SwiftUI
import Testing

/// A phone of the tests: the width of its screen in points and its screen pixels for a point.
/// `pixel` is the width divided by 275, so one pixel of the look is not a whole count of screen
/// pixels, and each edge is on the nearest screen pixel (`docs/design/skin.md`, "The windows and the
/// pixel of the look"). The three phones are the smallest one (375 points, 2 screen pixels for a
/// point), the reference phone (393, 3) and the widest one (440, 3).
struct Phone: CustomStringConvertible, Sendable, CustomTestStringConvertible {
  let width: Double
  let scale: Double

  static let smallest = Phone(width: 375, scale: 2)
  static let reference = Phone(width: 393, scale: 3)
  static let widest = Phone(width: 440, scale: 3)
  static let all = [smallest, reference, widest]

  var description: String { "\(Int(width)) points, \(Int(scale)) screen pixels for a point" }
  var testDescription: String { description }

  /// The screen pixel at which edge `n` of a picture is: `n` times `pixel` from the top left pixel
  /// of the picture, in screen pixels, moved to the nearest screen pixel.
  func edge(_ n: Int) -> Int {
    Int((Double(n) * width * scale / 275).rounded())
  }
}

extension Pixels {
  /// The pixels of `other` over these ones, with its top left pixel at `x` and `y`. A pixel of
  /// `other` that is not painted leaves the pixel under it.
  func overlaid(_ other: Pixels, x: Int, y: Int) -> Pixels {
    var result = self
    for row in 0..<other.height {
      for column in 0..<other.width {
        if let color = other.color(x: column, y: row) {
          result.fill(x: x + column, y: y + row, width: 1, height: 1, color: color)
        }
      }
    }
    return result
  }

  /// The first screen pixel that is not the color that `expected` gives to its pixel, as a text, or
  /// nil. `expected` is in pixels of the look, with its top left pixel at pixel `x` and `y` of the
  /// picture that the screen shows from its top left pixel: each pixel of the look is a block of
  /// screen pixels from the edge `x + column` to the edge after it. A pixel that `expected` does
  /// not paint is `background`. The screen can be larger than the blocks of `expected`.
  func firstBlockDifference(
    from expected: Pixels, x: Int = 0, y: Int = 0, background: UInt32 = 0, phone: Phone
  ) -> String? {
    let left = phone.edge(x)
    let top = phone.edge(y)
    for row in 0..<expected.height {
      for column in 0..<expected.width {
        let color = expected.color(x: column, y: row) ?? background
        for screenY in (phone.edge(y + row) - top)..<(phone.edge(y + row + 1) - top) {
          for screenX in (phone.edge(x + column) - left)..<(phone.edge(x + column + 1) - left)
          where self.color(x: screenX, y: screenY) != color {
            return "pixel \(column), \(row) of the look, screen pixel \(screenX), \(screenY)"
          }
        }
      }
    }
    return nil
  }
}

/// The render of a view in a stage of `rows` pixels of the look that fills the width of `phone`,
/// with `skin`. The stage has the color `screen-back`, so no pixel of the render is transparent.
@MainActor
func renderStage(
  _ view: some View, rows: Int, phone: Phone, skin: any Skin
) throws -> Pixels {
  let stage = PixelStage(height: rows) { view }.frame(width: phone.width)
  let renderer = ImageRenderer(
    content: stage.environment(\.skin, skin).environment(\.displayScale, phone.scale))
  renderer.scale = phone.scale
  return try Pixels.fromImage(try #require(renderer.cgImage))
}
