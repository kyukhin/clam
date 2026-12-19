import SwiftUI

/// One thing a piece draws, in pixels of the look, over the origin of its own surface. A piece
/// lists them, in the order of drawing, and `PixelSurface` draws the list. Keeping the list apart
/// from the drawing lets a test read what a piece draws.
enum PixelOp: Equatable, Sendable {
  /// A flat rectangle.
  case fill(PixelRect, ColorName)
  /// The part `source` of a picture of the skin, with its top left pixel at `at`: one pixel of the
  /// picture for one pixel of the look.
  case picture(PictureName, source: PixelRect, at: PixelPoint)
  /// The painted pixels of a letter, or of the flat form of a picture, in a color, with the top
  /// left of its box at `at`.
  case shape(LetterShape, at: PixelPoint, ColorName)
  /// A letter that the alphabet lacks, from the system font, in a box that starts at `at`. The font
  /// is `rows` pixels of the look high.
  case system(String, rows: Int, at: PixelPoint, ColorName)
}

/// What `PixelSurface` draws: the size of the surface in pixels of the look and the list of things
/// to draw over it.
struct PixelDrawing: Equatable, Sendable {
  var width: Int
  var height: Int
  var ops: [PixelOp] = []

  /// The same drawing, with `other` drawn over it at `at`.
  mutating func add(_ other: [PixelOp], at origin: PixelPoint = PixelPoint(0, 0)) {
    ops.append(contentsOf: other.map { $0.moved(by: origin) })
  }
}

extension PixelOp {
  func moved(by origin: PixelPoint) -> PixelOp {
    func shift(_ point: PixelPoint) -> PixelPoint {
      PixelPoint(point.x + origin.x, point.y + origin.y)
    }
    switch self {
    case .fill(let rect, let color): return .fill(rect.moved(origin.x, origin.y), color)
    case .picture(let name, let source, let at):
      return .picture(name, source: source, at: shift(at))
    case .shape(let shape, let at, let color): return .shape(shape, at: shift(at), color)
    case .system(let text, let rows, let at, let color):
      return .system(text, rows: rows, at: shift(at), color)
    }
  }
}
