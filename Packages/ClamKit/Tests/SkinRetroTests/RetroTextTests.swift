import SwiftUI
import Testing

@testable import DesignSystem
@testable import SkinRetro

/// A text is drawn letter by letter from the sheets of the retro skin: the lit pixels of a letter,
/// each 4 by 4 screen pixels on a phone of 3 screen pixels for a point, and nothing of the black
/// back of the sheet (spec E-05, C5 and C6).
@MainActor
@Suite struct RetroTextTests {
  private let skin = RetroSkin()
  private let green: UInt32 = 0x00e200

  private func render(_ view: some View) throws -> Pixels {
    let renderer = ImageRenderer(
      content: view.environment(\.skin, skin).environment(\.displayScale, 3))
    renderer.scale = 3
    return try Pixels.fromImage(try #require(renderer.cgImage))
  }

  private func sheetCell(_ alphabet: AlphabetName, _ letter: Unicode.Scalar) throws -> (
    sheet: Pixels, left: Int, top: Int, width: Int
  ) {
    let layout = RetroAlphabets.layout(of: alphabet)
    let letters = RetroAlphabets.letters(of: alphabet)
    let index = try #require(letters.firstIndex(of: letter))
    let sheet = try Pixels.fromSVG(named: RetroAssets.sheetName(of: alphabet))
    return (
      sheet, index % layout.lettersPerLine * layout.cellWidth,
      index / layout.lettersPerLine * layout.lineHeight,
      RetroAlphabets.cellWidths(of: alphabet)[index]
    )
  }

  @Test func aLetterIsTheLitPixelsOfItsCellOnATransparentBack() throws {
    let letters: [(AlphabetName, Unicode.Scalar)] = [
      (.fontDisplay, "A"), (.fontDisplay, "g"), (.fontDisplay, "5"), (.fontList, "W"),
      (.fontList, "y"), (.fontTitle, "R"), (.fontButton, "S"),
    ]
    for (alphabet, letter) in letters {
      let cell = try sheetCell(alphabet, letter)
      let rows = alphabet.letterRows
      let screen = try render(
        PixelText(String(letter), font: alphabet, color: .displayText))
      #expect(screen.width == cell.width * 4, "\(alphabet.skinName) \(letter)")
      #expect(screen.height == rows * 4, "\(alphabet.skinName) \(letter)")
      var lit = 0
      for y in 0..<rows {
        for x in 0..<cell.width {
          let isLit = cell.sheet.color(x: cell.left + x, y: cell.top + y) == green
          if isLit { lit += 1 }
          let expected: UInt32? = isLit ? green : nil
          for (dx, dy) in [(0, 0), (3, 0), (0, 3), (3, 3), (2, 1)] {
            #expect(
              screen.color(x: x * 4 + dx, y: y * 4 + dy) == expected,
              "\(alphabet.skinName) \(letter) at \(x), \(y)")
          }
        }
      }
      #expect(lit > 0, "\(alphabet.skinName) \(letter) has no lit pixel")
    }
  }

  @Test func theLineHeightOfEachSheetIsTheOneTheSkinLaysItOutWith() throws {
    for name in AlphabetName.allCases {
      guard case .bitmap(let font) = skin.alphabet(name) else {
        Issue.record("\(name.skinName) is not a bitmap alphabet")
        continue
      }
      #expect(
        font.atlas.sheetLineHeight == RetroAlphabets.layout(of: name).lineHeight,
        "\(name.skinName)")
    }
  }

  @Test func aLetterThatTheAlphabetLacksIsDrawnFromTheSystemFont() throws {
    // `font-button` has 21 letters and no 'Z'.
    let laid = try #require(TextLayout("AZ", font: .fontButton, in: skin))
    guard case .bitmap = laid.items[0].kind, case .system(let letter, _) = laid.items[1].kind
    else {
      Issue.record("the letters are not a bitmap letter and a letter of the system font")
      return
    }
    #expect(letter == "Z")
  }
}
