// Makes the icon and the picture of the first screen of the app from the SVG files of
// docs/design/graphics. Run it from the root of the repository with the Swift of the selected
// Xcode:
//
//   swift scripts/make-icon.swift            writes the files
//   swift scripts/make-icon.swift --check    writes nothing; reads the files and fails on any
//                                            difference from what the run would write
//
// It needs nothing outside macOS and Xcode, and no `make` target runs it. It writes under
// App/Assets.xcassets/:
//
//   AppIcon.appiconset      the three variants of the icon: any appearance, dark and tinted. Each
//                           is a PNG file of 1024 by 1024 pixels with three channels and no alpha
//   launch-mark.imageset    the shell, 120 by 100 points, as three PNG files for one, two and three
//                           pixels for a point, with a clear background
//   launch-back.colorset    the color `launch-back` of docs/design/skin.md
//
// App/Info.plist names the last two in the key `UILaunchScreen`. iOS reads that key before any
// code runs, so these values do not follow the skin (spec E-05, "Decisions").
//
// Each SVG file is flat pixels: `path` elements of `M x y h w v h h -w z` rectangles with a fill,
// on a grid of `viewBox` units. One unit is a whole number of pixels of the file, so a pixel of
// the PNG file is the color of the square of the SVG file that holds it. The script stops at
// anything else, and at an icon that leaves a pixel unpainted.
//
// Spec: docs/specs/E-05-retro-design-and-ui-kit.md, "The icon and the first screen".

import Compression
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

struct ScriptError: Error, CustomStringConvertible {
  let description: String
  init(_ description: String) { self.description = description }
}

/// Flat pixels: four bytes for each pixel, red, green, blue and alpha, from the top left. A pixel
/// is either not painted (all zero) or painted with alpha 255.
struct Raster: Equatable {
  let width: Int
  let height: Int
  var rgba: [UInt8]

  init(width: Int, height: Int) {
    self.width = width
    self.height = height
    rgba = [UInt8](repeating: 0, count: width * height * 4)
  }

  mutating func fill(x: Int, y: Int, width w: Int, height h: Int, color: (UInt8, UInt8, UInt8))
    throws
  {
    guard x >= 0, y >= 0, w >= 0, h >= 0, x + w <= width, y + h <= height else {
      throw ScriptError("a rectangle is outside the picture: \(x) \(y) \(w) \(h)")
    }
    for row in y..<(y + h) {
      for column in x..<(x + w) {
        let at = (row * width + column) * 4
        rgba[at] = color.0
        rgba[at + 1] = color.1
        rgba[at + 2] = color.2
        rgba[at + 3] = 255
      }
    }
  }

  var isFullyPainted: Bool {
    stride(from: 3, to: rgba.count, by: 4).allSatisfy { rgba[$0] == 255 }
  }
}

// MARK: - The SVG files

func attribute(_ name: String, in tag: String) -> String? {
  guard let range = tag.range(of: " \(name)=\"") else { return nil }
  let rest = tag[range.upperBound...]
  guard let end = rest.firstIndex(of: "\"") else { return nil }
  return String(rest[..<end])
}

func parseColor(_ text: String) throws -> (UInt8, UInt8, UInt8) {
  guard text.count == 7, text.hasPrefix("#"), let value = UInt32(text.dropFirst(), radix: 16) else {
    throw ScriptError("not a color of the form #rrggbb: \(text)")
  }
  return (UInt8(value >> 16 & 255), UInt8(value >> 8 & 255), UInt8(value & 255))
}

/// The rectangles of a path made of `M x y h w v h h -w z`, and nothing else.
func rectangles(of path: String) throws -> [(x: Int, y: Int, width: Int, height: Int)] {
  var found: [(x: Int, y: Int, width: Int, height: Int)] = []
  for part in path.split(separator: "z", omittingEmptySubsequences: true) {
    let text = String(part)
    let scanner = Scanner(string: text)
    scanner.charactersToBeSkipped = nil
    guard scanner.scanString("M") != nil, let x = scanner.scanInt(), scanner.scanString(" ") != nil,
      let y = scanner.scanInt(), scanner.scanString("h") != nil, let width = scanner.scanInt(),
      scanner.scanString("v") != nil, let height = scanner.scanInt(),
      scanner.scanString("h") != nil,
      let back = scanner.scanInt(), back == -width, scanner.isAtEnd
    else {
      throw ScriptError("a path that is not a rectangle of M h v h z: \(text)")
    }
    found.append((x, y, width, height))
  }
  return found
}

