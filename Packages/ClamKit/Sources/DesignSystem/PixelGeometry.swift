import CoreGraphics

/// A place in pixels of the look, from the top left corner of what it is counted in.
public struct PixelPoint: Equatable, Sendable {
  public let x: Int
  public let y: Int

  public init(_ x: Int, _ y: Int) {
    self.x = x
    self.y = y
  }
}

/// A rectangle in pixels of the look.
public struct PixelRect: Equatable, Sendable {
  public let x: Int
  public let y: Int
  public let width: Int
  public let height: Int

  public init(_ x: Int, _ y: Int, _ width: Int, _ height: Int) {
    self.x = x
    self.y = y
    self.width = width
    self.height = height
  }

  /// The same rectangle, moved by `dx` and `dy`.
  public func moved(_ dx: Int, _ dy: Int) -> PixelRect {
    PixelRect(x + dx, y + dy, width, height)
  }
}

/// How a pixel of the look lands on the screen. A pixel of the look is `pixel` points. On the
/// reference phone that is 4 of its 3 screen pixels for a point, so each edge falls on a screen
/// pixel. On another phone an edge is moved to the nearest screen pixel, so an edge is never soft
/// and a pixel of the look is a whole count of screen pixels, one more or one less than its
/// neighbor (`docs/design/skin.md`, "The windows and the pixel of the look").
struct PixelGrid: Equatable, Sendable {
  /// Points in a pixel of the look.
  let pixel: Double
  /// Screen pixels in a point.
  let scale: Double

  /// The place in points of the edge that is `n` pixels of the look from the origin.
  func edge(_ n: Int) -> CGFloat {
    CGFloat((Double(n) * pixel * scale).rounded() / scale)
  }

  func point(_ point: PixelPoint) -> CGPoint {
    CGPoint(x: edge(point.x), y: edge(point.y))
  }

  func rect(_ rect: PixelRect) -> CGRect {
    let left = edge(rect.x)
    let top = edge(rect.y)
    return CGRect(
      x: left, y: top, width: edge(rect.x + rect.width) - left,
      height: edge(rect.y + rect.height) - top)
  }

  func size(width: Int, height: Int) -> CGSize {
    CGSize(width: edge(width), height: edge(height))
  }
}
