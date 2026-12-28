import LibraryCore
import SourceAPI
import SourceFake
import Testing

@testable import FeatureLibrary

/// The level "books" of the model: each state of its table, "Try again" and the search, from the
/// answers of a `Library` over `SourceFake`, with its gate and its failures (spec E-07, C6).
@MainActor
@Suite(.timeLimit(.minutes(1))) struct LibraryModelBooksTests {
  // MARK: - The states of the table

  @Test func whileTheLibraryReadsItsBooksTheStateIsLoadingWithTheBusyMessage() async throws {
    let bench = ModelBench(gate: .collections)
    try await bench.fake.waitUntilWaiting(1, for: .collections)
    let model = bench.model

    #expect(model.booksState == .loading)
    #expect(
      model.message == LibraryMessage(text: "Loading the books...", isBusy: true, action: nil))
    #expect(model.bookRowCount == 0)
    #expect(model.heading == "Books")
    #expect(model.box == .search(prompt: "Search"))
    #expect(model.openBook == nil)

    bench.fake.openGate(for: .collections)
    try await bench.untilListed()
    #expect(model.message == nil)
    #expect(model.bookRowCount == 14)
  }

  /// Until E-08 the books keep the order of the test catalog: one row for each book.
  @Test func aLibraryWithBooksIsListedWithOneRowForEachBook() async throws {
    let bench = ModelBench()
    try await bench.untilListed()

    #expect(bench.titles == ModelBench.standardTitles)
    #expect(bench.model.message == nil)
    #expect(bench.model.bookRow(at: 14) == nil)
    #expect(bench.model.bookRow(at: -1) == nil)
  }

  @Test func aLibraryWithNoBookIsNoneWithTheTextOnly() async throws {
    let bench = ModelBench(catalog: FakeCatalog(books: []))
    try await bench.until("none") { $0.booksState == .none }

    #expect(
      bench.model.message
        == LibraryMessage(text: "No book is here yet.", isBusy: false, action: nil))
    #expect(bench.model.bookRowCount == 0)
  }

  @Test(arguments: [
    (SourceError.network, "Cannot read the list of books. No network."),
    (.notFound, "Cannot read the list of books. The source did not answer."),
    (.accessDenied, "Cannot read the list of books. The source did not answer."),
    (.failed(code: "x-1"), "Cannot read the list of books. The source did not answer."),
  ])
  func aFailedReadIsFailedWithTheReasonAndTheActionTryAgain(error: SourceError, text: String)
    async throws
  {
    let bench = ModelBench()
    bench.fake.failNext(.collections, with: error)
    let model = bench.model
    try await bench.until("failed") { $0.booksState == .failed(.source(error)) }

    #expect(model.message == LibraryMessage(text: text, isBusy: false, action: "Try again"))
    #expect(model.bookRowCount == 0)
  }

  /// The library fails once with `network`. "Try again" reads again: Loading while the source
  /// waits at the gate, then the rows.
  @Test func tryAgainReadsAgainThroughLoadingToTheRows() async throws {
    let bench = ModelBench(gate: .collections)
    bench.fake.failNext(.collections, with: .network)
    bench.fake.openGate(for: .collections)
    let model = bench.model
    try await bench.until("failed") { $0.booksState == .failed(.source(.network)) }
    #expect(bench.source.count(of: "collections") == 1)

    bench.fake.closeGate(for: .collections)
    model.tryAgain()
    #expect(model.booksState == .loading)
    try await bench.fake.waitUntilWaiting(1, for: .collections)
    #expect(model.message?.isBusy == true)
    #expect(bench.source.count(of: "collections") == 2)

    bench.fake.openGate(for: .collections)
    try await bench.untilListed()
    #expect(bench.titles == ModelBench.standardTitles)
  }

  /// "Try again" does nothing in a state with no failure.
  @Test func tryAgainWithNoFailureReadsNothing() async throws {
    let bench = ModelBench()
    try await bench.untilListed()

    bench.model.tryAgain()

    #expect(bench.model.booksState == .listed)
    #expect(bench.source.count(of: "collections") == 1)
  }

  // MARK: - Search

  /// A title is in the list when it has each word of the text. The search keeps the order, and the
  /// list stands at its first row.
  @Test func aSearchLeavesTheBooksWithEachWordAndStandsAtTheFirstRow() async throws {
    let bench = ModelBench()
    let model = bench.model
    try await bench.untilListed()
    model.listScrolled(toRow: 6)
    let before = model.place

    model.search("SEA")

    #expect(model.booksState == .found)
    #expect(
      bench.titles == [
        "Jules Verne - Twenty Thousand Leagues Under the Sea", "Jack London - The Sea-Wolf",
        "Joseph Conrad - The Mirror of the Sea",
      ])
    #expect(model.searchText == "SEA")
    #expect(model.message == nil)
    #expect(model.place.row == 0)
    #expect(model.place.kind == .top)
    #expect(model.place.serial > before.serial)

    model.search("the sea")
    #expect(
      bench.titles == [
        "Jules Verne - Twenty Thousand Leagues Under the Sea", "Jack London - The Sea-Wolf",
        "Joseph Conrad - The Mirror of the Sea",
      ])
    model.search("sea wolf")
    #expect(bench.titles == ["Jack London - The Sea-Wolf"])
  }

  @Test func aSearchWithNoRowHasTheMessageWithTheTextAsTheUserTypedIt() async throws {
    let bench = ModelBench()
    let model = bench.model
    try await bench.untilListed()

    model.search("  Zzz ")

    #expect(model.booksState == .notFound)
    #expect(model.bookRowCount == 0)
    #expect(
      model.message
        == LibraryMessage(text: "No book has \"  Zzz \" in its title.", isBusy: false, action: nil))
  }

  /// A text of spaces only is no search, and the clear control brings each book again.
  @Test func spacesOnlyAndAnEmptyTextAreNoSearch() async throws {
    let bench = ModelBench()
    let model = bench.model
    try await bench.untilListed()
    model.search("zzz")
    #expect(model.booksState == .notFound)

    model.search("   ")
    #expect(model.booksState == .listed)
    #expect(bench.titles == ModelBench.standardTitles)

    model.search("sea")
    model.search("")
    #expect(model.booksState == .listed)
    #expect(bench.titles == ModelBench.standardTitles)
    #expect(model.place.row == 0)
  }

  /// While the state is Loading, None or Failed, a text changes nothing. The field keeps the
  /// text, and it is the search when the books come.
  @Test func whileLoadingATextChangesNothingAndIsTheSearchWhenTheBooksCome() async throws {
    let bench = ModelBench(gate: .collections)
    try await bench.fake.waitUntilWaiting(1, for: .collections)
    let model = bench.model
    let before = model.place

    model.search("sea wolf")

    #expect(model.booksState == .loading)
    #expect(model.message?.text == "Loading the books...")
    #expect(model.place == before)
    #expect(model.searchText == "sea wolf")
    bench.fake.openGate(for: .collections)
    try await bench.until("found") { $0.booksState == .found }
    #expect(bench.titles == ["Jack London - The Sea-Wolf"])
  }

  /// The field keeps the text: the source of the library has no book that could come later.
  @Test func inNoneATextChangesNothing() async throws {
    let bench = ModelBench(catalog: FakeCatalog(books: []))
    try await bench.until("none") { $0.booksState == .none }

    bench.model.search("zzz")

    #expect(bench.model.booksState == .none)
    #expect(bench.model.message?.text == "No book is here yet.")
    #expect(bench.model.searchText == "zzz")
  }

  /// The field keeps the text, and it is the search when "Try again" brings the books.
  @Test func inFailedATextChangesNothingAndIsTheSearchAfterTryAgain() async throws {
    let bench = ModelBench()
    bench.fake.failNext(.collections, with: .network)
    try await bench.until("failed") { $0.booksState == .failed(.source(.network)) }

    bench.model.search("zzz")

    #expect(bench.model.booksState == .failed(.source(.network)))
    #expect(bench.model.message?.action == "Try again")
    #expect(bench.model.searchText == "zzz")
    bench.model.tryAgain()
    try await bench.until("no row") { $0.booksState == .notFound }
    #expect(bench.model.message?.text == "No book has \"zzz\" in its title.")
  }

  // MARK: - A tap on a book

  @Test func aTapOnABookBringsItsChapters() async throws {
    let bench = ModelBench()
    try await bench.untilListed()

    try await bench.openListed(ModelBench.verne)

    #expect(bench.model.openBook?.title == ModelBench.verneTitle)
    #expect(bench.model.chapterRowCount == 80)
    #expect(bench.model.heading == "Chapters")
    #expect(bench.model.box == .title(ModelBench.verneTitle))
  }
}
