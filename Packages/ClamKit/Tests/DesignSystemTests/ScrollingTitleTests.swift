import Testing

@testable import DesignSystem

/// The scrolling title (spec E-05, "The kit", Scrolling title, C7): a text that fits stands, a
/// longer text moves one letter at each step, and with Reduce Motion on it stands (`docs/design/
/// screens/player.html`, "Not in a picture: what moves").
@MainActor
@Suite struct ScrollingTitleTests {
  /// A skin whose capital letters, the space, the star and the digits are 3 pixels wide, so each
  /// letter has the step of 5: a place of 5 letters is 25 pixels, and 5 letters fit it.
  private func skin(width: Int = 3, wide: [Unicode.Scalar: Int] = [:]) -> TestSkin {
    var letters: [Unicode.Scalar: Int] = [:]
    for scalar in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 *<>:.".unicodeScalars {
      // T and * are 5 pixels wide, as in the alphabet.
      letters[scalar] = wide[scalar] ?? (scalar == "T" || scalar == "*" ? 5 : width)
    }
    return TestSkin(letters: letters)
  }

  private func scroll(_ text: String, letters: Int = 5, skin: TestSkin? = nil) -> TitleScroll {
    TitleScroll(text, letters: letters, skin: skin ?? self.skin())!
  }

  /// The place of each letter that shows, as the letters of the text it belongs to.
  private func xs(_ scroll: TitleScroll, steps: Int) -> [Int] {
    scroll.visible(steps: steps).map(\.x)
  }

  // MARK: The text that fits

  @Test func aTextThatFitsItsPlaceStandsWhateverTheCountOfSteps() {
    let fitting = scroll("ABCDE")
    #expect(fitting.fits)
    #expect(xs(fitting, steps: 0) == [0, 5, 10, 15, 20])
    for steps in [1, 4, 5, 12, 999] {
      #expect(xs(fitting, steps: steps) == [0, 5, 10, 15, 20], "\(steps) steps")
    }
  }

  @Test func aShorterTextShowsAllOfItAtItsStart() {
    let short = scroll("AB")
    #expect(short.fits)
    #expect(xs(short, steps: 30) == [0, 5])
  }

  // MARK: The text that does not fit

  /// A skin whose letters have each its own width, so a test tells one letter from another by its
  /// width: A, B, C and D are 1, 2, 3 and 4 pixels wide, E to H the same, a space is 2 and a star 5.
  private func distinct() -> TestSkin {
    var letters: [Unicode.Scalar: Int] = [" ": 2, "*": 5]
    for (index, scalar) in "ABCDEFGH".unicodeScalars.enumerated() {
      letters[scalar] = index % 4 + 1
    }
    return TestSkin(letters: letters)
  }

  private func widths(_ scroll: TitleScroll, steps: Int) -> [Int] {
    scroll.visible(steps: steps).map(\.width)
  }

  @Test func aLongerTextShowsTheLettersThatFitAtItsStartAndMovesOneLetterAtEachStep() {
    let long = scroll("ABCDEFGH", skin: distinct())
    #expect(!long.fits)
    #expect(xs(long, steps: 0) == [0, 5, 10, 15, 20])
    // The letters are 1, 2, 3, 4, 1, 2, 3, 4 wide: each step drops the first one.
    #expect(widths(long, steps: 0) == [1, 2, 3, 4, 1])
    #expect(widths(long, steps: 1) == [2, 3, 4, 1, 2])
    #expect(widths(long, steps: 3) == [4, 1, 2, 3, 4])
  }

  @Test func aLetterThatDoesNotFitTheWholePlaceIsNotShown() {
    // The place has 25 pixels, and a letter of the sixth step would start at 25.
    #expect(scroll("ABCDEFGH").visible(steps: 0).count == 5)
    // A wide letter takes the step of its width and 1 pixel, so fewer letters fit.
    let wide = scroll("MMMMMM", skin: skin(width: 3, wide: ["M": 5]))
    #expect(xs(wide, steps: 0) == [0, 6, 12, 18])
  }

  @Test func afterTheEndOfTheTextComeThreeStarsAndThenTheTextAgain() {
    // A place of 7 letters: 35 pixels, and a star takes 5 with its step.
    let long = scroll("ABCDEFGH", letters: 7, skin: distinct())
    #expect(!long.fits)
    #expect(long.loopLength == "ABCDEFGH".count + TitleScroll.gap.count)
    #expect(TitleScroll.gap == "  ***  ")
    // At the 8th step the first letter is the first letter of the gap: two spaces, then the stars.
    #expect(widths(long, steps: 8) == [2, 2, 5, 5, 5, 2, 2])
    // Five steps later the stars have gone, and two spaces and the start of the text follow.
    #expect(widths(long, steps: 13) == [2, 2, 1, 2, 3, 4, 1])
    // A full turn gives the start again.
    #expect(long.visible(steps: long.loopLength) == long.visible(steps: 0))
    #expect(long.visible(steps: long.loopLength * 3 + 2) == long.visible(steps: 2))
  }

  @Test func theTitleIsWrittenInCapitalLetters() {
    #expect(scroll("abc").text == "ABC")
  }

  @Test func aNumberOfStepsUnder0ShowsTheStart() {
    let long = scroll("ABCDEFGH", skin: distinct())
    #expect(long.visible(steps: -3) == long.visible(steps: 0))
  }

  // MARK: The time

  @Test func theTitleStandsAtItsStartForTheTwoSecondsAndThenMakesFourStepsASecond() {
    func steps(_ elapsed: Double) -> Int {
      TitleScroll.steps(elapsed: elapsed, rate: 4, pause: 2)
    }
    #expect(steps(0) == 0)
    #expect(steps(1.99) == 0)
    #expect(steps(2) == 1)
    #expect(steps(2.24) == 1)
    #expect(steps(2.25) == 2)
    #expect(steps(3) == 5)
    #expect(steps(12) == 41)
    #expect(steps(-1) == 0)
  }

  // MARK: Reduce Motion

  @Test func theTitleLineMovesOnlyWhenItsTextDoesNotFitAndNothingStopsIt() {
    #expect(TitleMotion.moves(.titleLine, fits: false, reduceMotion: false, step: nil))
    #expect(!TitleMotion.moves(.titleLine, fits: true, reduceMotion: false, step: nil))
  }

  @Test func withReduceMotionOnTheTitleStandsAtItsStart() {
    #expect(!TitleMotion.moves(.titleLine, fits: false, reduceMotion: true, step: nil))
  }

  @Test func aFrameThatTheScreenAsksForDoesNotMoveAndTheBoxUnderTheListNeverMoves() {
    #expect(!TitleMotion.moves(.titleLine, fits: false, reduceMotion: false, step: 31))
    #expect(!TitleMotion.moves(.listBox, fits: false, reduceMotion: false, step: nil))
  }

  // MARK: The places

  @Test func theTitleLineHasThirtyOneLettersAndTheBoxUnderTheListEighteen() {
    let line = TitleArt("A", place: .titleLine, skin: skin())
    #expect(line.origin == PixelPoint(111, 27))
    #expect(line.scroll?.placeWidth == 155)
    let box = TitleArt("A", place: .listBox, skin: skin())
    #expect(box.origin == PixelPoint(132, 10))
    #expect(box.scroll?.placeWidth == 90)
    #expect(line.rate == 4)
    #expect(line.pause == 2)
  }

  @Test func theBoxCutsItsTextAfterTheLettersThatFit() {
    let box = TitleArt(
      "Jules Verne - Twenty Thousand Leagues Under the Sea", place: .listBox, skin: skin())
    // 18 letters of 5 pixels, so the 18th letter is the last one that fits.
    #expect(box.scroll?.visible(steps: 0).count == 18)
    #expect(box.scroll?.visible(steps: 0).count == box.scroll?.visible(steps: 40).count)
  }

  @Test func theThreeTextsOfThePageFitOrDoNotAsThePageDraws() {
    let uniform = skin(width: 4)
    let line = { (text: String) in TitleArt(text, place: .titleLine, skin: uniform).scroll }
    #expect(line("Chapter 01. A Shifting Reef")?.fits == true)
    #expect(
      line("3. Chapter 03. I Form My Resolution <42:10>  ***  Jules Verne")?.fits == false)
  }

  @Test func aSkinWithNoLettersGivesNoScroll() {
    #expect(TitleArt("A", place: .titleLine, skin: PlainSkin()).scroll == nil)
  }
}
