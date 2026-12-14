import SwiftUI

extension View {
  /// Puts the view with its top left corner `x` and `y` pixels of the look from the top left corner
  /// of the piece it stands in. The piece has to align its content to the top left, as `Panel` and
  /// `PixelStage` do.
  public func pixelPlaced(x: Int, y: Int) -> some View {
    modifier(PixelPlacement(point: PixelPoint(x, y)))
  }
}

private struct PixelPlacement: ViewModifier {
  let point: PixelPoint

  @Environment(\.skin) private var skin
  @Environment(\.displayScale) private var displayScale

  func body(content: Content) -> some View {
    let grid = PixelGrid(pixel: skin.points(.pixel), scale: displayScale)
    let at = grid.point(point)
    content.offset(x: at.x, y: at.y)
  }
}

/// A stage with the color `screen-back`, `width` points wide and `height` pixels of the look high,
/// over which pieces stand each at its own place (`pixelPlaced`). The kit gallery draws each board
/// on one, 393 points wide as the reference phone is.
public struct PixelStage<Content: View>: View {
  private let width: CGFloat
  private let height: Int
  private let content: Content

  @Environment(\.skin) private var skin
  @Environment(\.displayScale) private var displayScale

  public init(width: CGFloat, height: Int, @ViewBuilder content: () -> Content) {
    self.width = width
    self.height = height
    self.content = content()
  }

  public var body: some View {
    let grid = PixelGrid(pixel: skin.points(.pixel), scale: displayScale)
    let size = CGSize(width: width, height: grid.edge(height))
    ZStack(alignment: .topLeading) {
      skin.color(.screenBack)
      content
    }
    .frame(width: size.width, height: size.height, alignment: .topLeading)
    .clipped()
  }
}
