import DesignSystem
import SwiftUI

/// The four alphabets of `docs/design/skin.md`: for each, its sheet of letters and a table of
/// widths. A letter stands in the cell of its place in `letters`, in lines of `lettersPerLine`
/// cells; the width of a letter is the gray line under it (`RetroLetterWidths`).
enum RetroAlphabets {
  /// How a sheet is laid out, in pixels: a cell is `cellWidth` wide, a line of cells is `lineHeight`
  /// high, and the gray line that gives a width is on the row `grayRow` of its line.
  struct Layout: Equatable {
    let cellWidth: Int
    let lettersPerLine: Int
    let lineHeight: Int
    let grayRow: Int
  }

  /// The 21 letters of `font-button`, in the order of its sheet (`skin.md`, "Alphabets"). The
  /// small `a`, `d` and `m` are the wide A, D and M of the study.
  static let buttonLetters: [Unicode.Scalar] = [
    "A", "B", "C", "E", "F", "H", "I", "K", "L", "M", "O", "P", "Q", "R", "S", "T", "U", "i",
    "a", "d", "m",
  ]

  static func layout(of name: AlphabetName) -> Layout {
    switch name {
    case .fontDisplay: Layout(cellWidth: 8, lettersPerLine: 23, lineHeight: 10, grayRow: 8)
    case .fontList: Layout(cellWidth: 8, lettersPerLine: 23, lineHeight: 12, grayRow: 10)
    case .fontTitle: Layout(cellWidth: 10, lettersPerLine: 23, lineHeight: 10, grayRow: 8)
    case .fontButton: Layout(cellWidth: 6, lettersPerLine: 21, lineHeight: 7, grayRow: 6)
    }
  }

  static func letters(of name: AlphabetName) -> [Unicode.Scalar] {
    switch name {
    case .fontDisplay, .fontList, .fontTitle: SkinLetters.all
    case .fontButton: buttonLetters
    }
  }

  /// The width of each letter of the sheet, in the order of the sheet: one for each cell.
  static func cellWidths(of name: AlphabetName) -> [Int] {
    switch name {
    case .fontDisplay: RetroLetterWidths.display
    case .fontList: RetroLetterWidths.list
    case .fontTitle: RetroLetterWidths.title
    case .fontButton: RetroLetterWidths.button
    }
  }

  static func alphabet(_ name: AlphabetName) -> Alphabet {
    all[name] ?? .system(.body)
  }

  private static let all: [AlphabetName: Alphabet] = {
    var made: [AlphabetName: Alphabet] = [:]
    for name in AlphabetName.allCases {
      let layout = layout(of: name)
      let letters = letters(of: name)
      guard let sheet = RetroAssets.sheet(of: name),
        let font = BitmapAlphabet(
          sheet: sheet, cellWidth: layout.cellWidth, letterRows: name.letterRows,
          lettersPerLine: layout.lettersPerLine, letters: letters,
          widths: Array(cellWidths(of: name).prefix(letters.count)))
      else { continue }
      made[name] = .bitmap(font)
    }
    return made
  }()
}
