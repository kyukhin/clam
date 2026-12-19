import Testing

@testable import DesignSystem

/// The slider (spec E-05, "The kit", Slider, C7): the share for the place of the finger, the steps,
/// and where the thumb stands for a share, as `docs/design/screens/kit.html`, board K7, draws it.
@MainActor
@Suite struct SliderArtTests {
  private let skin = TestSkin()

  private func art(_ kind: SliderKind) -> SliderArt { SliderArt(kind, skin: skin) }

  // MARK: The place of the thumb

  @Test func theLongThumbStandsAtTheThreePlacesOfThePage() {
    let long = art(.long)
    #expect(long.start == PixelPoint(17, 72))
    #expect(long.thumbX(share: 0) == 17)
    #expect(long.thumbX(share: 0.5) == 126)
    #expect(long.thumbX(share: 1) == 235)
  }

  @Test func theOrangeThumbStandsAtTheThreePlacesOfThePage() {
    let volume = art(.volume)
    #expect(volume.start == PixelPoint(107, 58))
    #expect(volume.thumbX(share: 0) == 107)
    #expect(volume.thumbX(share: 0.5) == 132)
    #expect(volume.thumbX(share: 1) == 157)
  }

  @Test func theGreenThumbMovesTwentyFourPixelsAndItsMiddleIsTwelveAfterItsStart() {
    let balance = art(.balance)
    #expect(balance.start == PixelPoint(177, 58))
    #expect(balance.thumbX(share: 0) == 177)
    #expect(balance.thumbX(share: 0.5) == 189)
    #expect(balance.thumbX(share: 1) == 201)
  }

  @Test func theThumbStandsOnTheNearestPixelAndNeverLeavesItsTravel() {
    let long = art(.long)
    #expect(long.thumbX(share: 0.33) == 17 + 72)
    #expect(long.thumbX(share: 0.0022) == 17)
    #expect(long.thumbX(share: 0.0024) == 18)
    #expect(long.thumbX(share: -2) == 17)
    #expect(long.thumbX(share: 7) == 235)
  }

  @Test func theThumbsAreThePicturesOfTheirKindAndLook() {
    #expect(art(.long).picture(.plain) == .thumbSlider)
    #expect(art(.long).picture(.held) == .thumbSliderHeld)
    #expect(art(.long).picture(.disabled) == .thumbSliderDisabled)
    for kind in [SliderKind.volume, .balance] {
      #expect(art(kind).picture(.plain) == .thumbLevel)
      #expect(art(kind).picture(.held) == .thumbLevelHeld)
      #expect(art(kind).picture(.disabled) == .thumbLevelDisabled)
    }
    #expect(art(.long).thumbSize == PixelSize(width: 28, height: 10))
    #expect(art(.volume).thumbSize == PixelSize(width: 14, height: 11))
  }

  // MARK: The place of the finger

  @Test func theFingerAtTheMiddleOfTheThumbGivesTheShareOfTheThumb() {
    let long = art(.long)
    // The area starts at the start of the thumb at 0, and the finger is at the middle of the thumb.
    #expect(long.share(atFinger: 14) == 0)
    #expect(long.share(atFinger: 14 + 109) == 0.5)
    #expect(long.share(atFinger: 14 + 218) == 1)
    let volume = art(.volume)
    #expect(volume.share(atFinger: 7 + 25) == 0.5)
  }

  @Test func aFingerOutsideTheTravelGivesTheEndOfIt() {
    let long = art(.long)
    #expect(long.share(atFinger: -40) == 0)
    #expect(long.share(atFinger: 3) == 0)
    #expect(long.share(atFinger: 500) == 1)
  }

  @Test func theShareThatTheFingerGivesPutsTheThumbUnderTheFinger() {
    let long = art(.long)
    for finger in stride(from: 14.0, through: 232.0, by: 7.5) {
      let thumb = long.thumbX(share: long.share(atFinger: finger)) - long.start.x
      // The middle of the thumb is within half a pixel of the finger.
      #expect(abs(Double(thumb) + 14 - finger) <= 0.5, "finger \(finger)")
    }
  }

  @Test func theAreaOfASliderIsItsTravelAndItsThumb() {
    #expect(art(.long).areaWidth == 218 + 28)
    #expect(art(.volume).areaWidth == 50 + 14)
    #expect(art(.balance).areaWidth == 24 + 14)
  }

  // MARK: The steps of VoiceOver

  @Test func aStepOfVoiceOverMovesTheShareByTheStepOfTheScreen() {
    #expect(SliderArt.stepped(0.5, by: 0.1, increasing: true) == 0.6)
    #expect(SliderArt.stepped(0.5, by: 0.1, increasing: false) == 0.4)
    #expect(SliderArt.stepped(0.5, by: 0.25, increasing: true) == 0.75)
  }

  @Test func aStepNeverLeavesTheRangeFromZeroToOne() {
    #expect(SliderArt.stepped(0.95, by: 0.1, increasing: true) == 1)
    #expect(SliderArt.stepped(1, by: 0.1, increasing: true) == 1)
    #expect(SliderArt.stepped(0.05, by: 0.1, increasing: false) == 0)
    #expect(SliderArt.stepped(0, by: 0.1, increasing: false) == 0)
  }

  @Test func tenStepsOfATenthTakeTheSliderFromZeroToOne() {
    var share = 0.0
    for _ in 0..<10 { share = SliderArt.stepped(share, by: 0.1, increasing: true) }
    #expect(abs(share - 1) < 1e-9)
  }

  @Test func theValueThatIOSAsksForOnlyGivesTheDirectionOfAStep() {
    // The slider of iOS in the accessibility tree asks for a value a step away, and the kit moves
    // by its own step, so the steps of VoiceOver are the steps of the kit.
    #expect(SliderArt.step(0.5, toward: 0.55, by: 0.1) == 0.6)
    #expect(SliderArt.step(0.5, toward: 0.2, by: 0.1) == 0.4)
    #expect(SliderArt.step(0.5, toward: 0.5, by: 0.1) == 0.5)
    #expect(SliderArt.step(1, toward: 1.3, by: 0.1) == 1)
    #expect(SliderArt.step(0, toward: -0.2, by: 0.1) == 0)
    #expect(SliderArt.step(0.5, toward: 0.7, by: 0.25) == 0.75)
  }

  @Test func aMoveThatIsNotClearlySidewaysIsNotAHorizontalMove() {
    #expect(HorizontalPan.isHorizontal(across: 10, along: 2))
    #expect(!HorizontalPan.isHorizontal(across: 2, along: 10))
    #expect(!HorizontalPan.isHorizontal(across: 5, along: 5))
    #expect(!HorizontalPan.isHorizontal(across: 0, along: 4))
  }

  @Test func aSkinWithNoPicturesHasNoLookForASlider() {
    #expect(!SliderArt(.long, skin: PlainSkin()).hasLook)
    #expect(art(.long).hasLook)
  }
}
