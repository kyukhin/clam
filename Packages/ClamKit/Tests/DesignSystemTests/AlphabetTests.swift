import SwiftUI
import Testing

@testable import DesignSystem

/// The type of an alphabet, and the letters that three of the four alphabets have (spec E-05, "The
/// letters", C5).
@Suite struct AlphabetTests {
  private func alphabet(letters: [Unicode.Scalar], widths: [Int]) -> BitmapAlphabet? {
    BitmapAlphabet(
      sheet: Image(systemName: "circle"), cellWidth: 8, letterRows: 7, lettersPerLine: 23,
      letters: letters, widths: widths)
  }

  @Test func theLettersAreTwoHundredAndThirty() {
    #expect(SkinLetters.all.count == 230)
    #expect(SkinLetters.basicLatin.count == 95)
    #expect(SkinLetters.russian.count == 66)
    #expect(SkinLetters.greek.count == 69)
  }

  @Test func eachGroupOfLettersIsInAscendingOrderAndNoLetterStandsTwice() {
    for group in [SkinLetters.basicLatin, SkinLetters.russian, SkinLetters.greek] {
      let values = group.map(\.value)
      #expect(values == values.sorted())
    }
    let values = SkinLetters.all.map(\.value)
    #expect(Set(values).count == values.count)
    #expect(SkinLetters.all == SkinLetters.basicLatin + SkinLetters.russian + SkinLetters.greek)
  }

  @Test func theLettersHaveTheRangesOfTheSpec() {
    #expect(SkinLetters.basicLatin.first?.value == 0x20)
    #expect(SkinLetters.basicLatin.last?.value == 0x7E)
    #expect(SkinLetters.russian.map(\.value).prefix(2) == [0x401, 0x410])
    #expect(SkinLetters.russian.last?.value == 0x451)
    #expect(!SkinLetters.russian.map(\.value).contains(0x402))
    #expect(SkinLetters.greek.map(\.value).prefix(3) == [0x386, 0x388, 0x389])
    #expect(SkinLetters.greek.last?.value == 0x3CE)
    #expect(!SkinLetters.greek.map(\.value).contains(0x3A2))
  }

  @Test func anAlphabetGivesTheWidthOfEachLetterItHas() throws {
    let letters: [Unicode.Scalar] = ["A", "B", " "]
    let font = try #require(alphabet(letters: letters, widths: [5, 4, 3]))
    #expect(font.width(of: "A") == 5)
    #expect(font.width(of: "B") == 4)
    #expect(font.width(of: " ") == 3)
    #expect(font.width(of: "C") == nil)
    #expect(font.letters == letters)
  }

  @Test func anAlphabetNeedsOneWidthForEachLetter() {
    #expect(alphabet(letters: ["A", "B"], widths: [5]) == nil)
    #expect(alphabet(letters: ["A"], widths: [5, 4]) == nil)
  }

  @Test func anAlphabetHasNoLetterTwice() {
    #expect(alphabet(letters: ["A", "A"], widths: [5, 4]) == nil)
  }

  @Test func anAlphabetWithNoLetterIsAllowed() throws {
    let font = try #require(alphabet(letters: [], widths: []))
    #expect(font.width(of: "A") == nil)
  }
}
