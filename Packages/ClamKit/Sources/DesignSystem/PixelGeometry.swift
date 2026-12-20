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

/// How a pixel of the look lands on the screen. A pixel of the look is `pixel` points, which is not
/// a whole count of screen pixels, so each edge is moved to the nearest screen pixel. An edge is
/// never soft, and a pixel of the look is a whole count of screen pixels, one more or one less than
/// its neighbor (`docs/design/skin.md`, "The windows and the pixel of the look").
///
/// A picture counts its pixels from its own top left pixel. A content that stands over a picture
/// counts them from the top left pixel of that picture: `origin` is the place of the top left pixel
/// of the content in pixels of that picture, so edge `n` of the content is edge `origin + n` of the
/// picture. The lit word stereo of the main window starts at the pixel 241 of the window and its
/// top line 5 pixels later: on a screen of 393 points that line starts at screen pixel 1055, which
/// is edge 246 of the window, and not at screen pixel 1054, which is 241 pixels and 5 pixels each
/// moved by itself.
struct PixelGrid: Equatable, Sendable {
  /// Points in a pixel of the look.
  let pixel: Double
  /// Screen pixels in a point.
  let scale: Double
  /// The place of the top left pixel of what the grid counts for, in pixels of the picture under
  /// it. It is the origin of a picture itself.
  var origin = PixelPoint(0, 0)

  /// The place in points of the edge that is `n` pixels of the look from the top left pixel of the
  /// picture.
  func edge(_ n: Int) -> CGFloat {
    CGFloat(screenEdge(n)) / CGFloat(scale)
  }

  /// The same edge in screen pixels from the top left pixel of the picture.
  func screenEdge(_ n: Int) -> Int {
    Int((Double(n) * pixel * scale).rounded())
  }

  /// The place in points, from the left of the content, of the edge that is `n` pixels from it.
  func x(_ n: Int) -> CGFloat { edge(origin.x + n) - edge(origin.x) }

  /// The place in points, from the top of the content, of the edge that is `n` pixels from it.
  func y(_ n: Int) -> CGFloat { edge(origin.y + n) - edge(origin.y) }

  /// The grid of a content that stands `at` pixels from the top left pixel of this content.
  func placed(at: PixelPoint) -> PixelGrid {
    PixelGrid(pixel: pixel, scale: scale, origin: PixelPoint(origin.x + at.x, origin.y + at.y))
  }

  func point(_ point: PixelPoint) -> CGPoint {
    CGPoint(x: x(point.x), y: y(point.y))
  }

  func rect(_ rect: PixelRect) -> CGRect {
    let left = x(rect.x)
    let top = y(rect.y)
    return CGRect(
      x: left, y: top, width: x(rect.x + rect.width) - left,
      height: y(rect.y + rect.height) - top)
  }

  func size(width: Int, height: Int) -> CGSize {
    CGSize(width: x(width), height: y(height))
  }
}
