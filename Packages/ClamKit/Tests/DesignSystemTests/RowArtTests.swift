import Testing

@testable import DesignSystem

/// What a row draws (spec E-05, "The kit", List and row, C10): the places of the texts, the cut of a
/// long title, the colors of the three looks and the progress mark, as `docs/design/screens/
/// kit.html`, board K5, draws them. The skin of the tests has the widths of the letters of a list,
/// so the x of each letter is the x of the page. Each x is from the start of the place of the rows
/// (the page's x less 11) and each y from the top of the row.
@MainActor
@Suite struct RowArtTests {
  private let skin = TestSkin.listWidths

  private struct Letter: Equatable {
    let x: Int
    let y: Int
    let color: ColorName
  }

  private func letters(_ ops: [PixelOp]) -> [Letter] {
    ops.compactMap {
      if case .shape(_, let at, let color) = $0 { return Letter(x: at.x, y: at.y, color: color) }
      return nil
    }
  }

  private func fills(_ ops: [PixelOp]) -> [PixelOp] {
    ops.filter {
      if case .fill = $0 { return true }
      return false
    }
  }

  private func line(_ ops: [PixelOp], y: Int) -> [Int] {
    letters(ops).filter { $0.y == y }.map(\.x)
  }

  private let book = KitRowContent(
    title: "Jules Verne - Twenty Thousand Leagues Under the Sea", second: "80 chapters",
    end: "37%", progress: 37, label: "Jules Verne")
  private let chapter = KitRowContent(
    number: "1.", title: "Chapter 01. A Shifting Reef", end: "21:07", label: "Chapter 1")
  private let titleOnly = KitRowContent(title: "A row with a title only", label: "A row")

  // MARK: The places of the texts

