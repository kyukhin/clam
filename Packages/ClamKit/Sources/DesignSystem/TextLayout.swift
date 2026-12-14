import SwiftUI
import UIKit

/// A text set letter by letter from a bitmap alphabet of a skin: where each letter starts, in
/// pixels of the look, from the start of the text.
///
/// The step from a letter to the next one is the width of the letter and 1 pixel. In `font-list`
/// the space and a letter of one column have a step of 3 pixels (`docs/design/skin.md`,
/// "Alphabets"). A letter that the alphabet lacks comes from the system font, at the height of the
/// letters of the alphabet, and its width is the width of that letter in the system font, up to the
/// next whole pixel.
struct TextLayout: Equatable, Sendable {
  enum Kind: Equatable, Sendable {
    case bitmap(LetterShape)
    case system(String, points: Double)
  }

  struct Item: Equatable, Sendable {
    let x: Int
    let width: Int
    let kind: Kind
  }

  let items: [Item]
  /// The width of the text in pixels: from the start of the first letter to the end of the last.
  let width: Int
  /// The height of a letter of the alphabet in pixels, with the rows under the line.
  let rows: Int

  /// Nil when the alphabet of the skin for `font` is not a bitmap alphabet.
  @MainActor
  init?(_ text: String, font: AlphabetName, in skin: any Skin) {
    guard case .bitmap(let alphabet) = skin.alphabet(font) else { return nil }
    let pixel = skin.points(.pixel)
    let systemPoints = Double(font.letterRows) * pixel
    var items: [Item] = []
    var x = 0
    var end = 0
    for scalar in text.unicodeScalars {
      let width: Int
      let kind: Kind
      if let shape = alphabet.atlas.shape(of: scalar) {
        width = shape.width
        kind = .bitmap(shape)
      } else {
        let letter = String(scalar)
        width = Self.systemWidth(of: letter, points: systemPoints, pixel: pixel)
        kind = .system(letter, points: systemPoints)
      }
      items.append(Item(x: x, width: width, kind: kind))
      end = x + width
      x += Self.step(of: scalar, width: width, in: font)
    }
    self.items = items
    self.width = end
    self.rows = font.letterRows
  }

  private static func step(of scalar: Unicode.Scalar, width: Int, in font: AlphabetName) -> Int {
    if font == .fontList && (scalar == " " || width == 1) { return 3 }
    return width + 1
  }

  private static func systemWidth(of letter: String, points: Double, pixel: Double) -> Int {
    let measured = (letter as NSString).size(
      withAttributes: [.font: UIFont.systemFont(ofSize: points)]
    ).width
    return max(1, Int((Double(measured) / pixel).rounded(.up)))
  }

  /// What to draw for the text with its first letter at `at`, in `color`.
  func ops(at origin: PixelPoint, color: ColorName) -> [PixelOp] {
    items.compactMap { item in
      let at = PixelPoint(origin.x + item.x, origin.y)
      switch item.kind {
      case .bitmap(let shape):
        return shape.runs.isEmpty ? nil : .shape(shape, at: at, color)
      case .system(let letter, let points):
        return .system(letter, points: points, at: at, color)
      }
    }
  }
}

extension Skin {
  /// The width in pixels of `text` set in `font`, or nil when the skin gives the alphabet as a font
  /// of the system and not as bitmap letters.
  @MainActor
  func textWidth(_ text: String, font: AlphabetName) -> Int? {
    TextLayout(text, font: font, in: self)?.width
  }
}
