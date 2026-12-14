import SwiftUI

/// A value of the kind "alphabet": a font of letters.
public enum Alphabet: Sendable {
  /// A font of iOS. The plain skin gives this in place of each bitmap alphabet.
  case system(Font)
  /// A font of bitmap letters, drawn by the skin.
  case bitmap(BitmapAlphabet)
}

/// A font of bitmap letters: one picture with the letters, and the width of each letter.
///
/// The sheet holds the letters in the order of `letters`, `lettersPerLine` to a line, each in a
/// cell of `cellWidth` pixels. A letter is `letterRows` pixels high. `widths` gives the width of
/// each letter in pixels, in the same order: the skin reads it from the gray line under the letter.
public struct BitmapAlphabet: Sendable {
  public let sheet: Image
  public let cellWidth: Int
  public let letterRows: Int
  public let lettersPerLine: Int
  public let letters: [Unicode.Scalar]
  public let widths: [Int]
  private let widthOfLetter: [Unicode.Scalar: Int]
  /// The letters cut out of the sheet, once each, for the pieces that draw a text.
  let atlas: LetterAtlas

  /// Nil when `letters` and `widths` differ in count, or when a letter stands twice.
  public init?(
    sheet: Image, cellWidth: Int, letterRows: Int, lettersPerLine: Int,
    letters: [Unicode.Scalar], widths: [Int]
  ) {
    guard letters.count == widths.count else { return nil }
    var table: [Unicode.Scalar: Int] = [:]
    for (letter, width) in zip(letters, widths) {
      guard table.updateValue(width, forKey: letter) == nil else { return nil }
    }
    self.sheet = sheet
    self.cellWidth = cellWidth
    self.letterRows = letterRows
    self.lettersPerLine = lettersPerLine
    self.letters = letters
    self.widths = widths
    self.widthOfLetter = table
    self.atlas = LetterAtlas(
      sheet: sheet, cellWidth: cellWidth, letterRows: letterRows, lettersPerLine: lettersPerLine,
      letters: letters, widths: widths)
  }

  /// The width of a letter in pixels, or nil when the alphabet has no such letter.
  public func width(of letter: Unicode.Scalar) -> Int? {
    widthOfLetter[letter]
  }
}
