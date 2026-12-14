import DesignSystem
import Localization
import SwiftUI
import Testing

@testable import FeatureKitGallery

/// The list of the boards of the gallery and their sizes (spec E-05, C10): the boards K1, K2, K6,
/// K12, K13 and K14 of `docs/design/screens/kit.html`, in the order of the page.
@MainActor
@Suite struct KitGalleryTests {
  @Test func theGalleryHasTheBoardsOfThisTicketInTheOrderOfThePage() {
    #expect(KitBoard.allCases.map(\.number) == ["K1", "K2", "K6", "K12", "K13", "K14"])
  }

  @Test func theGalleryHasNoBoardForTheEqualizerWindow() {
    #expect(!KitBoard.allCases.map(\.number).contains("K16"))
  }

  @Test func eachBoardHasACaptionThatStartsWithItsNumber() {
    for board in KitBoard.allCases {
      #expect(KitGalleryView.caption(of: board).hasPrefix(board.number + ". "), "\(board)")
    }
    #expect(KitGalleryView.caption(of: .k6) == "K6. Button")
  }

  @Test func theCaptionOfEachBoardHasItsOwnIdentifier() {
    let identifiers = KitBoard.allCases.map { KitGalleryView.Identifier.caption($0) }
    #expect(Set(identifiers).count == KitBoard.allCases.count)
    #expect(identifiers.first == "kitgallery.caption.k1")
  }

  // MARK: The size of a board

  /// The size in screen pixels of a board on a phone of 3 screen pixels for a point.
  private func size(of view: some View) throws -> (width: Int, height: Int) {
    let renderer = ImageRenderer(content: view.environment(\.displayScale, 3))
    renderer.scale = 3
    let image = try #require(renderer.cgImage)
    return (image.width, image.height)
  }

  @Test func eachBoardIs393PointsWideAndHasTheHeightThePageGives() throws {
    // The heights of the pages in pixels of the look: 200, 72 (104 less the row of the equalizer
    // window, 32), 308, 162, 182 and 162. Each pixel of the look is 4 screen pixels.
    let boards: [(String, AnyView, Int)] = [
      ("K1", AnyView(PanelBoard()), 200),
      ("K2", AnyView(TitleBarBoard()), 72),
      ("K6", AnyView(ButtonBoard()), 308),
      ("K12", AnyView(LettersBoard(.display)), 162),
      ("K13", AnyView(LettersBoard(.list)), 182),
      ("K14", AnyView(LettersBoard(.title)), 162),
    ]
    for (name, view, height) in boards {
      let measured = try size(of: view)
      #expect(measured.width == 393 * 3, "\(name)")
      #expect(measured.height == height * 4, "\(name)")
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
}
