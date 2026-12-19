import SwiftUI
import UIKit

/// A text set letter by letter from a bitmap alphabet of a skin: where each letter starts, in
/// pixels of the look, from the start of the text.
///
/// The step from a letter to the next one is the width of the letter and 1 pixel. In `font-list`
/// the space and a letter of one column have a step of 3 pixels (`docs/design/skin.md`,
/// "Alphabets"). A letter that the alphabet lacks comes from the system font, at the height of the
/// letters of the alphabet, and its width is the width of that letter in the system font, up to the
/// next whole pixel. A text with a `minimumStep` has that step for each letter, or the width of the
/// letter and 1 pixel when that is more: a scrolling title has the step `line-step`.
///
/// `touching` is for a text with the step `line-step` (a scrolling title, a number, the text of a
/// text field): its letters `T`, `*` and `/` of `font-display` are 5 pixels wide and have the step 5,
/// so each touches the letter after it (`docs/design/skin.md`, `line-step`). A button keeps the
/// width and 1 pixel for each letter.
struct TextLayout: Equatable, Sendable {
  enum Kind: Equatable, Sendable {
    case bitmap(LetterShape)
    case system(String, rows: Int)
  }

  struct Item: Equatable, Sendable {
    let x: Int
    let width: Int
    let kind: Kind
  }

  let items: [Item]
  /// The width of the text in pixels: from the start of the first letter to the end of the last.
  let width: Int
  /// Where a letter after the text would start: the step after the last letter included.
  let advance: Int
  /// The height of a letter of the alphabet in pixels, with the rows under the line.
  let rows: Int

  /// Nil when the alphabet of the skin for `font` is not a bitmap alphabet.
  @MainActor
  init?(
    _ text: String, font: AlphabetName, minimumStep: Int? = nil, touching: Bool = false,
    in skin: any Skin
  ) {
    guard case .bitmap(let alphabet) = skin.alphabet(font) else { return nil }
    let systemRows = font.letterRows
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
        width = Self.systemWidth(of: letter, rows: systemRows)
        kind = .system(letter, rows: systemRows)
      }
      items.append(Item(x: x, width: width, kind: kind))
      end = x + width
      x += Self.step(
        of: scalar, width: width, in: font, minimum: minimumStep, touching: touching)
    }
    self.items = items
    self.width = end
    self.advance = x
    self.rows = font.letterRows
  }

  /// The letters of `font-display` that fill their cell and touch the next letter.
  static let touchingLetters: Set<Unicode.Scalar> = ["T", "*", "/"]

  private static func step(
    of scalar: Unicode.Scalar, width: Int, in font: AlphabetName, minimum: Int?, touching: Bool
  ) -> Int {
    if touching, font == .fontDisplay, Self.touchingLetters.contains(scalar) { return width }
    if let minimum { return max(minimum, width + 1) }
    if font == .fontList && (scalar == " " || width == 1) { return 3 }
    return width + 1
  }

  /// The width of a letter of the system font in pixels of the look, up to the next whole pixel. It
  /// is measured at the pixel of the reference phone: a font is as wide as it is high, so the width
  /// in pixels hardly changes with `pixel`, and a text breaks into lines in the same place on each
  /// phone.
  private static func systemWidth(of letter: String, rows: Int) -> Int {
    let pixel = PixelRule.referencePixel
    let measured = (letter as NSString).size(
      withAttributes: [.font: UIFont.systemFont(ofSize: Double(rows) * pixel)]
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
      case .system(let letter, let rows):
        return .system(letter, rows: rows, at: at, color)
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
