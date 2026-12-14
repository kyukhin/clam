import SwiftUI
import Testing

@testable import DesignSystem

/// A letter is the lit pixels of its own cell of the sheet: the black back is no part of it and the
/// gray line that gives its width is outside its rows (spec E-05, "The retro skin").
@MainActor
@Suite struct LetterAtlasTests {
  private func atlas() throws -> LetterAtlas {
    guard case .bitmap(let font) = TestSkin().alphabet(.fontDisplay) else {
      throw TestFailure.notBitmap
    }
    return font.atlas
  }

  private enum TestFailure: Error { case notBitmap }

  @Test func aLetterHasOnlyItsLitPixels() throws {
    let shape = try #require(try atlas().shape(of: "A"))
    // The test sheet lights the top row over the width and the first column below it.
    #expect(shape.width == 4)
    #expect(shape.rows == AlphabetName.fontDisplay.letterRows)
    var painted = 0
    for run in shape.runs { painted += run.length }
    #expect(painted == 4 + (AlphabetName.fontDisplay.letterRows - 1))
    #expect(shape.runs.first == PixelRun(row: 0, column: 0, length: 4))
    #expect(shape.runs.dropFirst().allSatisfy { $0.column == 0 && $0.length == 1 })
  }

  @Test func theGrayLineUnderALetterIsNotPartOfIt() throws {
    let shape = try #require(try atlas().shape(of: "B"))
    #expect(shape.runs.allSatisfy { $0.row < AlphabetName.fontDisplay.letterRows })
  }

  @Test func aSpaceHasNoPixels() throws {
    let shape = try #require(try atlas().shape(of: " "))
    #expect(shape.width == 2)
    #expect(shape.runs.isEmpty)
  }

  @Test func aLetterThatTheAlphabetLacksHasNoShape() throws {
    #expect(try atlas().shape(of: "Z") == nil)
  }

  @Test func theLineHeightOfASheetIsItsHeightForEachLine() throws {
    let atlas = try atlas()
    #expect(atlas.sheetLineHeight == AlphabetName.fontDisplay.letterRows + 3)
  }
}
