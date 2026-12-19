import CoreGraphics
import SwiftUI

/// The pixels of a picture of a skin, read once to know which of them are painted. A skin hands
/// pictures over as `Image` values, so the pixels come from a render at the scale 1, which is one
/// pixel of the file for one pixel of the render.
@MainActor
struct PixelMap {
  let width: Int
  let height: Int
  /// Red, green, blue and alpha of each pixel, from the top left, as 8-bit values with the color
  /// premultiplied by its alpha.
  private let bytes: [UInt8]

  /// Nil when the image does not render.
  init?(_ image: Image) {
    let renderer = ImageRenderer(content: image)
    renderer.scale = 1
    guard let rendered = renderer.cgImage, rendered.width > 0, rendered.height > 0 else {
      return nil
    }
    let width = rendered.width
    let height = rendered.height
    var bytes = [UInt8](repeating: 0, count: width * height * 4)
    let drawn = bytes.withUnsafeMutableBytes { buffer -> Bool in
      guard
        let context = CGContext(
          data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8,
          bytesPerRow: width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
      else { return false }
      context.interpolationQuality = .none
      context.draw(rendered, in: CGRect(x: 0, y: 0, width: width, height: height))
      return true
    }
    guard drawn else { return nil }
    self.width = width
    self.height = height
    self.bytes = bytes
  }

  /// The four bytes of the pixel, red, green, blue and alpha, with the color premultiplied by its
  /// alpha.
  func bytes(x: Int, y: Int) -> (UInt8, UInt8, UInt8, UInt8) {
    let index = (y * width + x) * 4
    return (bytes[index], bytes[index + 1], bytes[index + 2], bytes[index + 3])
  }

  /// Whether the pixel is not transparent.
  func isOpaque(x: Int, y: Int) -> Bool {
    bytes[(y * width + x) * 4 + 3] > 0
  }

  /// Whether the pixel is lit: not transparent and not black. A sheet of letters has an opaque
  /// black back, so a black pixel is the back of a letter and not a part of it.
  func isLit(x: Int, y: Int) -> Bool {
    let index = (y * width + x) * 4
    return bytes[index + 3] > 0 && max(bytes[index], bytes[index + 1], bytes[index + 2]) > 48
  }
}

/// A run of painted pixels in one row of a shape: its row, the column it starts at and its length.
struct PixelRun: Equatable, Sendable {
  let row: Int
  let column: Int
  let length: Int
}
