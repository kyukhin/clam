import LibraryCore
import SourceAPI
import SourceFake
import Testing

@testable import FeatureLibrary

/// The removal of the model: REM on and off, the confirmation with the title, "Remove", "Cancel"
/// and the action of VoiceOver (spec E-07, "Removal", C6).
@MainActor
@Suite(.timeLimit(.minutes(1))) struct LibraryModelRemovalTests {
  private let treasure = ModelBench.key("treasure-island")
  private let treasureTitle = "Robert Louis Stevenson - Treasure Island"

  @Test func aTapOnRemSetsItOnAndTheBoxAsksForABookAndTakesNoTyping() async throws {
    let bench = ModelBench()
    let model = bench.model
    try await bench.untilListed()
    model.search("sea")

    model.tapRemove()

    #expect(model.isRemoving)
    #expect(model.box == .line("Tap a book"))
    #expect(bench.titles.count == 3)
    model.search("wolf")
    #expect(model.searchText == "sea")
    #expect(bench.titles.count == 3)

    model.tapRemove()
    #expect(!model.isRemoving)
    #expect(model.box == .search(prompt: "Search"))
    #expect(model.searchText == "sea")
  }

  @Test func whileRemIsOnATapOnABookBringsTheConfirmationWithItsTitle() async throws {
    let bench = ModelBench()
    let model = bench.model
    try await bench.untilListed()
    model.tapRemove()

    model.tapBook(treasure)

    #expect(
      model.confirmation
        == LibraryConfirmationText(
          book: treasure, title: "Remove the book?",
          text: "\(treasureTitle) leaves Clam. Nothing changes in the source.", cancel: "Cancel",
          remove: "Remove"))
    #expect(model.openBook == nil)
    #expect(bench.source.count(of: "tracks") == 0)
  }

  @Test func whileTheConfirmationIsOnNothingBehindItAnswers() async throws {
    let bench = ModelBench()
    let model = bench.model
    try await bench.untilListed()
    model.search("o")
    model.tapRemove()
    model.tapBook(treasure)
    let confirmation = model.confirmation
    let place = model.place

    model.tapRemove()
    model.tapBook(ModelBench.key("dracula"))
    model.askToRemove(ModelBench.key("dracula"))
    model.search("sea")
    model.tryAgain()

    #expect(model.confirmation == confirmation)
    #expect(model.isRemoving)
    #expect(model.searchText == "o")
    #expect(model.openBook == nil)
    #expect(model.place == place)
  }

  /// "Remove" takes the book out of the library, and its row goes. REM is off, and no method of
  /// the source is called.
  @Test func removeTakesTheBookOutOfTheLibraryAndSetsRemOff() async throws {
    let bench = ModelBench()
    let model = bench.model
    try await bench.untilListed()
    model.tapRemove()
    model.tapBook(treasure)
    let calls = bench.source.total

    model.confirmRemoval()

    #expect(model.confirmation == nil)
    #expect(!model.isRemoving)
    try await bench.until("13 rows") { $0.bookRowCount == 13 }
    #expect(bench.titles == ModelBench.standardTitles.filter { $0 != treasureTitle })
    #expect(try await bench.library.books().map(\.id).contains(treasure) == false)
    #expect(bench.source.total == calls)
  }

  @Test func cancelChangesNothingAndSetsRemOff() async throws {
    let bench = ModelBench()
    let model = bench.model
    try await bench.untilListed()
    model.tapRemove()
    model.tapBook(treasure)

    model.cancelRemoval()

    #expect(model.confirmation == nil)
    #expect(!model.isRemoving)
    #expect(bench.titles == ModelBench.standardTitles)
    // A removal after it ends at the library after anything that "Cancel" started: the book of
    // "Cancel" is still there.
    model.askToRemove(ModelBench.key("dracula"))
    model.confirmRemoval()
    try await bench.until("no Dracula") { _ in !bench.titles.contains("Bram Stoker - Dracula") }
    #expect(bench.titles.count == 13)
    #expect(bench.titles.contains(treasureTitle))
    #expect(try await bench.library.books().map(\.id).contains(treasure))
  }

  /// For VoiceOver a row of a book has the action "Remove": it brings the confirmation with no tap
  /// on REM, and the answer leaves REM off.
  @Test func theVoiceOverActionBringsTheConfirmationWithNoTapOnRem() async throws {
    let bench = ModelBench()
    let model = bench.model
    try await bench.untilListed()

    model.askToRemove(treasure)

    #expect(!model.isRemoving)
    #expect(model.confirmation?.book == treasure)
    #expect(
      model.confirmation?.text == "\(treasureTitle) leaves Clam. Nothing changes in the source.")
    model.confirmRemoval()
    #expect(!model.isRemoving)
    try await bench.until("13 rows") { $0.bookRowCount == 13 }
  }

  /// The removal of the one book of a search leaves the search with no row, and the removal of the
  /// last book leaves the library with none.
  @Test func theRemovalOfTheLastRowLeavesNoRowOrNoBook() async throws {
    let bench = ModelBench(catalog: ModelBench.catalog(["Alpha", "Beta"]))
    let model = bench.model
    try await bench.untilListed()
    model.search("alpha")
    model.askToRemove(ModelBench.key("b1"))
    model.confirmRemoval()
    try await bench.until("no row") { $0.booksState == .notFound }

    model.search("")
    #expect(bench.titles == ["Beta"])
    model.askToRemove(ModelBench.key("b2"))
    model.confirmRemoval()
    try await bench.until("none") { $0.booksState == .none }
    #expect(model.message?.text == "No book is here yet.")
  }

  /// REM is a decoration on the level of the chapters.
  @Test func onTheLevelOfTheChaptersRemDoesNothing() async throws {
    let bench = ModelBench()
    try await bench.untilListed()
    try await bench.openListed(ModelBench.verne)

    bench.model.tapRemove()

    #expect(!bench.model.isRemoving)
    #expect(bench.model.box == .title(ModelBench.verneTitle))
  }
}
