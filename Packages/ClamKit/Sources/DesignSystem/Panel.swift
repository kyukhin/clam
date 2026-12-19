import SwiftUI

/// A window: its picture, or a part of it, and over it the places of what stands there (spec E-05,
/// "The kit", Panel). The picture is drawn pixel for pixel, so each pixel of the file is
/// `pixel` points, with each edge on the nearest screen pixel. A skin that has no picture for the
/// window gets a plain box of the same size.
///
/// `crop` is the part of the picture to show, in pixels of the file. The content is placed from the
/// top left pixel of the whole picture, as `docs/design/skin.md` counts the places of a window, so
/// a place of the skin lands on its pixel in a part of the picture too. A panel in a panel is a
/// sunken box, which the picture of the window already holds.
///
/// A panel draws and does not speak. The screen makes it an element, or hides it, as the screen
/// needs.
public struct Panel<Content: View>: View {
  private let picture: PictureName
  private let crop: PixelRect
  private let content: Content

  @Environment(\.skin) private var skin
  @Environment(\.pictureGrid) private var grid

  public init(
    _ picture: PictureName, crop: PixelRect? = nil, @ViewBuilder content: () -> Content
  ) {
    self.picture = picture
    self.crop =
      crop
      ?? PixelRect(0, 0, picture.pixelSize.width, picture.pixelSize.height)
    self.content = content()
  }

  public var body: some View {
    // The picture counts its pixels from its own top left pixel, so a part of it has the screen
    // pixels that the whole picture has there.
    let part = grid.placed(at: PixelPoint(crop.x, crop.y))
    let size = part.size(width: crop.width, height: crop.height)
    let origin = grid.point(PixelPoint(crop.x, crop.y))
    ZStack(alignment: .topLeading) {
      PixelSurface(drawing: Self.drawing(of: picture, crop: crop, in: skin))
        .environment(\.pixelOrigin, part.origin)
      content
        .frame(
          width: size.width + origin.x, height: size.height + origin.y, alignment: .topLeading
        )
        .offset(x: -origin.x, y: -origin.y)
    }
    .frame(width: size.width, height: size.height, alignment: .topLeading)
    .pixelPicture()
  }

  /// What the panel draws under its content: the picture, or a plain box where the skin has none.
  static func drawing(of picture: PictureName, crop: PixelRect, in skin: any Skin) -> PixelDrawing {
    if skin.picture(picture) != nil {
      PixelDrawing(
        width: crop.width, height: crop.height,
        ops: [.picture(picture, source: crop, at: PixelPoint(0, 0))])
    } else {
      PixelDrawing(
        width: crop.width, height: crop.height,
        ops: [.fill(PixelRect(0, 0, crop.width, crop.height), .frameFace)])
    }
  }
}

extension Panel where Content == EmptyView {
  public init(_ picture: PictureName, crop: PixelRect? = nil) {
    self.init(picture, crop: crop) { EmptyView() }
  }
}
