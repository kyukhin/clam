import SwiftUI

/// The painted pixels of one letter of a bitmap alphabet, as runs: `width` columns and `rows` rows,
/// with the painted pixels in `runs`.
struct LetterShape: Equatable, Sendable {
  let width: Int
  let rows: Int
  let runs: [PixelRun]
}

/// The letters of one bitmap alphabet, cut out of its sheet. A sheet has an opaque black back and
/// the gray lines that give the widths, so a letter is the lit pixels inside its own cell: as wide
/// as its width and `letterRows` high, which leaves out the gray line. The sheet is read when the
/// first letter is asked for, and each letter is cut once.
///
/// The work needs a render of an image, which runs on the main actor. The type holds no state that
/// another thread reads, so it is `Sendable` as a part of `BitmapAlphabet`.
final class LetterAtlas: @unchecked Sendable {
  private let sheet: Image
  private let cellWidth: Int
  private let letterRows: Int
  private let lettersPerLine: Int
  private let indexOfLetter: [Unicode.Scalar: Int]
  private let widths: [Int]

  private var map: PixelMap?
  private var lineHeight: Int?
  private var shapes: [Unicode.Scalar: LetterShape] = [:]
  private var failed = false

  init(
    sheet: Image, cellWidth: Int, letterRows: Int, lettersPerLine: Int, letters: [Unicode.Scalar],
    widths: [Int]
  ) {
    self.sheet = sheet
    self.cellWidth = cellWidth
    self.letterRows = letterRows
    self.lettersPerLine = lettersPerLine
    self.widths = widths
    var index: [Unicode.Scalar: Int] = [:]
    for (position, letter) in letters.enumerated() { index[letter] = position }
    self.indexOfLetter = index
  }

  /// The letter, or nil when the alphabet has no such letter or its sheet cannot be read.
  @MainActor
  func shape(of letter: Unicode.Scalar) -> LetterShape? {
    if let known = shapes[letter] { return known }
    guard let index = indexOfLetter[letter], let map = readSheet(), let lineHeight else {
      return nil
    }
    let width = widths[index]
    let left = index % lettersPerLine * cellWidth
    let top = index / lettersPerLine * lineHeight
    guard left + width <= map.width, top + letterRows <= map.height else { return nil }
    var runs: [PixelRun] = []
    for row in 0..<letterRows {
      var column = 0
      while column < width {
        guard map.isLit(x: left + column, y: top + row) else {
          column += 1
          continue
        }
        let start = column
        while column < width, map.isLit(x: left + column, y: top + row) { column += 1 }
        runs.append(PixelRun(row: row, column: start, length: column - start))
      }
    }
    let shape = LetterShape(width: width, rows: letterRows, runs: runs)
    shapes[letter] = shape
    return shape
  }

  /// The height of a line of cells of the sheet, in pixels, once the sheet is read.
  @MainActor
  var sheetLineHeight: Int? {
    _ = readSheet()
    return lineHeight
  }

  @MainActor
  private func readSheet() -> PixelMap? {
    if let map { return map }
    guard !failed else { return nil }
    let lines = (indexOfLetter.count + lettersPerLine - 1) / lettersPerLine
    guard lines > 0, let read = PixelMap(sheet), read.height % lines == 0 else {
      failed = true
      return nil
    }
    map = read
    lineHeight = read.height / lines
    return read
  }
}