/// The start tags of a file, as text from `<` to `>`.
func startTags(in text: String) -> [String] {
  var result: [String] = []
  var rest = Substring(text)
  while let start = rest.firstIndex(of: "<") {
    let tail = rest[start...]
    guard let end = tail.firstIndex(of: ">") else { break }
    let tag = String(tail[...end])
    if !tag.hasPrefix("</") { result.append(tag) }
    rest = tail[tail.index(after: end)...]
  }
  return result
}

/// Renders an SVG file of flat rectangles. The `width` and `height` of the file are its size in
/// points, and `scale` is the number of pixels for a point, so the result is `scale` times that
/// size. A unit of the viewBox is a whole number of points.
func render(_ url: URL, scale: Int) throws -> Raster {
  let name = url.lastPathComponent
  let text = try String(contentsOf: url, encoding: .utf8)
  let tags = startTags(in: text)
  guard let svg = tags.first, svg.hasPrefix("<svg "),
    let width = attribute("width", in: svg).flatMap({ Int($0) }),
    let height = attribute("height", in: svg).flatMap({ Int($0) }),
    let box = attribute("viewBox", in: svg)?.split(separator: " ").compactMap({ Int($0) }),
    box.count == 4, box[0] == 0, box[1] == 0, width % box[2] == 0, height % box[3] == 0,
    width / box[2] == height / box[3]
  else { throw ScriptError("\(name): no size, or a viewBox that does not divide the size") }
  let unit = width / box[2] * scale
  var raster = Raster(width: box[2] * unit, height: box[3] * unit)
  for tag in tags.dropFirst() {
    if tag.hasPrefix("<title>") { continue }
    guard tag.hasPrefix("<path "), let fill = attribute("fill", in: tag),
      let d = attribute("d", in: tag)
    else { throw ScriptError("\(name): an element that this script cannot read: \(tag)") }
    let color = try parseColor(fill)
    for r in try rectangles(of: d) {
      try raster.fill(
        x: r.x * unit, y: r.y * unit, width: r.width * unit, height: r.height * unit, color: color)
    }
  }
  return raster
}

// MARK: - The PNG files

/// Decodes a PNG of 8 bits, without interlacing, as RGB or RGBA, to the exact bytes of the file.
/// No color management touches them. `channels` is 3 or 4.
func decodePNG(_ data: Data) throws -> (raster: Raster, channels: Int) {
  let bytes = [UInt8](data)
  guard bytes.count > 8, Array(bytes[0..<8]) == [137, 80, 78, 71, 13, 10, 26, 10] else {
    throw ScriptError("not a PNG file")
  }
  func number(_ at: Int) -> Int {
    Int(bytes[at]) << 24 | Int(bytes[at + 1]) << 16 | Int(bytes[at + 2]) << 8 | Int(bytes[at + 3])
  }
  var position = 8
  var width = 0
  var height = 0
  var channels = 0
  var compressed: [UInt8] = []
  while position + 8 <= bytes.count {
    let length = number(position)
    let type = String(decoding: bytes[(position + 4)..<(position + 8)], as: UTF8.self)
    let body = position + 8
    if type == "IHDR" {
      width = number(body)
      height = number(body + 4)
      guard bytes[body + 8] == 8, bytes[body + 12] == 0 else {
        throw ScriptError("a PNG that is not of 8 bits, or that is interlaced")
      }
      switch bytes[body + 9] {
      case 2: channels = 3
      case 6: channels = 4
      default: throw ScriptError("a PNG that is neither RGB nor RGBA")
      }
    } else if type == "IDAT" {
      compressed += bytes[body..<(body + length)]
    }
    position = body + length + 4
  }
  guard width > 0, height > 0, compressed.count > 6 else { throw ScriptError("a PNG with no data") }
  let rowBytes = width * channels
  var inflated = [UInt8](repeating: 0, count: (rowBytes + 1) * height)
  // The data is a zlib stream; the framework reads the raw deflate stream inside it.
  let produced = compressed.withUnsafeBufferPointer { source in
    inflated.withUnsafeMutableBufferPointer { target in
      compression_decode_buffer(
        target.baseAddress!, target.count, source.baseAddress! + 2, source.count - 6, nil,
        COMPRESSION_ZLIB)
    }
  }
  guard produced == inflated.count else { throw ScriptError("a PNG with damaged data") }
  var raster = Raster(width: width, height: height)
  var previous = [UInt8](repeating: 0, count: rowBytes)
  for row in 0..<height {
    let start = row * (rowBytes + 1)
    let filter = inflated[start]
    var line = Array(inflated[(start + 1)..<(start + 1 + rowBytes)])
    for i in 0..<rowBytes {
      let left = i >= channels ? Int(line[i - channels]) : 0
      let up = Int(previous[i])
      let upLeft = i >= channels ? Int(previous[i - channels]) : 0
      let predictor: Int
      switch filter {
      case 0: predictor = 0
      case 1: predictor = left
      case 2: predictor = up
      case 3: predictor = (left + up) / 2
      case 4:
        let estimate = left + up - upLeft
        let toLeft = abs(estimate - left)
        let toUp = abs(estimate - up)
        let toUpLeft = abs(estimate - upLeft)
        predictor = toLeft <= toUp && toLeft <= toUpLeft ? left : (toUp <= toUpLeft ? up : upLeft)
      default: throw ScriptError("a PNG with an unknown filter")
      }
      line[i] = UInt8((Int(line[i]) + predictor) & 255)
    }
    for column in 0..<width {
      let at = (row * width + column) * 4
      raster.rgba[at] = line[column * channels]
      raster.rgba[at + 1] = line[column * channels + 1]
      raster.rgba[at + 2] = line[column * channels + 2]
      raster.rgba[at + 3] = channels == 4 ? line[column * channels + 3] : 255
    }
    previous = line
  }
  // A pixel that is not painted has no color: the same form as the pixels of an SVG path.
  for at in stride(from: 0, to: raster.rgba.count, by: 4) where raster.rgba[at + 3] == 0 {
    raster.rgba[at] = 0
    raster.rgba[at + 1] = 0
    raster.rgba[at + 2] = 0
  }
  return (raster, channels)
}

