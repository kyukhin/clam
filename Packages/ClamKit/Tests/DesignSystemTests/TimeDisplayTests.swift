import Testing

@testable import DesignSystem

/// The time display (spec E-05, "The kit", Time display, C7): the digits of `docs/design/screens/
/// kit.html`, board K3, for each of its states. Each place below is the one that the page draws, in
/// pixels of the main window.
@MainActor
@Suite struct TimeDisplayTests {
  private struct Glyph: Equatable {
    let picture: PictureName
    let x: Int
    let color: ColorName
  }

  private func glyphs(_ reading: TimeReading) -> [Glyph] {
    TimeLayout(reading, skin: TestSkin()).glyphs.map {
      Glyph(picture: $0.picture, x: $0.x, color: $0.color)
    }
  }

  private func digit(_ picture: PictureName, _ x: Int) -> Glyph {
    Glyph(picture: picture, x: x, color: .timeText)
  }

  private func colon(_ picture: PictureName, _ x: Int) -> Glyph {
    Glyph(picture: picture, x: x, color: .timeColon)
  }

  // MARK: The six states of the page

  @Test func zeroSecondsHasTheDigitsOfTheStudy() {
    #expect(
      glyphs(.seconds(0)) == [
        digit(.digit0, 48), digit(.digit0, 60), colon(.digitColon, 71), digit(.digit0, 78),
        digit(.digit0, 90),
      ])
  }

  @Test func fiftyNineMinutesFiftyNineSecondsHasTheDigitsOfTheStudy() {
    #expect(
      glyphs(.seconds(59 * 60 + 59)) == [
        digit(.digit5, 48), digit(.digit9, 60), colon(.digitColon, 71), digit(.digit5, 78),
        digit(.digit9, 90),
      ])
  }

  @Test func oneHourHasTheNarrowDigitsAndNoZeroBeforeTheHour() {
    #expect(
      glyphs(.seconds(3600)) == [
        digit(.digitNarrow1, 46), colon(.digitNarrowColon, 54), digit(.digitNarrow0, 60),
        digit(.digitNarrow0, 69), colon(.digitNarrowColon, 77), digit(.digitNarrow0, 83),
        digit(.digitNarrow0, 92),
      ])
  }

  @Test func theLongestTimeHasTwoNarrowDigitsOfHours() {
    #expect(
      glyphs(.seconds(TimeReading.longest)) == [
        digit(.digitNarrow9, 37), digit(.digitNarrow9, 46), colon(.digitNarrowColon, 54),
        digit(.digitNarrow5, 60), digit(.digitNarrow9, 69), colon(.digitNarrowColon, 77),
        digit(.digitNarrow5, 83), digit(.digitNarrow9, 92),
      ])
  }

  @Test func aMinusSignIsABarOneDigitBeforeTheFirstDigit() {
    #expect(
      glyphs(.seconds(12 * 60 + 34, isNegative: true)) == [
        digit(.digitMinus, 36), digit(.digit1, 48), digit(.digit2, 60),
        colon(.digitColon, 71), digit(.digit3, 78), digit(.digit4, 90),
      ])
  }

  @Test func noTimeIsTwoDashesAColonAndTwoDashesDimAndOnePixelLater() {
    let dim = { (picture: PictureName, x: Int) in
      Glyph(picture: picture, x: x, color: .timeTextDim)
    }
    #expect(
      glyphs(.none) == [
        dim(.digitMinus, 49), dim(.digitMinus, 61), dim(.digitColon, 72), dim(.digitMinus, 79),
        dim(.digitMinus, 91),
      ])
  }

  // MARK: The edges of the states

  @Test func theNarrowDigitsStartAtOneHourAndNotBefore() {
    let below = glyphs(.seconds(3599))
    #expect(below.allSatisfy { ![.digitNarrow0, .digitNarrowColon].contains($0.picture) })
    #expect(below.count == 5)
    let from = glyphs(.seconds(3600))
    #expect(from.allSatisfy { $0.picture.pixelSize.width != 9 })
    #expect(from.count == 7)
  }

  @Test func tenHoursHaveTwoDigitsOfHours() {
    let ten = glyphs(.seconds(10 * 3600))
    #expect(ten.count == 8)
    #expect(ten.first == digit(.digitNarrow1, 37))
    #expect(glyphs(.seconds(9 * 3600 + 3599)).count == 7)
  }

  @Test func aMinusSignOfATimeWithHoursIsANarrowBarOneNarrowStepBeforeTheFirstDigit() {
    let first = glyphs(.seconds(3600, isNegative: true)).first
    #expect(first == digit(.digitNarrowMinus, 46 - 9))
    let two = glyphs(.seconds(10 * 3600, isNegative: true)).first
    #expect(two == digit(.digitNarrowMinus, 37 - 9))
  }

  @Test func aTimeOutsideTheRangeIsCutToIt() {
    #expect(glyphs(.seconds(TimeReading.longest + 1)) == glyphs(.seconds(TimeReading.longest)))
    #expect(glyphs(.seconds(10_000_000)) == glyphs(.seconds(TimeReading.longest)))
    #expect(glyphs(.seconds(-5)) == glyphs(.seconds(0)))
  }

  @Test func theLastDigitAlwaysEndsAtTheEndOfTheTime() {
    // `main-time` is the pixel after the last digit.
    for seconds in [0, 59, 3599, 3600, 90_000, TimeReading.longest] {
      let last = TimeLayout(.seconds(seconds), skin: TestSkin()).glyphs.last
      #expect(last.map { $0.x + $0.picture.pixelSize.width } == 99, "\(seconds)")
    }
  }

  // MARK: The plain text

  @Test func theSkinWithNoDigitsGetsTheTimeAsText() {
    #expect(TimeReading.seconds(0).plainText == "00:00")
    #expect(TimeReading.seconds(754, isNegative: true).plainText == "-12:34")
    #expect(TimeReading.seconds(3600).plainText == "1:00:00")
    #expect(TimeReading.seconds(TimeReading.longest).plainText == "99:59:59")
    #expect(TimeReading.none.plainText == "--:--")
  }

  // MARK: What is drawn

  @Test func theLampsStandAtTheirPlacesAndLightWhenAskedTo() {
    let off = TimeArt(.seconds(0), sign: .none, playLamp: false, busyLamp: false, skin: TestSkin())
    // The area starts at the first lamp and at the top of the digits: the lamps are 0 and 2, 0 and
    // 8 pixels from it.
    #expect(off.area == PixelRect(24, 26, 75, 13))
    #expect(off.drawing.ops.contains(.fill(PixelRect(0, 2, 3, 3), .lampPlayOff)))
    #expect(off.drawing.ops.contains(.fill(PixelRect(0, 8, 3, 3), .lampBusyOff)))
    let on = TimeArt(.seconds(0), sign: .none, playLamp: true, busyLamp: true, skin: TestSkin())
    #expect(on.drawing.ops.contains(.fill(PixelRect(0, 2, 3, 3), .lampPlayOn)))
    #expect(on.drawing.ops.contains(.fill(PixelRect(0, 8, 3, 3), .lampBusyOn)))
  }

  @Test func theSignStandsBeforeTheTimeInItsColorOnlyWhenThereIsOne() {
    func signShapes(_ sign: TimeSign) -> [PixelOp] {
      TimeArt(.seconds(0), sign: sign, playLamp: false, busyLamp: false, skin: TestSkin())
        .drawing.ops.filter {
          if case .shape(let shape, _, .sign) = $0 { return shape.width == 5 && shape.rows == 9 }
          return false
        }
    }
    #expect(signShapes(.none).isEmpty)
    #expect(signShapes(.playing).count == 1)
    #expect(signShapes(.paused).count == 1)
    // The sign is at 30 and 28 in the window: 6 and 2 pixels from the area.
    if case .shape(_, let at, _) = signShapes(.playing)[0] {
      #expect(at == PixelPoint(6, 2))
    }
  }

  @Test func eachDigitOfTheDrawingHasTheColorOfItsKind() {
    let ops = TimeArt(
      .seconds(754), sign: .none, playLamp: false, busyLamp: false, skin: TestSkin()
    )
    .drawing.ops
    func count(_ color: ColorName) -> Int {
      ops.filter {
        if case .shape(_, _, let shapeColor) = $0 { return shapeColor == color }
        return false
      }.count
    }
    #expect(count(.timeText) == 4)
    #expect(count(.timeColon) == 1)
    #expect(count(.timeTextDim) == 0)
  }
}