  @Test func aBookRowHasItsTitleCutWithThreeDotsBeforeItsEndTextAndItsSecondTextUnderIt() {
    let ops = RowArt(book, skin: skin).ops(look: .marked)
    #expect(
      line(ops, y: 5) == [
        2, 7, 12, 15, 20, 27, 33, 38, 42, 47, 55, 62, 68, 74, 79, 84, 88, 96, 102, 107, 112, 117,
        121, 126, 131, 139, 144, 149, 154, 159, 164, 169, 176, 182, 187, 192, 197, 204, 208, 211,
        214, 225, 231, 237,
      ])
    #expect(line(ops, y: 18) == [2, 8, 17, 22, 27, 32, 37, 41, 46, 50])
  }

  @Test func theTitleIsCutAtTheLongestStartThatFitsWithItsDots() {
    let art = RowArt(book, skin: skin)
    #expect(art.shownTitle == "Jules Verne - Twenty Thousand Leagues Under t...")
    // The end text starts at 225, the gap is 6, the title starts at 2: 217 pixels for the title.
    let layout = TextLayout(art.shownTitle, font: .fontList, in: skin)
    #expect((layout?.width ?? 0) <= 217)
    let next = TextLayout(
      "Jules Verne - Twenty Thousand Leagues Under th...", font: .fontList, in: skin)
    #expect((next?.width ?? 0) > 217)
  }

  @Test func theThirdChapterRowOfThePageKeepsRecorAndNoMoreLetter() {
    // The dots take their steps: with "record" the dots would end at the end of the room but their
    // last step would not.
    let long = KitRowContent(
      number: "8.", title: "Chapter 08. Mobilis in Mobili (second recording)", end: "38:54",
      label: "Chapter 8")
    let art = RowArt(long, skin: skin)
    #expect(art.shownTitle == "Chapter 08. Mobilis in Mobili (second recor...")
    #expect(
      line(art.ops(look: .held), y: 12) == [
        2, 8, 14, 20, 25, 30, 35, 39, 44, 51, 57, 63, 69, 75, 80, 85, 88, 91, 94, 101, 104, 112,
        118, 123, 128, 131, 134, 140, 143, 147, 152, 157, 162, 167, 175, 179, 184, 189, 194, 198,
        201, 204, 216, 222, 228, 231, 237,
      ])
  }

  @Test func aTitleThatFitsIsNotCut() {
    #expect(RowArt(titleOnly, skin: skin).shownTitle == "A row with a title only")
    let short = KitRowContent(title: "Short", second: "1 chapter", end: "0%", label: "Short")
    #expect(RowArt(short, skin: skin).shownTitle == "Short")
  }

  @Test func aTitleThatFitsOnlyWithoutAnEndTextIsCutWhenItHasOne() {
    let title = "Jules Verne - Twenty Thousand Leagues Under the Sea"
    let withEnd = KitRowContent(title: title, end: "37%", label: "a")
    let without = KitRowContent(title: title, label: "b")
    #expect(RowArt(withEnd, skin: skin).shownTitle.hasSuffix("..."))
    #expect(RowArt(without, skin: skin).shownTitle == title)
  }

  @Test func aChapterRowHasANumberBeforeItsTitleAndNoSecondTextOnTheSingleLine() {
    let ops = RowArt(chapter, skin: skin).ops(look: .plain)
    #expect(
      line(ops, y: 12) == [
        2, 6, 12, 18, 23, 28, 33, 37, 42, 49, 55, 59, 65, 74, 80, 85, 88, 92, 96, 99, 104, 112, 118,
        123, 128, 218, 224, 228, 231, 237,
      ])
    #expect(letters(ops).allSatisfy { $0.y == 12 })
  }

  @Test func theTitleOfARowStartsAfterTheNumberItsStepAndTheGapOfThree() {
    // "1." takes 4 and 3 pixels of step: the title starts at 2 + 7 + 3.
    let ops = RowArt(chapter, skin: skin).ops(look: .plain)
    #expect(line(ops, y: 12)[2] == 12)
  }

  @Test func aRowWithATitleOnlyStandsOnTheSingleLine() {
    let ops = RowArt(titleOnly, skin: skin).ops(look: .plain)
    #expect(
      line(ops, y: 12) == [2, 11, 15, 20, 29, 35, 38, 42, 50, 58, 62, 65, 69, 72, 80, 85, 90, 93])
  }

  @Test func aRowWithASecondTextOrAProgressMarkHasItsTitleOnTheUpperLine() {
    let progressOnly = KitRowContent(title: "Name", progress: 20, label: "a")
    #expect(letters(RowArt(progressOnly, skin: skin).ops(look: .plain)).allSatisfy { $0.y == 5 })
    let secondOnly = KitRowContent(title: "Name", second: "x", label: "b")
    let ys = Set(letters(RowArt(secondOnly, skin: skin).ops(look: .plain)).map(\.y))
    #expect(ys == [5, 18])
  }

  // MARK: The three looks

  @Test func aPlainRowHasTheTextOfAListAndADimSecondText() {
    let ops = letters(RowArt(book, skin: skin).ops(look: .plain))
    #expect(ops.filter { $0.y == 5 }.allSatisfy { $0.color == .displayText })
    #expect(ops.filter { $0.y == 18 }.allSatisfy { $0.color == .displayTextDim })
    #expect(
      fills(RowArt(book, skin: skin).ops(look: .plain)).allSatisfy {
        if case .fill(_, let color) = $0 { return color != .rowBar }
        return false
      })
  }

  @Test func aMarkedRowHasWhiteTextsOnTheBarOfARow() {
    let art = RowArt(book, skin: skin)
    let ops = art.ops(look: .marked)
    #expect(ops.first == .fill(PixelRect(1, 0, 244, 33), .rowBar))
    #expect(letters(ops).allSatisfy { $0.color == .displayTextMarked })
  }

  @Test func aRowUnderTheFingerHasTheTextsOfAPlainRowOnTheBarAndTheSecondTextIsNotDim() {
    let ops = RowArt(book, skin: skin).ops(look: .held)
    #expect(ops.first == .fill(PixelRect(1, 0, 244, 33), .rowBar))
    #expect(letters(ops).allSatisfy { $0.color == .displayText })
  }

  // MARK: The progress mark

  @Test func theProgressMarkStandsAtTheEndOfTheRowTwentyPixelsUnderItsTop() {
    let ops = RowArt(book, skin: skin).ops(look: .plain)
    let lamps = fills(ops).compactMap { op -> (PixelRect, ColorName)? in
      if case .fill(let rect, let color) = op, color == .lampOn || color == .lampOff {
        return (rect, color)
      }
      return nil
    }
    #expect(lamps.count == 10)
    #expect(lamps.first?.0 == PixelRect(203, 20, 3, 5))
    #expect(lamps.last?.0 == PixelRect(239, 20, 3, 5))
    #expect(lamps.filter { $0.1 == .lampOn }.count == 4)
  }

  @Test func aRowWithNoProgressHasNoLamps() {
    #expect(fills(RowArt(chapter, skin: skin).ops(look: .plain)).isEmpty)
  }

  @Test func theSizeOfARowIsTheWidthOfTheRowsAndTheHeightOfARow() {
    #expect(RowArt(book, skin: skin).size == PixelSize(width: 245, height: 33))
  }

  @Test func aSkinWithNoLettersHasNoLookForARow() {
    #expect(!RowArt(book, skin: PlainSkin()).hasLook)
    #expect(RowArt(book, skin: skin).hasLook)
    #expect(RowArt(book, skin: PlainSkin()).shownTitle == book.title)
  }
}