/// Writes the raster as a PNG file in sRGB. With `opaque` the file has three channels and no alpha
/// channel, and every pixel of the raster must be painted.
func writePNG(_ raster: Raster, opaque: Bool, to url: URL) throws {
  if opaque, !raster.isFullyPainted {
    throw ScriptError("\(url.lastPathComponent): a pixel of an icon is not painted")
  }
  guard
    let space = CGColorSpace(name: CGColorSpace.sRGB),
    let provider = CGDataProvider(data: Data(raster.rgba) as CFData),
    let image = CGImage(
      width: raster.width, height: raster.height, bitsPerComponent: 8, bitsPerPixel: 32,
      bytesPerRow: raster.width * 4, space: space,
      bitmapInfo: CGBitmapInfo(
        rawValue: (opaque ? CGImageAlphaInfo.noneSkipLast : CGImageAlphaInfo.premultipliedLast)
          .rawValue),
      provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent),
    let destination = CGImageDestinationCreateWithURL(
      url as CFURL, UTType.png.identifier as CFString, 1, nil)
  else { throw ScriptError("cannot make the PNG file \(url.lastPathComponent)") }
  CGImageDestinationAddImage(destination, image, nil)
  guard CGImageDestinationFinalize(destination) else {
    throw ScriptError("cannot write the PNG file \(url.lastPathComponent)")
  }
}

// MARK: - skin.md

/// The cells after the name of each row of a table of a section of skin.md.
func rows(of section: String, in text: String) -> [(name: String, cells: [String])] {
  var inside = false
  var found: [(name: String, cells: [String])] = []
  for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
    if line.hasPrefix("## ") {
      inside = line == "## \(section)"
      continue
    }
    guard inside else { continue }
    let cells = line.split(separator: "|", omittingEmptySubsequences: false)
      .map { $0.trimmingCharacters(in: .whitespaces) }
    guard cells.count > 2, cells[1].hasPrefix("`"), cells[1].hasSuffix("`") else { continue }
    found.append((String(cells[1].dropFirst().dropLast()), Array(cells.dropFirst(2))))
  }
  return found
}

// MARK: - What the catalog holds

/// One PNG file: its name in its folder, the SVG file it comes from, the pixels for a point, and
/// whether it has no alpha channel.
struct Picture {
  let file: String
  let source: String
  let scale: Int
  let opaque: Bool
  let size: (width: Int, height: Int)
}

