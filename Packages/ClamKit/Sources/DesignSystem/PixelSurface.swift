import SwiftUI

/// A surface that draws a `PixelDrawing` with the skin of the environment, on the grid of the
/// screen. It is the one place where pixels of the look become points. It has no accessibility
/// element of its own: the piece that uses it says what VoiceOver reads.
///
/// A picture is drawn by nearest neighbor, so each pixel of the file is a block of flat color. A
/// rectangle and a letter are drawn edge by edge on the same grid.
struct PixelSurface: View {
  let drawing: PixelDrawing

  /// No edge of a rectangle is smoothed: an edge is on a screen pixel or it moves to one.
  private static let hardEdges = FillStyle(antialiased: false)

  @Environment(\.skin) private var skin
  @Environment(\.displayScale) private var displayScale

  var body: some View {
    let grid = PixelGrid(pixel: skin.points(.pixel), scale: displayScale)
    let skin = skin
    let pictures = pictureImages(of: drawing.ops, in: skin)
    Canvas { context, _ in
      for op in drawing.ops {
        draw(op, in: &context, grid: grid, skin: skin, pictures: pictures)
      }
    }
    .frame(
      width: grid.edge(drawing.width), height: grid.edge(drawing.height), alignment: .topLeading)
  }

  private func pictureImages(of ops: [PixelOp], in skin: any Skin) -> [PictureName: Image] {
    var images: [PictureName: Image] = [:]
    for case .picture(let name, _, _) in ops where images[name] == nil {
      images[name] = skin.picture(name)
    }
    return images
  }

  private func draw(
    _ op: PixelOp, in context: inout GraphicsContext, grid: PixelGrid, skin: any Skin,
    pictures: [PictureName: Image]
  ) {
    switch op {
    case .fill(let rect, let color):
      context.fill(
        Path(grid.rect(rect)), with: .color(skin.color(color)), style: Self.hardEdges)
    case .picture(let name, let source, let at):
      guard let image = pictures[name] else { return }
      drawPicture(
        image, size: name.pixelSize, source: source, at: at, in: &context, grid: grid)
    case .shape(let shape, let at, let color):
      var path = Path()
      for run in shape.runs {
        path.addRect(
          grid.rect(PixelRect(at.x + run.column, at.y + run.row, run.length, 1)))
      }
      context.fill(path, with: .color(skin.color(color)), style: Self.hardEdges)
    case .system(let text, let points, let at, let color):
      let resolved = context.resolve(
        Text(verbatim: text).font(.system(size: points)).foregroundStyle(skin.color(color)))
      context.draw(resolved, at: grid.point(at), anchor: .topLeading)
    }
  }

  private func drawPicture(
    _ image: Image, size: PixelSize, source: PixelRect, at: PixelPoint,
    in context: inout GraphicsContext, grid: PixelGrid
  ) {
    let origin = PixelPoint(at.x - source.x, at.y - source.y)
    var layer = context
    layer.clip(
      to: Path(grid.rect(PixelRect(at.x, at.y, source.width, source.height))),
      style: Self.hardEdges)
    let resolved = layer.resolve(image.interpolation(.none))
    layer.draw(
      resolved, in: grid.rect(PixelRect(origin.x, origin.y, size.width, size.height)))
  }
}
