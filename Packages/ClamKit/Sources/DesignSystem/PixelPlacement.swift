import SwiftUI

extension View {
  /// Puts the view with its top left corner `x` and `y` pixels of the look from the top left corner
  /// of the piece it stands in. The piece has to align its content to the top left, as `Panel` and
  /// `PixelStage` do.
  ///
  /// The view counts its own pixels from the top left pixel of the picture that the piece is, so an
  /// edge of the view is on the same screen pixel as the edge of that picture (`PixelGrid`).
  public func pixelPlaced(x: Int, y: Int) -> some View {
    modifier(PixelPlacement(point: PixelPoint(x, y)))
  }
}

private struct PixelPlacement: ViewModifier {
  let point: PixelPoint

  @Environment(\.pixelGrid) private var grid

  func body(content: Content) -> some View {
    let at = grid.point(point)
    content
      .environment(\.pixelOrigin, grid.placed(at: point).origin)
      .offset(x: at.x, y: at.y)
  }
}

/// A stage with the color `screen-back` and `height` pixels of the look high, over which pieces
/// stand each at its own place (`pixelPlaced`). It is the view that holds a window: it is as wide
/// as its parent, and its content has `pixel` of that width (`PixelRule`).
///
/// `PixelStage(width:pixel:height:)` is the stage of the kit gallery until its boards fill the width
/// of the screen: `width` points wide, with the `pixel` it is given.
public struct PixelStage<Content: View>: View {
  private let width: CGFloat?
  private let givenPixel: Double?
  private let height: Int
  private let content: Content

  @Environment(\.skin) private var skin
  @Environment(\.displayScale) private var displayScale

  /// A stage as wide as its parent. The width is known in the frame that lays it out, so the first
  /// frame is drawn with the `pixel` of that width.
  public init(height: Int, @ViewBuilder content: () -> Content) {
    self.width = nil
    self.givenPixel = nil
    self.height = height
    self.content = content()
  }

  /// A stage `width` points wide, with `pixel` points in a pixel of the look.
  public init(width: CGFloat, pixel: Double, height: Int, @ViewBuilder content: () -> Content) {
    self.width = width
    self.givenPixel = pixel
    self.height = height
    self.content = content()
  }

  public var body: some View {
    if let width, let givenPixel {
      stage(width: width, pixel: givenPixel)
    } else {
      StageLayout(
        rows: height, columns: Int(skin.number(.windowWidth).value), scale: Double(displayScale)
      ) {
        GeometryReader { proxy in
          stage(
            width: proxy.size.width,
            pixel: PixelRule.pixel(width: Double(proxy.size.width), in: skin))
        }
      }
    }
  }

  private func stage(width: CGFloat, pixel: Double) -> some View {
    let grid = PixelGrid(pixel: pixel, scale: Double(displayScale))
    let size = CGSize(width: width, height: grid.edge(height))
    return ZStack(alignment: .topLeading) {
      skin.color(.screenBack)
      content
        .environment(\.pixel, pixel)
        .environment(\.pixelOrigin, PixelPoint(0, 0))
    }
    .frame(width: size.width, height: size.height, alignment: .topLeading)
    .clipped()
  }
}

/// The layout of a stage that takes the width of its parent: as wide as the parent proposes and
/// `rows` pixels of the look high, at the `pixel` of that width, to a whole screen pixel.
private struct StageLayout: Layout {
  let rows: Int
  let columns: Int
  let scale: Double

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    let width =
      proposal.width.flatMap { $0.isFinite ? Double($0) : nil } ?? PixelRule.referenceWidth
    let grid = PixelGrid(pixel: width / Double(columns), scale: scale)
    return CGSize(width: width, height: grid.edge(rows))
  }

  func placeSubviews(
    in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()
  ) {
    for subview in subviews {
      subview.place(at: bounds.origin, anchor: .topLeading, proposal: ProposedViewSize(bounds.size))
    }
  }
}
