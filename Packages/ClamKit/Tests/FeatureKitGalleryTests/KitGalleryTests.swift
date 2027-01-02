import Localization
import SwiftUI
import Testing

@testable import DesignSystem
@testable import FeatureKitGallery

/// The list of the boards of the gallery and their sizes (spec E-05, C10): the boards K1 to K15 and
/// K17 of `docs/design/screens/kit.html`, in the order of the page.
@MainActor
@Suite struct KitGalleryTests {
  @Test func theGalleryHasTheBoardsOfThisTicketInTheOrderOfThePage() {
    #expect(
      KitBoard.allCases.map(\.number) == [
        "K1", "K2", "K3", "K4", "K5", "K6", "K7", "K8", "K9", "K10", "K11", "K12", "K13", "K14",
        "K15", "K17",
      ])
  }

  @Test func theGalleryHasNoBoardForTheEqualizerWindow() {
    #expect(!KitBoard.allCases.map(\.number).contains("K16"))
  }

  @Test func eachBoardHasACaptionThatStartsWithItsNumber() {
    for board in KitBoard.allCases {
      #expect(KitGalleryView.caption(of: board).hasPrefix(board.number + ". "), "\(board)")
    }
    #expect(KitGalleryView.caption(of: .k3) == "K3. Time display")
    #expect(KitGalleryView.caption(of: .k4) == "K4. Scrolling title")
    #expect(KitGalleryView.caption(of: .k5) == "K5. List and row")
    #expect(KitGalleryView.caption(of: .k6) == "K6. Button")
    #expect(KitGalleryView.caption(of: .k7) == "K7. Slider")
    #expect(KitGalleryView.caption(of: .k8) == "K8. Text field")
    #expect(KitGalleryView.caption(of: .k9) == "K9. Message")
    #expect(KitGalleryView.caption(of: .k10) == "K10. Confirmation")
    #expect(KitGalleryView.caption(of: .k11) == "K11. Progress mark")
    #expect(
      KitGalleryView.caption(of: .k15)
        == "K15. Digits of the time display, the two numbers and the two words")
    #expect(KitGalleryView.caption(of: .k17) == "K17. Task window")
  }

  @Test func aGalleryWithNoArgumentShowsEachBoardInTheOrderOfThePage() {
    #expect(KitGalleryView().boards == KitBoard.allCases)
  }

  /// The root `k5` of the app shows board K5 alone (spec E-05, "The gallery and the assembly").
  @Test func aGalleryOfSomeBoardsShowsThoseOnlyInTheOrderOfThePage() {
    #expect(KitGalleryView(boards: [.k5]).boards == [.k5])
    #expect(KitGalleryView(boards: [.k17, .k5, .k1]).boards == [.k1, .k5, .k17])
    #expect(KitGalleryView(boards: [.k5, .k5]).boards == [.k5])
    #expect(KitGalleryView(boards: []).boards.isEmpty)
  }

  @Test func theCaptionOfEachBoardHasItsOwnIdentifier() {
    let identifiers = KitBoard.allCases.map { KitGalleryView.Identifier.caption($0) }
    #expect(Set(identifiers).count == KitBoard.allCases.count)
    #expect(identifiers.first == "kitgallery.caption.k1")
  }

  // MARK: The size of a board

  /// A phone: the width of its screen in points and its screen pixels for a point. The three phones
  /// are the smallest one, the reference phone and the widest one (spec E-05, C6).
  fileprivate struct Phone: CustomTestStringConvertible, Sendable {
    let width: Double
    let scale: Double

    static let all = [
      Phone(width: 375, scale: 2), Phone(width: 393, scale: 3), Phone(width: 440, scale: 3),
    ]

    var testDescription: String { "\(Int(width)) points, \(Int(scale)) screen pixels for a point" }

    /// The screen pixel of the edge `n` pixels of the look from the top of a board: a pixel of the
    /// look is the width divided by 275, and the edge goes to the nearest screen pixel.
    func edge(_ n: Int) -> Int { Int((Double(n) * width * scale / 275).rounded()) }
  }

  /// The size in screen pixels of a board that stands in the width of `phone`.
  private func size(of view: some View, phone: Phone) throws -> (width: Int, height: Int) {
    let renderer = ImageRenderer(
      content: view.frame(width: phone.width).environment(\.displayScale, phone.scale))
    renderer.scale = phone.scale
    let image = try #require(renderer.cgImage)
    return (image.width, image.height)
  }

  @Test(arguments: Phone.all)
  fileprivate func eachBoardFillsTheWidthOfThePhoneAndHasTheHeightThePageGives(phone: Phone) throws
  {
    // The heights of the pages in pixels of the look: 200, 72 (104 less the row of the equalizer
    // window, 32), 184, 122, 297, 308, 196, 122, 148, 182, 28, 162, 182, 162, 180 and 336. The
    // width is 750, 1,179 and 1,320 screen pixels, and each edge is on the nearest screen pixel.
    let boards: [(String, AnyView, Int)] = [
      ("K1", AnyView(PanelBoard()), 200),
      ("K2", AnyView(TitleBarBoard()), 72),
      ("K3", AnyView(TimeBoard()), 184),
      ("K4", AnyView(TitleBoard()), 122),
      ("K5", AnyView(ListBoard()), 297),
      ("K6", AnyView(ButtonBoard()), 308),
      ("K7", AnyView(SliderBoard()), 196),
      ("K8", AnyView(TextFieldBoard()), 122),
      ("K9", AnyView(MessageBoard()), 148),
      ("K10", AnyView(ConfirmationBoard()), 182),
      ("K11", AnyView(ProgressMarkBoard()), 28),
      ("K12", AnyView(LettersBoard(.display)), 162),
      ("K13", AnyView(LettersBoard(.list)), 182),
      ("K14", AnyView(LettersBoard(.title)), 162),
      ("K15", AnyView(DigitsBoard()), 180),
      ("K17", AnyView(TaskWindowBoard()), 336),
    ]
    #expect(Int(phone.width * phone.scale) == [375.0: 750, 393: 1_179, 440: 1_320][phone.width])
    for (name, view, height) in boards {
      let measured = try size(of: view, phone: phone)
      #expect(measured.width == Int(phone.width * phone.scale), "\(name) \(phone)")
      #expect(measured.height == phone.edge(height), "\(name) \(phone)")
    }
  }

  // MARK: The boards of the letters

  @Test func theNotesOfTheLettersBoardsAreWhereThePagesPutThem() {
    let counts = [95, 66, 69]
    #expect(LettersBoard.noteTops(counts: counts, layout: .display) == [4, 62, 110])
    #expect(LettersBoard.noteTops(counts: counts, layout: .list) == [4, 70, 124])
    #expect(LettersBoard.noteTops(counts: counts, layout: .title) == [4, 62, 110])
  }

  @Test func theBoardsOfTheLettersUseTheThreeBigAlphabets() {
    #expect(LettersBoard.Layout.display.alphabet == .fontDisplay)
    #expect(LettersBoard.Layout.list.alphabet == .fontList)
    #expect(LettersBoard.Layout.title.alphabet == .fontTitle)
    #expect(LettersBoard.Layout.display.cell == 8)
    #expect(LettersBoard.Layout.title.cell == 10)
    #expect(LettersBoard.Layout.list.lineStep == 12)
  }

  @Test func theLettersAreTheCodePointsOfTheSpec() {
    #expect(SkinLetters.all.count == 230)
  }

  // MARK: The list of K5

  @Test func theListOfK5ComesScrolledSoThatThePageRowsStandWhereThePageDrawsThem() {
    #expect(ListBoard.rowCount == 23)
    #expect(ListBoard.firstPageRow == 3)
    // Seven rows of 33 pixels, from the fourth row of the list.
    #expect(ListBoard.rowsPixels == 7 * 33)
    // The thumb of that list at that place is 40 pixels under its highest place, where the page
    // draws it.
    let thumb = ListThumb.top(
      offset: Double(ListBoard.firstPageRow * 33), content: ListBoard.rowCount * 33,
      viewport: ListBoard.rowsPixels, thumbHeight: 18)
    #expect(thumb == 40)
  }

  @Test(arguments: Phone.all)
  fileprivate func theSevenRowsOfThePageAreAWholeCountOfScreenPixelsHigh(phone: Phone) {
    // A row is 90, 141 and 158 screen pixels high, so the place of seven rows is 630, 987 and 1,106.
    let screen = [375.0: 630, 393: 987, 440: 1_106][phone.width] ?? 0
    let points = ListBoard.rowsHeight(pixel: phone.width / 275, scale: phone.scale)
    #expect(Int((Double(points) * phone.scale).rounded()) == screen, "\(phone)")
    #expect(ListBoard.rowsHeight(pixel: 0, scale: phone.scale) == 0)
  }

  @Test func theRowsOfThePageHaveTheTextsOfThePageAndTheStatesOfThePage() {
    let rows = (3...9).map { ListBoard.row($0) }
    #expect(rows[0].title == "Robert Louis Stevenson - Treasure Island")
    #expect(rows[0].second == "34 chapters")
    #expect(rows[0].end == "0%")
    #expect(rows[0].progress == 0)
    #expect(rows[1].progress == 37)
    #expect(rows[2].progress == 12)
    #expect(rows[3].number == "1.")
    #expect(rows[4].number == "3.")
    #expect(rows[5].number == "8.")
    #expect(rows[3].end == "21:07")
    #expect(rows[6].title == "A row with a title only")
    #expect(rows[6].number == nil && rows[6].end == nil && rows[6].second == nil)
    // The second and the fifth row of the page are marked, the third and the sixth are held.
    #expect(ListBoard.marked == [4, 7])
    #expect(ListBoard.held == [5, 8])
  }

  @Test func theRowsOutsideThePageAreSamplesWithATitleOnly() {
    #expect(ListBoard.row(0).title == "Sample row 1")
    #expect(ListBoard.row(22).title == "Sample row 23")
    #expect(ListBoard.row(10).label == "Sample row 11")
  }

  @Test func eachRowHasALabelThatVoiceOverReads() {
    for index in 0..<ListBoard.rowCount {
      #expect(!ListBoard.row(index).label.isEmpty, "row \(index)")
    }
    #expect(
      ListBoard.row(4).label
        == "Jules Verne - Twenty Thousand Leagues Under the Sea, 80 chapters, 37%")
    #expect(ListBoard.row(7).label == "3, Chapter 03. I Form My Resolution, 42:10")
  }
}