let iconPictures = [
  Picture(
    file: "AppIcon.png", source: "app-icon.svg", scale: 1, opaque: true, size: (1024, 1024)),
  Picture(
    file: "AppIcon-dark.png", source: "app-icon-dark.svg", scale: 1, opaque: true,
    size: (1024, 1024)),
  Picture(
    file: "AppIcon-tinted.png", source: "app-icon-tinted.svg", scale: 1, opaque: true,
    size: (1024, 1024)),
]

let launchPictures = [
  Picture(
    file: "launch-mark.png", source: "launch-mark.svg", scale: 1, opaque: false, size: (120, 100)),
  Picture(
    file: "launch-mark@2x.png", source: "launch-mark.svg", scale: 2, opaque: false,
    size: (240, 200)),
  Picture(
    file: "launch-mark@3x.png", source: "launch-mark.svg", scale: 3, opaque: false,
    size: (360, 300)),
]

let iconSet = "AppIcon.appiconset"
let launchImage = "launch-mark.imageset"
let launchColor = "launch-back.colorset"
let skinSection = "The icon, the first screen and the lock screen"

let iconContents = """
  {
    "images" : [
      {
        "filename" : "AppIcon.png",
        "idiom" : "universal",
        "platform" : "ios",
        "size" : "1024x1024"
      },
      {
        "appearances" : [
          {
            "appearance" : "luminosity",
            "value" : "dark"
          }
        ],
        "filename" : "AppIcon-dark.png",
        "idiom" : "universal",
        "platform" : "ios",
        "size" : "1024x1024"
      },
      {
        "appearances" : [
          {
            "appearance" : "luminosity",
            "value" : "tinted"
          }
        ],
        "filename" : "AppIcon-tinted.png",
        "idiom" : "universal",
        "platform" : "ios",
        "size" : "1024x1024"
      }
    ],
    "info" : {
      "author" : "xcode",
      "version" : 1
    }
  }

  """

let launchImageContents = """
  {
    "images" : [
      {
        "filename" : "launch-mark.png",
        "idiom" : "universal",
        "scale" : "1x"
      },
      {
        "filename" : "launch-mark@2x.png",
        "idiom" : "universal",
        "scale" : "2x"
      },
      {
        "filename" : "launch-mark@3x.png",
        "idiom" : "universal",
        "scale" : "3x"
      }
    ],
    "info" : {
      "author" : "xcode",
      "version" : 1
    }
  }

  """

func colorContents(_ hex: String) throws -> String {
  let (red, green, blue) = try parseColor(hex)
  func part(_ value: UInt8) -> String { "0x" + String(format: "%02X", value) }
  return """
    {
      "colors" : [
        {
          "color" : {
            "color-space" : "srgb",
            "components" : {
              "alpha" : "1.000",
              "blue" : "\(part(blue))",
              "green" : "\(part(green))",
              "red" : "\(part(red))"
            }
          },
          "idiom" : "universal"
        }
      ],
      "info" : {
        "author" : "xcode",
        "version" : 1
      }
    }

    """
}

// MARK: - The run

struct Paths {
  let root: URL
  var graphics: URL { root.appending(path: "docs/design/graphics") }
  var catalog: URL { root.appending(path: "App/Assets.xcassets") }
  var infoPlist: URL { root.appending(path: "App/Info.plist") }
  var skin: URL { root.appending(path: "docs/design/skin.md") }
}

func launchBackHex(_ paths: Paths) throws -> String {
  let text = try String(contentsOf: paths.skin, encoding: .utf8)
  guard let row = rows(of: skinSection, in: text).first(where: { $0.name == "launch-back" }),
    let value = row.cells.first?.trimmingCharacters(in: CharacterSet(charactersIn: "`"))
  else { throw ScriptError("skin.md has no color launch-back in \"\(skinSection)\"") }
  return value
}

func write(_ text: String, to url: URL) throws {
  try text.write(to: url, atomically: true, encoding: .utf8)
}

