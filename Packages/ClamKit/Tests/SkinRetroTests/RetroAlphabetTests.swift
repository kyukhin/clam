import DesignSystem
import SwiftUI
import Testing

@testable import SkinRetro

/// The alphabets: a sheet of letters and the width of each letter, which is the gray line under it
/// (spec E-05, "The letters", C5).
@Suite struct RetroAlphabetTests {
  private let skin = RetroSkin()
  private let grayLine: UInt32 = 0x6a6a7a

  private func bitmap(_ name: AlphabetName) throws -> BitmapAlphabet {
    guard case .bitmap(let font) = skin.alphabet(name) else {
      throw Pixels.ReadError(description: "\(name.skinName) is not a bitmap alphabet")
    }
    return font
  }

  /// The width of each cell of a sheet of the SVG file: the gray pixels from the left of the cell on
  /// the gray row of its line, which must be one run that starts at the cell.
  private func grayWidths(of name: AlphabetName, count: Int) throws -> [Int] {
    let layout = RetroAlphabets.layout(of: name)
    let sheet = try Pixels.fromSVG(named: RetroAssets.sheetName(of: name))
    var widths: [Int] = []
    for index in 0..<count {
      let x = index % layout.lettersPerLine * layout.cellWidth
      let y = index / layout.lettersPerLine * layout.lineHeight + layout.grayRow
      let gray = (0..<layout.cellWidth).map { sheet.color(x: x + $0, y: y) == grayLine }
      let width = gray.prefix { $0 }.count
      #expect(!gray.dropFirst(width).contains(true), "\(name.skinName) \(index): a gap")
      widths.append(width)
    }
    return widths
  }

  @Test func theThreeBigAlphabetsHaveAPictureAndAWidthForEachOfThe230Letters() throws {
    for name in [AlphabetName.fontDisplay, .fontList, .fontTitle] {
      let font = try bitmap(name)
      #expect(font.letters.count == 230, "\(name.skinName)")
      #expect(font.letters == SkinLetters.all, "\(name.skinName)")
      #expect(font.widths.count == 230, "\(name.skinName)")
      for letter in SkinLetters.all {
        let width = font.width(of: letter)
        #expect(width != nil && width! >= 1, "\(name.skinName) \(letter.value)")
      }
    }
  }

  @Test func theWidthsAreTheGrayLinesOfTheSheets() throws {
    for name in AlphabetName.allCases {
      let font = try bitmap(name)
      #expect(
        font.widths == (try grayWidths(of: name, count: font.letters.count)), "\(name.skinName)")
    }
  }

  @Test func everyCellOfASheetHasItsGrayLine() throws {
    for name in AlphabetName.allCases {
      let cells = RetroAlphabets.cellWidths(of: name)
      #expect(try grayWidths(of: name, count: cells.count) == cells, "\(name.skinName)")
      #expect(!cells.contains(0), "\(name.skinName)")
    }
  }

  @Test func eachSheetHasThePixelsOfItsSVGFile() throws {
    for name in AlphabetName.allCases {
      let sheet = RetroAssets.sheetName(of: name)
      let drawn = try Pixels.fromSVG(named: sheet)
      let loaded = try AssetPixels.load(sheet)
      #expect(drawn.firstDifference(from: loaded) == nil, "\(sheet)")
    }
  }

  @Test func theSheetsFitTheirCells() throws {
    for name in AlphabetName.allCases {
      let layout = RetroAlphabets.layout(of: name)
      let sheet = try AssetPixels.load(RetroAssets.sheetName(of: name))
      let cells = RetroAlphabets.cellWidths(of: name).count
      let lines = (cells + layout.lettersPerLine - 1) / layout.lettersPerLine
      #expect(sheet.width == layout.cellWidth * layout.lettersPerLine, "\(name.skinName)")
      #expect(sheet.height == layout.lineHeight * lines, "\(name.skinName)")
      let font = try bitmap(name)
      #expect(font.cellWidth == layout.cellWidth)
      #expect(font.lettersPerLine == layout.lettersPerLine)
      #expect(font.letterRows == name.letterRows)
    }
  }

  @Test func theCellsAreAsWideAsTheDocumentSaysAndTheRowsAreTheRowsOfTheLetters() throws {
    #expect(RetroAlphabets.layout(of: .fontDisplay).cellWidth == 8)
    #expect(RetroAlphabets.layout(of: .fontList).cellWidth == 8)
    #expect(RetroAlphabets.layout(of: .fontTitle).cellWidth == 10)
    for name in AlphabetName.allCases {
      let layout = RetroAlphabets.layout(of: name)
      let sheet = try AssetPixels.load(RetroAssets.sheetName(of: name))
      for y in 0..<sheet.height {
        for x in 0..<sheet.width {
          guard let color = sheet.color(x: x, y: y), color != grayLine, color != 0 else { continue }
          // A lit pixel stands in one of the rows of a letter, never under them, and inside the
          // width that the gray line of its letter gives.
          let row = y % layout.lineHeight
          #expect(row < name.letterRows, "\(name.skinName) \(x), \(y)")
          let index = y / layout.lineHeight * layout.lettersPerLine + x / layout.cellWidth
          let width = RetroAlphabets.cellWidths(of: name)[index]
          #expect(x % layout.cellWidth < width, "\(name.skinName) \(x), \(y)")
        }
      }
    }
  }

  @Test func theDocumentNamesTheSourceOfEachSheet() throws {
    let document = try SkinDocument.load()
    for row in document.alphabets {
      let name = try #require(AlphabetName.allCases.first { $0.skinName == row.name })
      #expect(row.value == "graphics/\(RetroAssets.sheetName(of: name)).svg", "\(row.name)")
      let rows = try #require(Int(row.cells[1].prefix { $0.isNumber }))
      #expect(rows == name.letterRows, "\(row.name)")
    }
  }

  @Test func theButtonAlphabetHasItsTwentyOneLettersInTheOrderOfTheDocument() throws {
    let document = try SkinDocument.load()
    let row = try #require(document.alphabets.first { $0.name == "font-button" })
    // The note of the row lists the letters in backticks: "`A B C … m`".
    let note = row.cells[2]
    let listed = try #require(
      note.split(separator: "`").first { $0.split(separator: " ").count == 21 })
    let expected = listed.split(separator: " ").compactMap { $0.unicodeScalars.first }
    #expect(expected.count == 21)
    let font = try bitmap(.fontButton)
    #expect(font.letters == expected)
    #expect(font.widths.count == 21)
    #expect(font.widths == [3, 3, 3, 3, 3, 4, 3, 3, 3, 3, 3, 3, 4, 3, 3, 3, 4, 1, 4, 4, 5])
    for letter in expected { #expect(font.width(of: letter) != nil, "\(letter)") }
    #expect(RetroAlphabets.cellWidths(of: .fontButton).count == 21)
  }
}
