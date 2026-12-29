import CoreGraphics
import Testing

@testable import FeatureLibrary

/// The sums of the list window (spec E-07, C11 and C12): the place of the rows, the pixels of a
/// stage and the top of the confirmation, for the three widths of the plan: 375 points at 2 screen
/// pixels, and 393 and 440 points at 3.
@Suite(.timeLimit(.minutes(1))) struct LibraryLayoutTests {
  private static let phones: [(width: Double, height: Double, scale: Double)] = [
    (375, 667, 2), (393, 852, 3), (440, 956, 3),
  ]

  // MARK: - The edge

  @Test(arguments: phones)
  func anEdgeIsOnTheNearestScreenPixel(phone: (width: Double, height: Double, scale: Double)) {
    let pixel = phone.width / 275
    for n in [0, 1, 20, 33, 38, 40, 130, 202] {
      let edge = LibraryLayout.edge(n, pixel: pixel, scale: phone.scale)
      let screenPixels = Double(edge) * phone.scale
      #expect(abs(screenPixels - screenPixels.rounded()) < 1e-9, "edge \(n)")
      #expect(abs(Double(edge) - Double(n) * pixel) <= 0.5 / phone.scale + 1e-9, "edge \(n)")
    }
  }

  @Test func anEdgeOfAScaleThatIsNotAboveZeroIsZero() {
    #expect(LibraryLayout.edge(20, pixel: 1.4, scale: 0) == 0)
    #expect(LibraryLayout.edge(20, pixel: 1.4, scale: -1) == 0)
  }

  @Test func theEdgesOfTheReferencePhoneAreWhatThePageDraws() {
    // 393 points at 3: a pixel of the look is 1.4291 points, 4.2873 screen pixels.
    let pixel = 393.0 / 275
    #expect(LibraryLayout.edge(20, pixel: pixel, scale: 3) == CGFloat(86) / 3)
    #expect(LibraryLayout.edge(38, pixel: pixel, scale: 3) == CGFloat(163) / 3)
  }

  // MARK: - The place of the rows

  @Test(arguments: phones)
  func theRowsFillTheWindowLessItsTopAndItsBottom(
    phone: (width: Double, height: Double, scale: Double)
  ) {
    let pixel = phone.width / 275
    let window = CGFloat(phone.height - 59 - 34)
    let rows = LibraryLayout.rowsHeight(window: window, pixel: pixel, scale: phone.scale)
    let top = LibraryLayout.edge(20, pixel: pixel, scale: phone.scale)
    let bottom = LibraryLayout.edge(38, pixel: pixel, scale: phone.scale)
    #expect(rows + top + bottom == window)
    #expect(rows > 0)
  }

  @Test func aWindowThatIsLowerThanItsTwoPicturesHasNoPlaceForRows() {
    #expect(LibraryLayout.rowsHeight(window: 10, pixel: 1.4, scale: 3) == 0)
    #expect(LibraryLayout.rowsHeight(window: 0, pixel: 1.4, scale: 3) == 0)
  }

  // MARK: - The pixels of a stage

  @Test(arguments: phones)
  func aStageHoldsTheWholeHeightOfTheScreen(phone: (width: Double, height: Double, scale: Double)) {
    let pixel = phone.width / 275
    let rows = LibraryLayout.stageRows(height: CGFloat(phone.height), pixel: pixel)
    #expect(Double(rows) * pixel >= phone.height)
    #expect(Double(rows - 1) * pixel < phone.height + pixel)
  }

  @Test func aStageOfNoHeightOrOfNoPixelHasNoRow() {
    #expect(LibraryLayout.stageRows(height: 0, pixel: 1.4) == 0)
    #expect(LibraryLayout.stageRows(height: -5, pixel: 1.4) == 0)
    #expect(LibraryLayout.stageRows(height: 800, pixel: 0) == 0)
    #expect(LibraryLayout.stageRows(height: 800, pixel: .nan) == 0)
    #expect(LibraryLayout.stageRows(height: .infinity, pixel: 1.4) == 0)
  }

  // MARK: - The confirmation

  /// A phone of the table of the page, with the insets of iOS: the bottom inset is 0 on the
  /// smallest phone, which has no home indicator. `topPixels` is the screen pixel of the top that
  /// the page gives for three lines of text.
  struct Place: Sendable {
    let width: Double
    let height: Double
    let scale: Double
    let topInset: CGFloat
    let bottomInset: CGFloat
    let topPixels: Double
  }

  private static let places = [
    Place(width: 375, height: 667, scale: 2, topInset: 20, bottomInset: 0, topPixels: 854),
    Place(width: 393, height: 852, scale: 3, topInset: 59, bottomInset: 34, topPixels: 1699),
    Place(width: 440, height: 956, scale: 3, topInset: 62, bottomInset: 34, topPixels: 1922),
  ]

  private func top(_ place: Place, extraLines: Int = 0) -> CGFloat {
    LibraryLayout.confirmationTop(
      placeTop: -138,
      screenHeight: CGFloat(place.height), topInset: place.topInset,
      bottomInset: place.bottomInset, extraLines: extraLines, linePixels: 11,
      pixel: place.width / 275, scale: place.scale)
  }

  @Test(arguments: places)
  func theConfirmationStandsAtTheTopsOfTheTableOfThePage(place: Place) {
    // L20a, L7b and L20b: screen pixel 854, 1699 and 1922.
    #expect(abs(Double(top(place)) * place.scale - place.topPixels) < 1e-6)
  }

  @Test(arguments: places)
  func aLineOverThreeLiftsTheTopByElevenPixelsAndTheActionsStay(place: Place) {
    let pixel = place.width / 275
    for lines in 1...3 {
      let lifted = top(place, extraLines: lines)
      let distance = LibraryLayout.edge(138 + 11 * lines, pixel: pixel, scale: place.scale)
      let plain = LibraryLayout.edge(138, pixel: pixel, scale: place.scale)
      #expect(lifted < top(place, extraLines: lines - 1))
      #expect(abs(Double(top(place) - lifted - (distance - plain))) < 1e-9)
      let screenPixels = Double(lifted) * place.scale
      #expect(abs(screenPixels - screenPixels.rounded()) < 1e-9)
    }
    // Four lines, 11 pixels higher: at 393 points that is 47 screen pixels.
    if place.width == 393 {
      #expect(abs(Double(top(place) - top(place, extraLines: 1)) * 3 - 47) < 1e-6)
    }
  }

  @Test func anotherTopOfThePlaceGivesAnotherPlace() {
    let place = Self.places[1]
    func top(of placeTop: Int) -> CGFloat {
      LibraryLayout.confirmationTop(
        placeTop: placeTop, screenHeight: CGFloat(place.height), topInset: place.topInset,
        bottomInset: place.bottomInset, extraLines: 0, linePixels: 11, pixel: place.width / 275,
        scale: place.scale)
    }
    #expect(top(of: -100) > top(of: -138))
    #expect(top(of: -160) < top(of: -138))
    // 22 pixels more at 393 points: 94 screen pixels, to the nearest screen pixel.
    #expect(abs(Double(top(of: -138) - top(of: -160)) * 3 - 94) < 1.01)
  }

  @Test func aTextOfFewerThanThreeLinesOrALessThanZeroCountMovesNothing() {
    let place = Self.places[1]
    #expect(top(place, extraLines: -2) == top(place))
  }

  @Test func rowsLowerThan138PixelsGiveTheTopOfTheRows() {
    // A screen of 300 points: the rows have 11 pixels less than the distance of 138 pixels.
    let pixel = 393.0 / 275
    let rowsTop =
      LibraryLayout.edge(116, pixel: pixel, scale: 3)
      + LibraryLayout.edge(20, pixel: pixel, scale: 3)
    let height: CGFloat = 59 + rowsTop + LibraryLayout.edge(38, pixel: pixel, scale: 3) + 34 + 100
    let short = LibraryLayout.confirmationTop(
      placeTop: -138,
      screenHeight: height, topInset: 59, bottomInset: 34, extraLines: 0, linePixels: 11,
      pixel: pixel, scale: 3)
    #expect(short == 59 + rowsTop)
    // The same with the lines over three: the top stays at the top of the rows.
    let long = LibraryLayout.confirmationTop(
      placeTop: -138,
      screenHeight: height, topInset: 59, bottomInset: 34, extraLines: 4, linePixels: 11,
      pixel: pixel, scale: 3)
    #expect(long == 59 + rowsTop)
  }

  @Test func aScreenWithNoHeightOrNoScaleHasTheConfirmationAtZero() {
    #expect(
      LibraryLayout.confirmationTop(
        placeTop: -138,
        screenHeight: 0, topInset: 0, bottomInset: 0, extraLines: 0, linePixels: 11, pixel: 1.4,
        scale: 3) == 0)
    #expect(
      LibraryLayout.confirmationTop(
        placeTop: -138,
        screenHeight: 852, topInset: 59, bottomInset: 34, extraLines: 0, linePixels: 11,
        pixel: 1.4, scale: 0) == 0)
    #expect(
      LibraryLayout.confirmationTop(
        placeTop: -138,
        screenHeight: .infinity, topInset: 0, bottomInset: 0, extraLines: 0, linePixels: 11,
        pixel: 1.4, scale: 3) == 0)
  }

  // MARK: - The lines of the text

  @Test(arguments: phones)
  func theLinesOverThreeComeFromTheHeightOfThePicture(
    phone: (width: Double, height: Double, scale: Double)
  ) {
    let pixel = phone.width / 275
    for extra in 0...3 {
      let height = LibraryLayout.edge(78 + 11 * extra, pixel: pixel, scale: phone.scale)
      #expect(
        LibraryLayout.extraLines(
          height: height, baseRows: 78, lineRows: 11, pixel: pixel, scale: phone.scale) == extra)
    }
  }

  @Test func aHeightUnderTheThreeLinesOrNotANumberGivesNoLineOverThree() {
    #expect(
      LibraryLayout.extraLines(height: 10, baseRows: 78, lineRows: 11, pixel: 1.4, scale: 3) == 0)
    #expect(
      LibraryLayout.extraLines(height: .nan, baseRows: 78, lineRows: 11, pixel: 1.4, scale: 3) == 0)
    #expect(
      LibraryLayout.extraLines(height: 200, baseRows: 78, lineRows: 0, pixel: 1.4, scale: 3) == 0)
  }
}
