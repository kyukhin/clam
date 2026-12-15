import Testing

@testable import DesignSystem

/// What a message draws and where its parts stand (spec E-05, "The kit", Message, C10). The places
/// are those of `kit.html`, board K9, counted from the corner of the place of the rows of a list.
@MainActor
@Suite struct MessageArtTests {
  private let skin = TestSkin.listWidths
  private let intro =
    "Clam plays the audiobooks that you keep in a storage of your own. No book is here yet. "
    + "Add a book by its link."

  @Test func aMessageOfOneLineHasItsTextAtThePaddingOfTheSkin() throws {
    let art = MessageArt(
      text: "No book has \"zzz\" in its title.", isBusy: false, hasAction: false, skin: skin)
    #expect(art.lineCount == 1)
    // The page puts the corner at 11, 10 and the text at 16, 16.
    #expect(art.textAt == PixelPoint(5, 6))
    #expect(art.size == PixelSize(width: 245, height: 6 + 13))
  }

  @Test func aMessageOfThreeLinesHasItsActionAGapUnderTheLastLine() {
    let art = MessageArt(text: intro, isBusy: false, hasAction: true, skin: skin)
    #expect(art.lineCount == 3)
    // The page puts the corner at 11, 42 and the button at 16, 92.
    #expect(art.actionAt == PixelPoint(5, 50))
    #expect(art.size.height == 6 + 3 * 13 + 5 + 17)
  }

  @Test func aMessageWithNoActionEndsWithItsLastLine() {
    let art = MessageArt(text: intro, isBusy: false, hasAction: false, skin: skin)
    #expect(art.size.height == 6 + 3 * 13)
  }

  @Test func aBusyMessageHasTheTwoLampsBeforeItsText() {
    let art = MessageArt(text: "Loading the books...", isBusy: true, hasAction: false, skin: skin)
    // The page puts the corner at 11, 124, the lamps at 16, 133 and the text at 28, 130.
    #expect(art.busyAt == PixelPoint(5, 9))
    #expect(art.textAt == PixelPoint(17, 6))
  }

  @Test func theBusyMarkTakesRoomFromTheLine() {
    let text = "aaaa bbbb cccc dddd eeee ffff gggg hhhh iiii jjjj kkkk llll mmmm nnnn oooo pppp"
    let plain = MessageArt(text: text, isBusy: false, hasAction: false, skin: skin)
    let busy = MessageArt(text: text, isBusy: true, hasAction: false, skin: skin)
    #expect(busy.lineCount >= plain.lineCount)
    for line in busy.lines ?? [] {
      #expect((skin.textWidth(line, font: .fontList) ?? 0) <= MessageArt.lineLimit - 12)
    }
  }

  @Test func aSkinWithTheSystemFontHasNoLinesToDraw() {
    let art = MessageArt(text: "A text", isBusy: false, hasAction: false, skin: PlainSkin())
    #expect(art.lines == nil)
    #expect(art.lineCount == 1)
  }

  // MARK: The busy mark

  @Test func theTwoLampsLightInTurnEachForTheTimeOfAStep() {
    #expect(BusyClock.litLamp(at: 0, step: 0.4, reduceMotion: false) == 0)
    #expect(BusyClock.litLamp(at: 0.39, step: 0.4, reduceMotion: false) == 0)
    #expect(BusyClock.litLamp(at: 0.4, step: 0.4, reduceMotion: false) == 1)
    #expect(BusyClock.litLamp(at: 0.79, step: 0.4, reduceMotion: false) == 1)
    #expect(BusyClock.litLamp(at: 0.8, step: 0.4, reduceMotion: false) == 0)
    #expect(BusyClock.litLamp(at: 1_000_000.1, step: 0.4, reduceMotion: false) == 0)
  }

  @Test func withReduceMotionOnTheFirstLampIsLitAndStands() {
    for time in [0.0, 0.4, 0.8, 1.7, 12345.6] {
      #expect(BusyClock.litLamp(at: time, step: 0.4, reduceMotion: true) == 0)
    }
  }

  @Test func theLampThatIsLitHasTheColorOfALitLampAndTheOtherOneIsOff() {
    #expect(
      BusyClock.ops(lit: 0, size: 3, gap: 2) == [
        .fill(PixelRect(0, 0, 3, 3), .lampOn), .fill(PixelRect(5, 0, 3, 3), .lampOff),
      ])
    #expect(
      BusyClock.ops(lit: 1, size: 3, gap: 2) == [
        .fill(PixelRect(0, 0, 3, 3), .lampOff), .fill(PixelRect(5, 0, 3, 3), .lampOn),
      ])
  }
}
