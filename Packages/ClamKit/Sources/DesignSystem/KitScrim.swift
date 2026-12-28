import CoreGraphics
import Foundation
import SwiftUI
import UIKit

/// The pattern behind a confirmation, as screen pixels (`docs/design/skin.md`, "The windows and the
/// pixel of the look": `scrim`). It counts its squares from the top left pixel of the screen. A
/// square is one pixel of the look, so a row of the pattern has `columns` squares, and the screen
/// cuts the last row. Each edge of a square is where the rule of a picture puts it (`PixelGrid`).
/// The square in column `c` and row `r`, each counted from 0, has the color when `c` plus `r` is an
/// even number. Through each other square the user sees the screen behind it.
struct ScrimPattern: Equatable {
  /// The squares in a row: `window-width`.
  let columns: Int
  /// The squares in a column, with the one that the screen cuts.
  let rows: Int
  /// The screen in screen pixels.
  let width: Int
  let height: Int
  private let grid: PixelGrid

  /// The pattern of a screen of `size` points that has `scale` screen pixels for a point.
  init(size: CGSize, scale: Double, columns: Int) {
    self.columns = columns
    width = Int((Double(size.width) * scale).rounded())
    height = Int((Double(size.height) * scale).rounded())
    let pixel = columns > 0 ? Double(size.width) / Double(columns) : 0
    grid = PixelGrid(pixel: pixel, scale: scale)
    // The first row that ends under the last screen row is the last row: the screen cuts it. A
    // screen with a width of 0 has a pixel of 0 and no row.
    var rows = 0
    if pixel > 0 { while grid.screenEdge(rows) < height { rows += 1 } }
    self.rows = rows
  }

  /// The screen pixel where the edge `n` of the squares is, from the top left pixel of the screen.
  func edge(_ n: Int) -> Int { grid.screenEdge(n) }

  /// Whether the square in `column` and `row` has the color.
  func isColored(column: Int, row: Int) -> Bool { (column + row) % 2 == 0 }

  /// The bitmap: four bytes for each screen pixel, red, green, blue and alpha with the color
  /// premultiplied, from the top left. A pixel of a square that has the color holds `color`, and
  /// each other pixel is transparent.
  func bytes(color: [UInt8]) -> [UInt8] {
    guard width > 0, height > 0, color.count == 4 else { return [] }
    var bytes = [UInt8](repeating: 0, count: width * height * 4)
    bytes.withUnsafeMutableBytes { buffer in
      guard let base = buffer.baseAddress else { return }
      let rowBytes = width * 4
      for row in 0..<rows {
        let top = edge(row)
        let bottom = min(edge(row + 1), height)
        guard bottom > top else { continue }
        // The first screen row of the row of squares, square by square; the others are copies.
        let first = base.advanced(by: top * rowBytes).assumingMemoryBound(to: UInt8.self)
        for column in 0..<columns where isColored(column: column, row: row) {
          let left = edge(column)
          let right = min(edge(column + 1), width)
          guard right > left else { continue }
          for x in left..<right {
            for byte in 0..<4 { first[x * 4 + byte] = color[byte] }
          }
        }
        for y in (top + 1)..<max(bottom, top + 1) {
          memcpy(base.advanced(by: y * rowBytes), first, rowBytes)
        }
      }
    }
    return bytes
  }

  /// The bitmap as an image, or nil for a screen with no pixel.
  func image(color: [UInt8]) -> CGImage? {
    let bytes = bytes(color: color)
    guard !bytes.isEmpty, let provider = CGDataProvider(data: Data(bytes) as CFData),
      let space = CGColorSpace(name: CGColorSpace.sRGB)
    else { return nil }
    return CGImage(
      width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32,
      bytesPerRow: width * 4, space: space,
      bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
      provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
  }
}

/// The pattern behind a confirmation (spec E-07, "The kit"). It covers the whole screen with the
/// two insets of iOS, and a square is one pixel of the look: the width of the screen divided by
/// `window-width`. It is drawn as one bitmap of screen pixels, so no edge is soft and the squares
/// of a row differ by one screen pixel at most.
///
/// The pattern takes each touch, so nothing behind it answers one, and it is no element for
/// VoiceOver. The screen puts the confirmation over it.
public struct KitScrim: View {
  @Environment(\.skin) private var skin
  @Environment(\.displayScale) private var displayScale

  public init() {}

  public var body: some View {
    GeometryReader { proxy in
      ScrimSurface(
        size: proxy.size, scale: Double(displayScale), color: skin.color(.scrim),
        columns: Int(skin.number(.windowWidth).value))
    }
    .ignoresSafeArea()
    .contentShape(Rectangle())
    .onTapGesture {}
    .accessibilityHidden(true)
  }
}

/// The bitmap of a pattern in a frame of `size` points. The bitmap is made again only when the
/// size, the scale, the color or the count of columns changes, as it is a few million bytes.
private struct ScrimSurface: View {
  let size: CGSize
  let scale: Double
  let color: Color
  let columns: Int

  @State private var made = ScrimBitmaps()

  var body: some View {
    let pattern = ScrimPattern(size: size, scale: scale, columns: columns)
    ZStack(alignment: .topLeading) {
      if let image = made.image(pattern, color: color) {
        Image(decorative: image, scale: CGFloat(scale))
          .interpolation(.none)
          .frame(width: size.width, height: size.height, alignment: .topLeading)
      }
    }
    .frame(width: size.width, height: size.height, alignment: .topLeading)
  }
}

/// The bitmap that a `ScrimSurface` made, so that a surface that is drawn again draws the same one.
@MainActor
private final class ScrimBitmaps {
  private var made: (pattern: ScrimPattern, color: [UInt8], image: CGImage?)?

  func image(_ pattern: ScrimPattern, color: Color) -> CGImage? {
    let bytes = Self.bytes(of: color)
    if let made, made.pattern == pattern, made.color == bytes { return made.image }
    let image = pattern.image(color: bytes)
    made = (pattern, bytes, image)
    return image
  }

  /// The four bytes of the color, with the color premultiplied by its alpha.
  private static func bytes(of color: Color) -> [UInt8] {
    var red: CGFloat = 0
    var green: CGFloat = 0
    var blue: CGFloat = 0
    var alpha: CGFloat = 0
    UIColor(color).getRed(&red, green: &green, blue: &blue, alpha: &alpha)
    func byte(_ value: CGFloat) -> UInt8 { UInt8((min(max(value, 0), 1) * 255).rounded()) }
    return [byte(red * alpha), byte(green * alpha), byte(blue * alpha), byte(alpha)]
  }
}
