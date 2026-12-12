// Makes the files of the retro skin from the SVG files of docs/design/graphics. Run it from the
// root of the repository with the Swift of the selected Xcode:
//
//   swift scripts/make-skin-retro.swift
//
// It needs nothing outside macOS and Xcode, and no `make` target runs it. It reads the names of
// the pictures and the sources of the alphabets from docs/design/skin.md, and writes under
// Packages/ClamKit/Sources/SkinRetro/:
//
//   Resources/Assets.xcassets   one data set for each picture and each sheet of letters: a PNG
//                               file with one pixel of the SVG file for one pixel of the PNG
//                               file. A data set is kept as it is. An image set is not: the
//                               compiler of the catalog changes the color of a pixel by one or
//                               two steps, whatever its compression type
//   RetroLetterWidths.swift     the width of each letter, from the gray line under the letter
//
// A file of the pictures is flat pixels: a path of `M h v h z` rectangles with a fill, one `rect`,
// or one embedded PNG. The script stops at anything else. The picture `window-equalizer` is a
// later release and gets no data set (spec E-05, "The retro skin").
//
// Spec: docs/specs/E-05-retro-design-and-ui-kit.md, "The retro skin" and "The letters".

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
struct Raster {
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

  func color(x: Int, y: Int) -> UInt32? {
    let at = (y * width + x) * 4
    guard rgba[at + 3] == 255 else { return nil }
    return UInt32(rgba[at]) << 16 | UInt32(rgba[at + 1]) << 8 | UInt32(rgba[at + 2])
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

func tags(named name: String, in text: String) -> [String] {
  var result: [String] = []
  var rest = Substring(text)
  while let start = rest.range(of: "<\(name) ") {
    let tail = rest[start.lowerBound...]
    guard let end = tail.firstIndex(of: ">") else { break }
    result.append(String(tail[...end]))
    rest = tail[tail.index(after: end)...]
  }
  return result
}

func readSVG(at url: URL) throws -> Raster {
  let text = try String(contentsOf: url, encoding: .utf8)
  guard let svg = tags(named: "svg", in: text).first,
    let width = attribute("width", in: svg).flatMap({ Int($0) }),
    let height = attribute("height", in: svg).flatMap({ Int($0) }),
    attribute("viewBox", in: svg) == "0 0 \(width) \(height)"
  else { throw ScriptError("\(url.lastPathComponent): no size, or a viewBox that is not the size") }
  var raster = Raster(width: width, height: height)
  // The drawing order of the file: each element is read in the order it stands.
  var elements: [(position: String.Index, tag: String)] = []
  for name in ["rect", "path", "image"] {
    var search = text.startIndex
    for tag in tags(named: name, in: text) {
      let range = text.range(of: tag, range: search..<text.endIndex)!
      elements.append((range.lowerBound, tag))
      search = range.upperBound
    }
  }
  elements.sort { $0.position < $1.position }
  for (_, tag) in elements {
    if tag.hasPrefix("<rect ") {
      guard let fill = attribute("fill", in: tag),
        let w = attribute("width", in: tag).flatMap({ Int($0) }),
        let h = attribute("height", in: tag).flatMap({ Int($0) })
      else { throw ScriptError("\(url.lastPathComponent): a rect that this script cannot read") }
      let x = attribute("x", in: tag).flatMap { Int($0) } ?? 0
      let y = attribute("y", in: tag).flatMap { Int($0) } ?? 0
      try raster.fill(x: x, y: y, width: w, height: h, color: try parseColor(fill))
    } else if tag.hasPrefix("<path ") {
      guard let fill = attribute("fill", in: tag), let d = attribute("d", in: tag) else {
        throw ScriptError("\(url.lastPathComponent): a path with no fill or no data")
      }
      let color = try parseColor(fill)
      for rectangle in try rectangles(of: d) {
        try raster.fill(
          x: rectangle.x, y: rectangle.y, width: rectangle.width, height: rectangle.height,
          color: color)
      }
    } else {
      guard let href = attribute("href", in: tag),
        let marker = href.range(of: "data:image/png;base64,"),
        let data = Data(base64Encoded: String(href[marker.upperBound...]))
      else { throw ScriptError("\(url.lastPathComponent): an image that is not an embedded PNG") }
      let image = try decodePNG(data)
      guard image.width == width, image.height == height else {
        throw ScriptError("\(url.lastPathComponent): the embedded PNG has another size")
      }
      raster = image
    }
  }
  return raster
}

// MARK: - The PNG files

/// Decodes a PNG of 8 bits, without interlacing, as RGB or RGBA, to the exact bytes of the file.
/// No color management touches them.
func decodePNG(_ data: Data) throws -> Raster {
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
  return raster
}

func writePNG(_ raster: Raster, to url: URL) throws {
  guard
    let space = CGColorSpace(name: CGColorSpace.sRGB),
    let provider = CGDataProvider(data: Data(raster.rgba) as CFData),
    let image = CGImage(
      width: raster.width, height: raster.height, bitsPerComponent: 8, bitsPerPixel: 32,
      bytesPerRow: raster.width * 4, space: space,
      bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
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

/// The first cell of each row of a table of a section of skin.md, and the cell after the value.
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

// MARK: - The sheets of letters

/// The layout of a sheet: the letters stand in lines of `perLine` cells, each cell `cell` pixels
/// wide, each line `line` pixels high. The gray line under a letter is on the row `gray` of its
/// line and gives the width of the letter (spec E-05, "The retro skin").
struct Sheet {
  let name: String
  let cell: Int
  let perLine: Int
  let line: Int
  let gray: Int
  let count: Int
}

let sheets = [
  Sheet(name: "letters-display", cell: 8, perLine: 23, line: 10, gray: 8, count: 230),
  Sheet(name: "letters-list", cell: 8, perLine: 23, line: 12, gray: 10, count: 230),
  Sheet(name: "letters-title", cell: 10, perLine: 23, line: 10, gray: 8, count: 230),
  Sheet(name: "letters-button", cell: 6, perLine: 21, line: 7, gray: 6, count: 21),
]

let grayLine: UInt32 = 0x6a6a7a

func widths(of sheet: Sheet, in raster: Raster) throws -> [Int] {
  let lines = (sheet.count + sheet.perLine - 1) / sheet.perLine
  guard raster.width == sheet.cell * sheet.perLine, raster.height == sheet.line * lines else {
    throw ScriptError("\(sheet.name): the size of the sheet does not fit its cells")
  }
  var result: [Int] = []
  for index in 0..<sheet.count {
    let x = index % sheet.perLine * sheet.cell
    let y = index / sheet.perLine * sheet.line + sheet.gray
    var width = 0
    while width < sheet.cell, raster.color(x: x + width, y: y) == grayLine { width += 1 }
    for column in width..<sheet.cell where raster.color(x: x + column, y: y) == grayLine {
      throw ScriptError("\(sheet.name): the gray line of letter \(index) has a gap")
    }
    guard width > 0 else { throw ScriptError("\(sheet.name): letter \(index) has no gray line") }
    result.append(width)
  }
  return result
}

// MARK: - The run

func run() throws {
  let root = URL(fileURLWithPath: #filePath).standardized.deletingLastPathComponent()
    .deletingLastPathComponent()
  let graphics = root.appending(path: "docs/design/graphics")
  let module = root.appending(path: "Packages/ClamKit/Sources/SkinRetro")
  let catalog = module.appending(path: "Resources/Assets.xcassets")
  let skin = try String(
    contentsOf: root.appending(path: "docs/design/skin.md"), encoding: .utf8)

  var names = rows(of: "Pictures", in: skin).map(\.name).filter { $0 != "window-equalizer" }
  let alphabetSources = rows(of: "Alphabets", in: skin).map { row in
    row.cells[0].trimmingCharacters(in: CharacterSet(charactersIn: "`"))
  }
  for sheet in sheets {
    guard alphabetSources.contains("graphics/\(sheet.name).svg") else {
      throw ScriptError("skin.md names no source graphics/\(sheet.name).svg")
    }
  }
  guard names.count == 51 else { throw ScriptError("skin.md has \(names.count) pictures, not 51") }
  names += sheets.map(\.name)

  let manager = FileManager.default
  if manager.fileExists(atPath: catalog.path) { try manager.removeItem(at: catalog) }
  try manager.createDirectory(at: catalog, withIntermediateDirectories: true)
  try write(
    #"{"info":{"author":"xcode","version":1}}"# + "\n", to: catalog.appending(path: "Contents.json")
  )

  var sheetWidths: [String: [Int]] = [:]
  for name in names {
    let raster = try readSVG(at: graphics.appending(path: "\(name).svg"))
    let folder = catalog.appending(path: "\(name).dataset")
    try manager.createDirectory(at: folder, withIntermediateDirectories: true)
    try writePNG(raster, to: folder.appending(path: "\(name).png"))
    let contents = """
      {
        "data" : [
          {
            "filename" : "\(name).png",
            "idiom" : "universal",
            "universal-type-identifier" : "public.png"
          }
        ],
        "info" : {
          "author" : "xcode",
          "version" : 1
        }
      }

      """
    try write(contents, to: folder.appending(path: "Contents.json"))
    if let sheet = sheets.first(where: { $0.name == name }) {
      sheetWidths[name] = try widths(of: sheet, in: raster)
    }
  }

  var source = """
    // swift-format-ignore-file
    // Made by scripts/make-skin-retro.swift from docs/design/graphics/letters-*.svg. Do not edit.
    // The width of each letter in pixels, in the order of its alphabet: the gray line under it.

    enum RetroLetterWidths {

    """
  for (key, name) in [
    ("display", "letters-display"), ("list", "letters-list"), ("title", "letters-title"),
    ("button", "letters-button"),
  ] {
    let values = sheetWidths[name] ?? []
    source += "  static let \(key): [Int] = [\n"
    for start in stride(from: 0, to: values.count, by: 23) {
      let line = values[start..<min(start + 23, values.count)].map(String.init)
      source += "    " + line.joined(separator: ", ") + ",\n"
    }
    source += "  ]\n"
    if key != "button" { source += "\n" }
  }
  source += "}\n"
  try write(source, to: module.appending(path: "RetroLetterWidths.swift"))
  print("Made \(names.count) data sets and the table of widths.")
}

func write(_ text: String, to url: URL) throws {
  try text.write(to: url, atomically: true, encoding: .utf8)
}

do {
  try run()
} catch {
  FileHandle.standardError.write(Data("make-skin-retro: \(error)\n".utf8))
  exit(1)
}