func make(_ paths: Paths) throws {
  let manager = FileManager.default
  let hex = try launchBackHex(paths)
  let sets: [(folder: String, pictures: [Picture], contents: String)] = [
    (iconSet, iconPictures, iconContents),
    (launchImage, launchPictures, launchImageContents),
    (launchColor, [], try colorContents(hex)),
  ]
  for set in sets {
    let folder = paths.catalog.appending(path: set.folder)
    if manager.fileExists(atPath: folder.path) { try manager.removeItem(at: folder) }
    try manager.createDirectory(at: folder, withIntermediateDirectories: true)
    try write(set.contents, to: folder.appending(path: "Contents.json"))
    for picture in set.pictures {
      let raster = try render(
        paths.graphics.appending(path: picture.source), scale: picture.scale)
      guard raster.width == picture.size.width, raster.height == picture.size.height else {
        throw ScriptError(
          "\(picture.source): the picture is not \(picture.size.width) by \(picture.size.height)")
      }
      try writePNG(raster, opaque: picture.opaque, to: folder.appending(path: picture.file))
    }
  }
  print("Made \(iconPictures.count) icons and \(launchPictures.count) launch pictures.")
}

/// Every difference between the files and what `make` would write.
func check(_ paths: Paths) throws -> [String] {
  var problems: [String] = []
  let manager = FileManager.default
  let hex = try launchBackHex(paths)
  let sets: [(folder: String, pictures: [Picture], contents: String)] = [
    (iconSet, iconPictures, iconContents),
    (launchImage, launchPictures, launchImageContents),
    (launchColor, [], try colorContents(hex)),
  ]
  for set in sets {
    let folder = paths.catalog.appending(path: set.folder)
    let contents = try? String(contentsOf: folder.appending(path: "Contents.json"), encoding: .utf8)
    if contents != set.contents { problems.append("\(set.folder)/Contents.json is not as written") }
    let expected = Set(set.pictures.map(\.file) + ["Contents.json"])
    let found = Set((try? manager.contentsOfDirectory(atPath: folder.path)) ?? [])
    for name in found.subtracting(expected).sorted() {
      problems.append("\(set.folder)/\(name) is not a file of the set")
    }
    for picture in set.pictures {
      let name = "\(set.folder)/\(picture.file)"
      guard let data = try? Data(contentsOf: folder.appending(path: picture.file)) else {
        problems.append("\(name) is missing")
        continue
      }
      let decoded: (raster: Raster, channels: Int)
      do { decoded = try decodePNG(data) } catch {
        problems.append("\(name): \(error)")
        continue
      }
      if picture.opaque, decoded.channels != 3 { problems.append("\(name) has an alpha channel") }
      if !picture.opaque, decoded.channels != 4 { problems.append("\(name) has no alpha channel") }
      let wanted = try render(paths.graphics.appending(path: picture.source), scale: picture.scale)
      if decoded.raster.width != picture.size.width || decoded.raster.height != picture.size.height
      {
        problems.append(
          "\(name) is \(decoded.raster.width) by \(decoded.raster.height) pixels, not "
            + "\(picture.size.width) by \(picture.size.height)"
        )
      } else if decoded.raster != wanted {
        let differing = zip(decoded.raster.rgba, wanted.rgba).filter { $0 != $1 }.count
        problems.append("\(name) differs from \(picture.source) in \(differing) bytes")
      }
    }
  }
  // The key of the first screen names the two sets of the catalog and nothing else.
  let plist = try Data(contentsOf: paths.infoPlist)
  let info = try PropertyListSerialization.propertyList(from: plist, format: nil) as? [String: Any]
  let launch = info?["UILaunchScreen"] as? [String: String]
  let names = [
    "UIColorName": launchColor.replacingOccurrences(of: ".colorset", with: ""),
    "UIImageName": launchImage.replacingOccurrences(of: ".imageset", with: ""),
  ]
  if launch != names { problems.append("UILaunchScreen of Info.plist is not \(names)") }
  return problems
}

func run() throws {
  let root = URL(fileURLWithPath: #filePath).standardized.deletingLastPathComponent()
    .deletingLastPathComponent()
  let paths = Paths(root: root)
  switch CommandLine.arguments.dropFirst().first {
  case nil:
    try make(paths)
  case "--check":
    let problems = try check(paths)
    for problem in problems { print("make-icon: \(problem)") }
    if !problems.isEmpty { exit(1) }
    print("The icon, the launch picture, the color and Info.plist are as the SVG files say.")
  default:
    throw ScriptError("usage: swift scripts/make-icon.swift [--check]")
  }
}

do {
  try run()
} catch {
  FileHandle.standardError.write(Data("make-icon: \(error)\n".utf8))
  exit(1)
}
