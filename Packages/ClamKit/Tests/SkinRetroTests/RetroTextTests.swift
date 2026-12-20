import SwiftUI
import Testing

@testable import DesignSystem
@testable import SkinRetro

/// A text is drawn letter by letter from the sheets of the retro skin: the lit pixels of a letter,
/// each a block of screen pixels on the grid of the picture under it, and nothing of the black
/// back of the sheet (spec E-05, C5 and C6).
@MainActor
@Suite struct RetroTextTests {
  private let skin = RetroSkin()
  private let green: UInt32 = 0x00e200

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

  @Test(arguments: Phone.all)
  func aLetterIsTheLitPixelsOfItsCellOnATransparentBack(phone: Phone) throws {
    let letters: [(AlphabetName, Unicode.Scalar)] = [
      (.fontDisplay, "A"), (.fontDisplay, "g"), (.fontDisplay, "5"), (.fontList, "W"),
      (.fontList, "y"), (.fontTitle, "R"), (.fontButton, "S"),
    ]
    let window = try Pixels.fromSVG(named: "window-main")
    // The letter stands over the title bar of the main window at pixel 20 and 3, where the picture
    // is not black, so a letter that drew its black back would show.
    let place = PixelPoint(20, 3)
    for (alphabet, letter) in letters {
      let cell = try sheetCell(alphabet, letter)
      let rows = alphabet.letterRows
      var expected = window
      var lit = 0
      var hidden = 0
      for y in 0..<rows {
        for x in 0..<cell.width {
          let isLit = cell.sheet.color(x: cell.left + x, y: cell.top + y) == green
          if isLit {
            lit += 1
            expected.fill(x: place.x + x, y: place.y + y, width: 1, height: 1, color: green)
          } else if window.color(x: place.x + x, y: place.y + y) != 0x000000 {
            hidden += 1
          }
        }
      }
      #expect(lit > 0, "\(alphabet.skinName) \(letter) has no lit pixel")
      #expect(hidden > 0, "\(alphabet.skinName) \(letter): the picture is black under the letter")
      let text = PixelText(String(letter), font: alphabet, color: .displayText)
      let screen = try renderStage(
        Panel(.windowMain) { text.pixelPlaced(x: place.x, y: place.y) }, rows: 116, phone: phone,
        skin: skin)
      #expect(
        screen.firstBlockDifference(from: expected, phone: phone) == nil,
        "\(alphabet.skinName) \(letter) \(phone)")
    }
  }

  @Test(arguments: Phone.all)
  func aTextOnAStageIsOnTheGridOfTheStage(phone: Phone) throws {
    // On the screen, outside a picture, a text counts its pixels from the top left pixel of the
    // stage: its letter at pixel 241 is on the edge 241 and its pixels follow edge by edge.
    let cell = try sheetCell(.fontDisplay, "A")
    let rows = AlphabetName.fontDisplay.letterRows
    var expected = Pixels(width: 275, height: rows + 3)
    for y in 0..<rows {
      for x in 0..<cell.width where cell.sheet.color(x: cell.left + x, y: cell.top + y) == green {
        expected.fill(x: 241 + x, y: 3 + y, width: 1, height: 1, color: green)
      }
    }
    let text = PixelText("A", font: .fontDisplay, color: .displayText)
    let screen = try renderStage(
      text.pixelPlaced(x: 241, y: 3), rows: rows + 3, phone: phone, skin: skin)
    #expect(screen.firstBlockDifference(from: expected, phone: phone) == nil, "\(phone)")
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
