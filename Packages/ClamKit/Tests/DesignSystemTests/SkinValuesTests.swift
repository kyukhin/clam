import SwiftUI
import Testing

@testable import DesignSystem

/// Each number, each place, the size of each picture and the rows of each alphabet are the values
/// of `docs/design/skin.md` (spec E-05, C3).
@Suite struct SkinValuesTests {
  private let document: SkinDocument
  private let skin = PlainSkin()

  init() throws {
    document = try SkinDocument.load()
  }

  @Test func eachNumberHasTheValueAndTheUnitOfTheDocument() throws {
    // The row `pixel` is a rule now, not a number; the code ticket for the `pixel` rule checks it.
    for row in document.numbers where row.name != "pixel" {
      let name = try #require(NumberName.allCases.first { $0.skinName == row.name })
      let expected = try expectedQuantity(of: row)
      #expect(skin.number(name) == expected, "\(row.name)")
    }
  }

  @Test func eachPlaceHasTheNumbersOfTheDocumentInItsOrder() throws {
    for row in document.places {
      let name = try #require(PlaceName.allCases.first { $0.skinName == row.name })
      let numbers = row.value.split(separator: ",").map {
        Int($0.trimmingCharacters(in: .whitespaces))
      }
      #expect(skin.place(name).numbers == numbers.compactMap { $0 }, "\(row.name)")
      #expect((2...4).contains(skin.place(name).numbers.count), "\(row.name)")
    }
  }

  @Test func eachPictureHasTheCountOfPixelsOfTheDocument() throws {
    for row in document.pictures where row.name != "window-equalizer" {
      let name = try #require(PictureName.allCases.first { $0.skinName == row.name })
      let sides = row.value.split(separator: " by ").compactMap { Int($0) }
      #expect(sides.count == 2, "\(row.name)")
      #expect(name.pixelSize == PixelSize(width: sides[0], height: sides[1]), "\(row.name)")
    }
  }

  @Test func eachAlphabetHasTheRowsOfTheDocument() throws {
    for row in document.alphabets {
      let name = try #require(AlphabetName.allCases.first { $0.skinName == row.name })
      let rows = row.next.split(separator: ":").first.flatMap { Int($0) }
      #expect(name.letterRows == rows, "\(row.name)")
    }
  }

  @Test func aSkinThatGivesNoNumberHasTheStandardOne() {
    struct Bare: Skin {
      var appearance: SkinAppearance { .dark }
      func color(_ name: ColorName) -> Color { PlainSkin().color(name) }
      func picture(_ name: PictureName) -> Image? { nil }
      func alphabet(_ name: AlphabetName) -> Alphabet { PlainSkin().alphabet(name) }
    }
    let bare = Bare()
    #expect(bare.number(.windowWidth) == .pixels(275))
    #expect(bare.place(.mainTime) == Place(99, 26))
  }

  @Test func aNumberInPixelsIsThatManyTimesThePixelInPoints() {
    #expect(skin.points(.windowWidth) == 275 * (4.0 / 3.0))
    #expect(skin.points(.rowHeight) == 33 * (4.0 / 3.0))
    #expect(abs(skin.points(.rowHeight) - 44) < 1e-9)
  }

  @Test func aNumberInAnotherUnitIsItself() {
    #expect(skin.points(.tapMin) == 44)
    #expect(skin.points(.scrollPause) == 2)
    #expect(skin.points(.rowLines) == 2)
  }

  @Test func aSkinThatGivesAnotherPixelChangesEveryNumberInPixels() {
    struct Large: Skin {
      var appearance: SkinAppearance { .dark }
      func color(_ name: ColorName) -> Color { PlainSkin().color(name) }
      func picture(_ name: PictureName) -> Image? { nil }
      func alphabet(_ name: AlphabetName) -> Alphabet { PlainSkin().alphabet(name) }
      func number(_ name: NumberName) -> Quantity {
        name == .pixel ? .points(2) : name.standard
      }
    }
    #expect(Large().points(.windowWidth) == 550)
    #expect(Large().points(.tapMin) == 44)
  }

  /// The value of a row of "Numbers": `275`, `44 pt`, `4/3 pt`, `0.4 s` or `4 /s`. A number with
  /// no unit is a count for the five rows that count, and pixels for the others.
  private func expectedQuantity(of row: SkinDocument.Row) throws -> Quantity {
    let parts = row.value.split(separator: " ").map(String.init)
    let amount = parts[0].split(separator: "/").compactMap { Double($0) }
    let value = try #require(amount.count == 2 ? amount[0] / amount[1] : amount.first)
    switch parts.count > 1 ? parts[1] : "" {
    case "pt": return .points(value)
    case "s": return .seconds(value)
    case "/s": return .perSecond(value)
    default:
      let counts = [
        "row-lines", "line-letters", "field-letters", "spectrum-bars", "progress-lamps",
      ]
      return counts.contains(row.name) ? .count(value) : .pixels(value)
    }
  }
}
