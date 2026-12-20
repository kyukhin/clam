import CoreGraphics
import Foundation
import SwiftUI

/// A part of a picture of a skin as a bitmap of screen pixels, so that each pixel of the file is a
/// block of one color and each edge of a block is where the grid puts it (`PixelGrid`). A single
/// stretch of the image by a factor would put an edge on the nearest screen pixel only where the
/// factor is the same everywhere, and a picture over a window starts at an edge of that window, so
/// its factor is not.
@MainActor
enum PictureBitmap {
  /// The bitmap of the part `source` of the picture, with its top left pixel at `at` in the pixels
  /// of the content that `grid` counts for. `left` and `top` are its place in screen pixels from
  /// the top left corner of that content. Nil when the image does not render at the size of its
  /// file.
  static func make(
    _ image: Image, size: PixelSize, source: PixelRect, at: PixelPoint, grid: PixelGrid
  ) -> (image: CGImage, left: Int, top: Int)? {
    guard source.width > 0, source.height > 0, let map = PixelMap(image), map.width == size.width,
      map.height == size.height
    else { return nil }
    func screenX(_ n: Int) -> Int { Int((Double(grid.x(n)) * grid.scale).rounded()) }
    func screenY(_ n: Int) -> Int { Int((Double(grid.y(n)) * grid.scale).rounded()) }
    // The pixel `c` of the file is the pixel `at.x - source.x + c` of the content.
    let shiftX = at.x - source.x
    let shiftY = at.y - source.y
    let left = screenX(at.x)
    let top = screenY(at.y)
    let width = screenX(at.x + source.width) - left
    let height = screenY(at.y + source.height) - top
    guard width > 0, height > 0 else { return nil }
    var bytes = [UInt8](repeating: 0, count: width * height * 4)
    let rowBytes = width * 4
    bytes.withUnsafeMutableBytes { buffer in
      guard let base = buffer.baseAddress else { return }
      for row in source.y..<(source.y + source.height) {
        let rowStart = screenY(shiftY + row) - top
        let rowEnd = screenY(shiftY + row + 1) - top
        guard rowEnd > rowStart else { continue }
        // The first screen row of the pixel row, pixel by pixel; the others are copies of it.
        let first = base.advanced(by: rowStart * rowBytes).assumingMemoryBound(to: UInt8.self)
        for column in source.x..<(source.x + source.width) {
          let (red, green, blue, alpha) = map.bytes(x: column, y: row)
          let columnStart = screenX(shiftX + column) - left
          let columnEnd = screenX(shiftX + column + 1) - left
          for x in columnStart..<columnEnd {
            first[x * 4] = red
            first[x * 4 + 1] = green
            first[x * 4 + 2] = blue
            first[x * 4 + 3] = alpha
          }
        }
        for y in (rowStart + 1)..<rowEnd {
          memcpy(base.advanced(by: y * rowBytes), first, rowBytes)
        }
      }
    }
    guard let provider = CGDataProvider(data: Data(bytes) as CFData),
      let space = CGColorSpace(name: CGColorSpace.sRGB),
      let bitmap = CGImage(
        width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32,
        bytesPerRow: width * 4, space: space,
        bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
        provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
    else { return nil }
    return (bitmap, left, top)
  }
}

/// The bitmaps that a `PixelSurface` made, so that a surface that is drawn again draws the same
/// bitmap: a window picture is a few million screen pixels.
@MainActor
final class PictureBitmaps {
  private struct Key: Hashable {
    let name: PictureName
    let source: [Int]
    let at: [Int]
    let pixel: Double
    let scale: Double
    let origin: [Int]
  }

  private var made: [Key: (image: CGImage, left: Int, top: Int)?] = [:]

  func bitmap(
    _ name: PictureName, image: Image, source: PixelRect, at: PixelPoint, grid: PixelGrid
  ) -> (image: CGImage, left: Int, top: Int)? {
    let key = Key(
      name: name, source: [source.x, source.y, source.width, source.height], at: [at.x, at.y],
      pixel: grid.pixel, scale: grid.scale, origin: [grid.origin.x, grid.origin.y])
    if let known = made[key] { return known }
    let bitmap = PictureBitmap.make(
      image, size: name.pixelSize, source: source, at: at, grid: grid)
    made[key] = .some(bitmap)
    return bitmap
  }
}
