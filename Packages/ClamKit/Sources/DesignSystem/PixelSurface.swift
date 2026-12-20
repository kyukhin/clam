import SwiftUI

/// A surface that draws a `PixelDrawing` with the skin of the environment, on the grid of the
/// screen. The surface counts its pixels from the top left pixel of the picture that it stands over
/// (`PixelGrid`). It is the one place where pixels of the look become points.
///
/// A picture is drawn as a bitmap of screen pixels (`PictureBitmap`), so each pixel of the file is
/// a block of flat color. A rectangle and a letter are drawn edge by edge on the same grid.
struct PixelSurface: View {
  let drawing: PixelDrawing

  /// No edge of a rectangle is smoothed: an edge is on a screen pixel or it moves to one.
  private static let hardEdges = FillStyle(antialiased: false)

  @Environment(\.skin) private var skin
  @Environment(\.pixelGrid) private var grid
  @State private var bitmaps = PictureBitmaps()

  var body: some View {
    let grid = grid
    let skin = skin
    let pictures = pictureBitmaps(of: drawing.ops, in: skin, grid: grid)
    Canvas { context, _ in
      for (index, op) in drawing.ops.enumerated() {
        draw(op, in: &context, grid: grid, skin: skin, picture: pictures[index])
      }
    }
    .frame(
      width: grid.x(drawing.width), height: grid.y(drawing.height), alignment: .topLeading)
  }

  /// The bitmap of each picture of the drawing, by the place of its operation in the list.
  private func pictureBitmaps(
    of ops: [PixelOp], in skin: any Skin, grid: PixelGrid
  ) -> [Int: Bitmap] {
    var found: [Int: Bitmap] = [:]
    for (index, op) in ops.enumerated() {
      guard case .picture(let name, let source, let at) = op, let image = skin.picture(name)
      else { continue }
      if let bitmap = bitmaps.bitmap(name, image: image, source: source, at: at, grid: grid) {
        found[index] = Bitmap(image: bitmap.image, left: bitmap.left, top: bitmap.top)
      }
    }
    return found
  }

  /// A picture as a bitmap of screen pixels, and its place from the top left corner of the surface.
  struct Bitmap {
    let image: CGImage
    let left: Int
    let top: Int
  }

  private func draw(
    _ op: PixelOp, in context: inout GraphicsContext, grid: PixelGrid, skin: any Skin,
    picture: Bitmap?
  ) {
    switch op {
    case .fill(let rect, let color):
      context.fill(
        Path(grid.rect(rect)), with: .color(skin.color(color)), style: Self.hardEdges)
    case .picture:
      guard let picture else { return }
      // One pixel of the bitmap is one screen pixel, so nothing is stretched or smoothed.
      let resolved = context.resolve(Image(decorative: picture.image, scale: CGFloat(grid.scale)))
      context.draw(
        resolved,
        at: CGPoint(
          x: CGFloat(picture.left) / CGFloat(grid.scale),
          y: CGFloat(picture.top) / CGFloat(grid.scale)),
        anchor: .topLeading)
    case .shape(let shape, let at, let color):
      var path = Path()
      for run in shape.runs {
        path.addRect(
          grid.rect(PixelRect(at.x + run.column, at.y + run.row, run.length, 1)))
      }
      context.fill(path, with: .color(skin.color(color)), style: Self.hardEdges)
    case .system(let text, let rows, let at, let color):
      let points = Double(rows) * grid.pixel
      let resolved = context.resolve(
        Text(verbatim: text).font(.system(size: points)).foregroundStyle(skin.color(color)))
      context.draw(resolved, at: grid.point(at), anchor: .topLeading)
    }
  }
}
