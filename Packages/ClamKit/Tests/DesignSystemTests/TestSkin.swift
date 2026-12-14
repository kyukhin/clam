import SwiftUI
import UIKit

@testable import DesignSystem

/// A skin made for the tests: pictures of one color and a sheet of letters drawn in code, so a test
/// knows each pixel. Its alphabets have the letters of `letters`, each with the width in `widths`.
/// A letter is a column of lit pixels on each of its columns, `letterRows` high, over the black
/// back of the sheet, with a gray line under it, as a sheet of a skin is made.
struct TestSkin: Skin {
  static let lit = UIColor(red: 0, green: 0.8, blue: 0, alpha: 1)
  static let gray = UIColor(red: 0.4, green: 0.4, blue: 0.5, alpha: 1)

  var appearance: SkinAppearance { .dark }

  /// The letters of every alphabet of the skin and the width of each.
  let letters: [Unicode.Scalar: Int]

  init(letters: [Unicode.Scalar: Int] = [" ": 2, "A": 4, "B": 3, "i": 1, "R": 3, "E": 3, "m": 5]) {
    self.letters = letters
  }

  func color(_ name: ColorName) -> Color { Color(white: 0.5) }

  func picture(_ name: PictureName) -> Image? {
    let size = name.pixelSize
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    format.opaque = false
    let image = UIGraphicsImageRenderer(
      size: CGSize(width: size.width, height: size.height), format: format
    ).image { context in
      UIColor.systemBlue.setFill()
      context.fill(CGRect(x: 0, y: 0, width: size.width, height: size.height))
    }
    return Image(uiImage: image)
  }

  func alphabet(_ name: AlphabetName) -> Alphabet {
    let scalars = letters.keys.sorted { $0.value < $1.value }
    let cell = 8
    let lines = 1
    let lineHeight = name.letterRows + 3
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    let image = UIGraphicsImageRenderer(
      size: CGSize(width: cell * scalars.count, height: lineHeight * lines), format: format
    ).image { context in
      UIColor.black.setFill()
      context.fill(CGRect(x: 0, y: 0, width: cell * scalars.count, height: lineHeight))
      for (index, scalar) in scalars.enumerated() {
        let width = letters[scalar] ?? 0
        guard scalar != " " else { continue }
        Self.lit.setFill()
        // The top row is lit over the whole width; below it the first column only.
        context.fill(CGRect(x: index * cell, y: 0, width: width, height: 1))
        context.fill(CGRect(x: index * cell, y: 1, width: 1, height: name.letterRows - 1))
      }
      Self.gray.setFill()
      for (index, scalar) in scalars.enumerated() {
        context.fill(
          CGRect(x: index * cell, y: name.letterRows + 1, width: letters[scalar] ?? 0, height: 1))
      }
    }
    guard
      let font = BitmapAlphabet(
        sheet: Image(uiImage: image), cellWidth: cell, letterRows: name.letterRows,
        lettersPerLine: scalars.count, letters: scalars,
        widths: scalars.map { letters[$0] ?? 0 })
    else { return .system(.body) }
    return .bitmap(font)
  }
}
