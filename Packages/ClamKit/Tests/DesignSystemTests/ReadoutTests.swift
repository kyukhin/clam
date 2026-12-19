import Testing

@testable import DesignSystem

/// The two numbers and the two words of the main window (spec E-05, "The kit", the board K15 of
/// `docs/design/screens/kit.html`): a number ends at the end of its box, and one word is lit.
@MainActor
@Suite struct ReadoutTests {
  /// A skin whose digits are 4 pixels wide, as the digits of the small lit letters are: a digit
  /// takes 5 pixels with the space after it.
  private let skin = TestSkin.uniform(width: 4)

  private func start(_ number: ReadoutNumber.Number, _ value: Int) -> PixelPoint {
    ReadoutArt(number, value: value, skin: skin).origin
  }

  @Test func theBitRateEndsAtTheEndOfItsBoxOfThreeDigits() {
    #expect(start(.bitRate, 128) == PixelPoint(111, 43))
    #expect(start(.bitRate, 64) == PixelPoint(116, 43))
    #expect(start(.bitRate, 8) == PixelPoint(121, 43))
  }

  @Test func theSampleRateEndsAtTheEndOfItsBoxOfTwoDigits() {
    #expect(start(.sampleRate, 44) == PixelPoint(156, 43))
    #expect(start(.sampleRate, 22) == PixelPoint(156, 43))
    #expect(start(.sampleRate, 8) == PixelPoint(161, 43))
  }

  @Test func aNumberOverTheBoxIsCutToItsLargestValueAndAnotherUnder0IsZero() {
    #expect(ReadoutArt(.bitRate, value: 1000, skin: skin).text == "999")
    #expect(ReadoutArt(.sampleRate, value: 480, skin: skin).text == "99")
    #expect(ReadoutArt(.bitRate, value: -3, skin: skin).text == "0")
    #expect(ReadoutArt(.bitRate, value: 0, skin: skin).text == "0")
  }

  @Test func theBoxesHaveTheDigitsOfThePage() {
    #expect(ReadoutNumber.Number.bitRate.digits == 3)
    #expect(ReadoutNumber.Number.sampleRate.digits == 2)
  }

  private func pictures(_ lit: ChannelWords.Lit) -> [PictureName] {
    ChannelArt(lit, skin: skin).pictures.map(\.0)
  }

  @Test func oneWordIsLitAndTheOtherIsNot() {
    #expect(pictures(.mono) == [.wordMonoOn, .wordStereoOff])
    #expect(pictures(.stereo) == [.wordMonoOff, .wordStereoOn])
  }

  @Test func noFileLightsNoWord() {
    #expect(pictures(.none) == [.wordMonoOff, .wordStereoOff])
  }

  @Test func theWordsStandAtTheirPlacesOverTheirOwnArea() {
    let art = ChannelArt(.mono, skin: skin)
    // `main-word-mono` is 217, 41 and `main-word-stereo` 241, 41; the pictures are 24 and 27 wide
    // and 12 high.
    #expect(art.area == PixelRect(217, 41, 51, 12))
    #expect(art.pictures.map(\.1) == [PixelPoint(0, 0), PixelPoint(24, 0)])
  }
}
