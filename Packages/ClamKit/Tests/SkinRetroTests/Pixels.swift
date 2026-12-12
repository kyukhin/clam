import CoreGraphics
import Foundation
import ImageIO
import UIKit

/// Flat pixels: a color or nothing for each pixel, from the top left. Two sources make one, and the
/// tests compare them: an SVG file of `docs/design/graphics/`, and an image of the asset catalog.
struct Pixels: Equatable {
  struct ReadError: Error, CustomStringConvertible {
    let description: String
  }

  let width: Int
  let height: Int
  /// The color `0xrrggbb` of each pixel, or nil for a pixel that is not painted.
  private(set) var colors: [UInt32?]

  init(width: Int, height: Int) {
    self.width = width
    self.height = height
    colors = Array(repeating: nil, count: width * height)
  }

  func color(x: Int, y: Int) -> UInt32? { colors[y * width + x] }

  mutating func fill(x: Int, y: Int, width w: Int, height h: Int, color: UInt32) {
    for row in y..<(y + h) {
      for column in x..<(x + w) { colors[row * width + column] = color }
    }
  }

  /// The first pixel, in reading order, that differs from the same pixel of `other`, as a text, or
  /// nil when the two are the same. A test prints this and not the pixels, which are many.
  func firstDifference(from other: Pixels) -> String? {
    guard width == other.width, height == other.height else {
      return "the sizes differ: \(width) by \(height), \(other.width) by \(other.height)"
    }
    func text(_ color: UInt32?) -> String {
      color.map { String($0, radix: 16) } ?? "none"
    }
    for y in 0..<height {
      for x in 0..<width where color(x: x, y: y) != other.color(x: x, y: y) {
        return "at \(x), \(y): \(text(color(x: x, y: y))) and \(text(other.color(x: x, y: y)))"
      }
    }
    return nil
  }

  /// The count of pixels that are painted.
  var paintedCount: Int { colors.compactMap { $0 }.count }
}

// MARK: - From an SVG file

extension Pixels {
  /// Reads a file of `docs/design/graphics/`: a `rect`, paths of rectangles in the form
  /// `M x y h w v h h -w z`, or one embedded PNG, painted in the order they stand. Anything else
  /// is an error, so a file that this reader would draw wrong cannot pass.
  static func fromSVG(named name: String, file: StaticString = #filePath) throws -> Pixels {
    let text = try String(
      contentsOf: Repository.url("docs/design/graphics/\(name).svg", file: file), encoding: .utf8)
    guard let svg = text.firstMatch(of: #/<svg [^>]*>/#)?.output else {
      throw ReadError(description: "\(name): no svg tag")
    }
    let size = try numbers(["width", "height"], in: String(svg))
    var pixels = Pixels(width: size[0], height: size[1])
    for match in text.matches(of: #/<(rect|path|image) [^>]*>/#) {
      let tag = String(match.output.0)
      switch match.output.1 {
      case "rect":
        let box = try numbers(["width", "height"], in: tag)
        pixels.fill(x: 0, y: 0, width: box[0], height: box[1], color: try fill(of: tag))
      case "path":
        let color = try fill(of: tag)
        for r in try rectangles(in: try attribute("d", in: tag)) {
          pixels.fill(x: r[0], y: r[1], width: r[2], height: r[3], color: color)
        }
      default:
        let href = try attribute("href", in: tag)
        let prefix = "data:image/png;base64,"
        guard href.hasPrefix(prefix),
          let data = Data(base64Encoded: String(href.dropFirst(prefix.count)))
        else { throw ReadError(description: "\(name): not an embedded PNG") }
        pixels = try fromPNG(data)
        guard pixels.width == size[0], pixels.height == size[1] else {
          throw ReadError(description: "\(name): the embedded PNG has another size")
        }
      }
    }
    return pixels
  }

  private static func attribute(_ name: String, in tag: String) throws -> String {
    guard let range = tag.range(of: " \(name)=\"") else {
      throw ReadError(description: "no attribute \(name) in \(tag.prefix(60))")
    }
    let rest = tag[range.upperBound...]
    guard let end = rest.firstIndex(of: "\"") else {
      throw ReadError(description: "attribute \(name) is not closed")
    }
    return String(rest[..<end])
  }

  private static func numbers(_ names: [String], in tag: String) throws -> [Int] {
    try names.map { name in
      guard let value = Int(try attribute(name, in: tag)) else {
        throw ReadError(description: "attribute \(name) is not a whole number")
      }
      return value
    }
  }

  private static func fill(of tag: String) throws -> UInt32 {
    let text = try attribute("fill", in: tag)
    guard text.count == 7, text.hasPrefix("#"), let value = UInt32(text.dropFirst(), radix: 16)
    else { throw ReadError(description: "a fill that is not #rrggbb: \(text)") }
    return value
  }

  /// The rectangles `[x, y, width, height]` of a path that is made of them and of nothing else.
  private static func rectangles(in data: String) throws -> [[Int]] {
    var found: [[Int]] = []
    var rest = Substring(data)
    while !rest.isEmpty {
      guard let match = rest.prefixMatch(of: #/M(\d+) (\d+)h(\d+)v(\d+)h-(\d+)z/#),
        let x = Int(match.output.1), let y = Int(match.output.2), let w = Int(match.output.3),
        let h = Int(match.output.4), Int(match.output.5) == w
      else { throw ReadError(description: "a path that is not rectangles: \(rest.prefix(40))") }
      found.append([x, y, w, h])
      rest = rest[match.range.upperBound...]
    }
    return found
  }
}

// MARK: - From a PNG file and from an image

extension Pixels {
  static func fromPNG(_ data: Data) throws -> Pixels {
    guard let source = CGImageSourceCreateWithData(data as CFData, nil),
      let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
    else { throw ReadError(description: "not a PNG file") }
    return try fromImage(image)
  }

  /// The pixels of an image, one pixel of the image for one pixel here, in the sRGB color space. A
  /// pixel with some alpha but not all is an error: the look has none.
  static func fromImage(_ image: CGImage) throws -> Pixels {
    let width = image.width
    let height = image.height
    var bytes = [UInt8](repeating: 0, count: width * height * 4)
    let drawn = bytes.withUnsafeMutableBytes { buffer -> Bool in
      guard let space = CGColorSpace(name: CGColorSpace.sRGB),
        let context = CGContext(
          data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8,
          bytesPerRow: width * 4, space: space,
          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
      else { return false }
      context.setBlendMode(.copy)
      context.interpolationQuality = .none
      context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
      return true
    }
    guard drawn else { throw ReadError(description: "cannot read the pixels of an image") }
    var pixels = Pixels(width: width, height: height)
    for y in 0..<height {
      for x in 0..<width {
        let at = (y * width + x) * 4
        switch bytes[at + 3] {
        case 0: continue
        case 255:
          pixels.fill(
            x: x, y: y, width: 1, height: 1,
            color: UInt32(bytes[at]) << 16 | UInt32(bytes[at + 1]) << 8 | UInt32(bytes[at + 2]))
        default: throw ReadError(description: "a pixel with some alpha at \(x), \(y)")
        }
      }
    }
    return pixels
  }
}
