import LibraryCore
import SourceAPI
import SourceFake
import Testing

@testable import FeatureLibrary

/// The level "chapters" of the model: each state of its table, "Try again", SORT, BACK, the first
/// time, a late answer and a tap on a chapter (spec E-07, C6).
@MainActor
@Suite(.timeLimit(.minutes(1))) struct LibraryModelChapterTests {
  private let verne = ModelBench.key(ModelBench.verne)
  private let treasure = ModelBench.key("treasure-island")

  /// The first eleven titles of the book of 80 chapters, in the order of the source: chapter 5 is
  /// before chapter 4, and chapter 10 before chapter 9.
  private let sourceHead = [
    "Chapter 01. A Shifting Reef", "Chapter 02. Pro and Con", "Chapter 03. I Form My Resolution",
    "Chapter 05. At a Venture", "Chapter 04. Ned Land", "Chapter 06. At Full Steam",
    "Chapter 07. The Unknown Whale", "Chapter 08. Mobilis in Mobili (second recording)",
    "Chapter 10. The Man of the Seas", "Chapter 09. Ned Land's Tempers",
    "Chapter 11. All by Electricity",
  ]

  /// The same titles by file name.
  private var fileNameHead: [String] {
    var head = sourceHead
    head.swapAt(3, 4)
    head.swapAt(8, 9)
    return head
  }

  // MARK: - The states of the table

  @Test func whileTheSourceListsTheChaptersTheStateIsLoadingWithTheBusyMessage() async throws {
    let bench = ModelBench(gate: .tracks)
    let model = bench.model
    try await bench.untilListed()

    model.tapBook(verne)

    #expect(model.openBook?.title == ModelBench.verneTitle)
    #expect(model.chaptersState == .loading)
    #expect(
      model.message == LibraryMessage(text: "Loading the chapters...", isBusy: true, action: nil))
    #expect(model.chapterRowCount == 0)
    #expect(model.heading == "Chapters")
    #expect(model.box == .title(ModelBench.verneTitle))
    try await bench.fake.waitUntilWaiting(1, for: .tracks)

    bench.fake.openGate(for: .tracks)
    try await bench.until("listed") { $0.chaptersState == .listed }
    #expect(model.message == nil)
    #expect(model.chapterRowCount == 80)
    #expect(Array(bench.chapterTitles.prefix(11)) == sourceHead)
  }

  @Test func aBookWithNoChapterIsNoneWithTheTextOnly() async throws {
    let catalog = FakeCatalog(books: [FakeCatalog.Book(id: "empty", title: "Empty", tracks: [])])
    let bench = ModelBench(catalog: catalog)
    try await bench.untilListed()

    bench.model.tapBook(ModelBench.key("empty"))
    try await bench.until("none") { $0.chaptersState == .none }

    #expect(
      bench.model.message
        == LibraryMessage(text: "This book has no chapter.", isBusy: false, action: nil))
    #expect(bench.model.chapterRowCount == 0)
  }

  @Test(arguments: [
    (SourceError.network, "Cannot read the chapters. No network."),
    (.notFound, "Cannot read the chapters. The source did not answer."),
    (.rateLimited(retryAfter: nil), "Cannot read the chapters. The source did not answer."),
  ])
  func aFailedListingIsFailedWithTheReasonAndTheActionTryAgain(error: SourceError, text: String)
    async throws
  {
    let bench = ModelBench()
    try await bench.untilListed()
    bench.fake.failNext(.tracks, with: error)

    bench.model.tapBook(verne)
    try await bench.until("failed") { $0.chaptersState == .failed(.source(error)) }

    #expect(bench.model.message == LibraryMessage(text: text, isBusy: false, action: "Try again"))
    #expect(bench.model.chapterRowCount == 0)
    #expect(bench.model.box == .title(ModelBench.verneTitle))
  }

  @Test func tryAgainAsksTheSourceAgainThroughLoadingToTheRows() async throws {
    let bench = ModelBench()
    let model = bench.model
    try await bench.untilListed()
    bench.fake.failNext(.tracks, with: .network)
    model.tapBook(verne)
    try await bench.until("failed") { $0.chaptersState == .failed(.source(.network)) }
    bench.fake.closeGate(for: .tracks)

    model.tryAgain()

    #expect(model.chaptersState == .loading)
    try await bench.fake.waitUntilWaiting(1, for: .tracks)
    #expect(bench.source.count(of: "tracks") == 2)
    bench.fake.openGate(for: .tracks)
    try await bench.until("listed") { $0.chaptersState == .listed }
    #expect(model.chapterRowCount == 80)
  }

  // MARK: - SORT

  @Test func sortChangesTheOrderAndTheLibraryKeepsItForTheBook() async throws {
    let bench = ModelBench()
    let model = bench.model
    try await bench.untilListed()
    try await bench.openListed(ModelBench.verne)
    #expect(model.openBook?.isSortOn == false)

    model.toggleSort()

    #expect(model.openBook?.isSortOn == true)
    try await bench.until("by file name") { _ in
      Array(bench.chapterTitles.prefix(11)) == fileNameHead
    }
    #expect(model.chapterRow(at: 3)?.number == 4)
    #expect(try await bench.library.books().first { $0.id == verne }?.chapterOrder == .fileName)

    model.back()
    try await bench.openListed(ModelBench.verne)
    #expect(model.openBook?.isSortOn == true)
    #expect(Array(bench.chapterTitles.prefix(11)) == fileNameHead)

    model.toggleSort()
    try await bench.until("the order of the source") { _ in
      Array(bench.chapterTitles.prefix(11)) == sourceHead
    }
    #expect(model.openBook?.isSortOn == false)
    #expect(bench.source.count(of: "tracks") == 1)
  }

  /// Two taps on SORT, one after the other: the last one decides, whatever answer comes first.
  @Test func twoTapsOnSortLeaveTheOrderOfTheSource() async throws {
    let bench = ModelBench()
    let model = bench.model
    try await bench.untilListed()
    try await bench.openListed(ModelBench.verne)

    model.toggleSort()
    model.toggleSort()
    try await bench.untilAnswered(3, for: verne)

    #expect(model.openBook?.isSortOn == false)
    #expect(Array(bench.chapterTitles.prefix(11)) == sourceHead)
    #expect(try await bench.library.books().first { $0.id == verne }?.chapterOrder == .source)
  }

  /// SORT in Failed sets the order and asks nothing. "Try again" then gives it.
  @Test func sortInFailedSetsTheOrderForTryAgain() async throws {
    let bench = ModelBench()
    let model = bench.model
    try await bench.untilListed()
    bench.fake.failNext(.tracks, with: .network)
    model.tapBook(verne)
    try await bench.until("failed") { $0.chaptersState == .failed(.source(.network)) }

    model.toggleSort()

    #expect(model.openBook?.isSortOn == true)
    #expect(model.chaptersState == .failed(.source(.network)))
    model.tryAgain()
    try await bench.until("listed") { $0.chaptersState == .listed }
    #expect(Array(bench.chapterTitles.prefix(11)) == fileNameHead)
    #expect(bench.source.count(of: "tracks") == 2)
  }

  // MARK: - BACK

  @Test func backReturnsToTheSameRowsTheSamePlaceAndTheSameSearch() async throws {
    let bench = ModelBench()
    let model = bench.model
    try await bench.untilListed()
    model.search("the")
    let rows = bench.titles
    #expect(rows.count > 4)
    model.listScrolled(toRow: 3)
    let key = try #require(model.bookRow(at: 4)?.id)
    model.tapBook(key)
    try await bench.until("listed") { $0.chaptersState == .listed }
    #expect(model.chapterRowCount > 0)

    model.back()

    #expect(model.openBook == nil)
    #expect(model.chapterRowCount == 0)
    #expect(model.searchText == "the")
    #expect(model.booksState == .found)
    #expect(bench.titles == rows)
    #expect(model.place.row == 3)
    #expect(model.place.kind == .top)
    #expect(model.heading == "Books")
    #expect(model.box == .search(prompt: "Search"))
  }

  /// The books are Alpha, Beta and Gamma, and Beta is the top row. The user opens Gamma, and the
  /// facts make Gamma the newest book, so the books are Gamma, Alpha, Beta. BACK returns to Beta
  /// at the top: the same book, at its new row.
  @Test func backReturnsToTheSameTopBookWhenTheOrderChanges() async throws {
    let bench = ModelBench(catalog: ModelBench.catalog(["Alpha", "Beta", "Gamma"]))
    let model = bench.model
    try await bench.untilListed()
    model.listScrolled(toRow: 1)
    try await bench.openListed("b3")

    bench.give(
      ListeningFacts(
        inPlayer: nil,
        books: [
          ModelBench.key("b3"): .init(
            share: 0.5, lastListened: ModelBench.added.addingTimeInterval(60))
        ]))
    try await bench.until("Gamma first") { _ in bench.titles == ["Gamma", "Alpha", "Beta"] }
    model.back()

    #expect(model.place.row == 2)
    #expect(model.place.kind == .top)
    #expect(model.bookRow(at: model.place.row)?.title == "Beta")
  }

  /// The books are A, B and C, and C is the top row. The user removes C, opens B and goes back
  /// with no new report of the top row. The place is the last row that is left.
  @Test func backStaysInsideTheRowsAfterTheTopBookWasRemoved() async throws {
    let bench = ModelBench(catalog: ModelBench.catalog(["A", "B", "C"]))
    let model = bench.model
    try await bench.untilListed()
    model.listScrolled(toRow: 2)
    model.askToRemove(ModelBench.key("b3"))
    model.confirmRemoval()
    try await bench.until("two rows") { $0.bookRowCount == 2 }
    try await bench.openListed("b2")

    model.back()

    #expect(model.place.row == 1)
    #expect(model.place.kind == .top)
    #expect(model.bookRow(at: model.place.row)?.title == "B")
  }

  /// The books are A to E, and D is the top row. While the chapters of E are open, A, B and D
  /// leave the library. BACK gives a row of the books that are left: the last one.
  @Test func backStaysInsideTheRowsAfterTheTopBookAndTheBooksBeforeItLeft() async throws {
    let bench = ModelBench(catalog: ModelBench.catalog(["A", "B", "C", "D", "E"]))
    let model = bench.model
    try await bench.untilListed()
    model.listScrolled(toRow: 3)
    try await bench.openListed("b5")
    for id in ["b1", "b2", "b4"] {
      await bench.library.remove(ModelBench.key(id))
    }
    try await bench.until("C and E") { _ in bench.titles == ["C", "E"] }

    model.back()

    #expect(model.place.row == 1)
    #expect(model.bookRow(at: model.place.row)?.title == "E")
  }

  /// Each book leaves the library while the chapters are open. BACK gives the first place, row 0,
  /// as for a list with no row at the start and after a search with no row.
  @Test func backToAListWithNoBookStandsAtTheFirstPlace() async throws {
    let bench = ModelBench(catalog: ModelBench.catalog(["A", "B"]))
    let model = bench.model
    try await bench.untilListed()
    model.listScrolled(toRow: 1)
    try await bench.openListed("b1")
    for id in ["b1", "b2"] {
      await bench.library.remove(ModelBench.key(id))
    }
    try await bench.until("no book") { $0.bookRowCount == 0 }

    model.back()

    #expect(model.booksState == .none)
    #expect(model.place.row == 0)
    #expect(model.place.kind == .top)
  }

  // MARK: - A late answer

  /// The user opens book A, goes back and opens book B, and then the answer for A comes. It
  /// changes nothing.
  @Test func aLateAnswerForAnotherBookChangesNothing() async throws {
    let bench = ModelBench()
    let model = bench.model
    try await bench.untilListed()
    try await bench.openListed("treasure-island")
    model.back()
    bench.fake.closeGate(for: .tracks)
    model.tapBook(verne)
    try await bench.fake.waitUntilWaiting(1, for: .tracks)
    model.back()
    try await bench.openListed("treasure-island")
    try await bench.untilAnswered(2, for: treasure)
    let rows = bench.chapterTitles
    #expect(rows.count == 34)

    bench.fake.openGate(for: .tracks)
    try await bench.untilAnswered(1, for: verne)

    #expect(model.openBook?.key == treasure)
    #expect(model.chaptersState == .listed)
    #expect(bench.chapterTitles == rows)
  }

  /// The answer for a book comes after BACK: the books stay, and nothing moves the list.
  @Test func anAnswerAfterBackChangesNothing() async throws {
    let facts = ListeningFacts(
      inPlayer: .init(
        collection: verne, track: ModelBench.trackKey(ModelBench.verne, "chapter-30")),
      books: [:])
    let bench = ModelBench(facts: facts, gate: .tracks)
    let model = bench.model
    try await bench.untilListed()
    model.tapBook(verne)
    try await bench.fake.waitUntilWaiting(1, for: .tracks)
    model.back()
    let place = model.place
    let chaptersState = model.chaptersState

    bench.fake.openGate(for: .tracks)
    try await bench.untilAnswered(1, for: verne)

    #expect(model.openBook == nil)
    #expect(model.chapterRowCount == 0)
    #expect(model.markedChapterRow == nil)
    #expect(model.place == place)
    #expect(model.chaptersState == chaptersState)
    #expect(model.booksState == .listed)
  }

  /// The source gave the chapters after BACK. The next time the book opens, its rows come at
  /// once ("The first time"), and the source is not asked again.
  @Test func afterAnAnswerThatCameAfterBackTheRowsComeAtOnce() async throws {
    let bench = ModelBench(gate: .tracks)
    let model = bench.model
    try await bench.untilListed()
    model.tapBook(verne)
    try await bench.fake.waitUntilWaiting(1, for: .tracks)
    model.back()
    bench.fake.openGate(for: .tracks)
    try await bench.untilAnswered(1, for: verne)

    model.tapBook(verne)

    #expect(model.chaptersState == .listed)
    #expect(model.chapterRowCount == 80)
    #expect(Array(bench.chapterTitles.prefix(11)) == sourceHead)
    try await bench.untilAnswered(2, for: verne)
    #expect(model.chapterRowCount == 80)
    #expect(bench.source.count(of: "tracks") == 1)
  }

  // MARK: - The first time

  /// The library asks the source the first time a book opens. The next time the rows come at
  /// once, and the source is not asked again.
  @Test func theFirstTimeAsksTheSourceAndThenTheRowsComeAtOnce() async throws {
    let bench = ModelBench()
    let model = bench.model
    try await bench.untilListed()
    try await bench.openListed(ModelBench.verne)
    #expect(bench.source.count(of: "tracks") == 1)
    model.back()

    model.tapBook(verne)

    #expect(model.chaptersState == .listed)
    #expect(model.chapterRowCount == 80)
    #expect(Array(bench.chapterTitles.prefix(11)) == sourceHead)
    try await bench.untilAnswered(2, for: verne)
    #expect(model.chapterRowCount == 80)
    #expect(bench.source.count(of: "tracks") == 1)
  }

  /// SORT, then BACK before the answer: the book opens again in the order of SORT, never for a
  /// moment in the order before it.
  @Test func aBookOpensAgainInTheOrderOfSort() async throws {
    let bench = ModelBench()
    let model = bench.model
    try await bench.untilListed()
    try await bench.openListed(ModelBench.verne)

    model.toggleSort()
    model.back()
    model.tapBook(verne)

    #expect(model.openBook?.isSortOn == true)
    #expect(
      model.chaptersState == .loading || Array(bench.chapterTitles.prefix(11)) == fileNameHead)
    try await bench.until("listed") { $0.chaptersState == .listed }
    #expect(Array(bench.chapterTitles.prefix(11)) == fileNameHead)
  }

  /// SORT and BACK while the source waits, so the two answers come late. The model keeps the
  /// answer of SORT, whichever answer comes first: the book opens again at once, by file name.
  /// Answers that wait at one gate come back in any order, so the test runs the steps ten times.
  @Test func ofTwoLateAnswersTheModelKeepsTheOneAfterSort() async throws {
    for _ in 0..<10 {
      let bench = try await lateAnswersAfterSortAndBack()
      let model = bench.model

      model.tapBook(verne)

      #expect(model.openBook?.isSortOn == true)
      #expect(model.chaptersState == .listed)
      #expect(Array(bench.chapterTitles.prefix(11)) == fileNameHead)
    }
  }

  /// After the late answers of SORT and BACK, the book opens, SORT goes off, BACK, and the book
  /// opens again. The rows never show in an order that is not the order of SORT, not even for a
  /// moment. The test runs the steps ten times, as the one above.
  @Test func aLateAnswerFromBeforeSortNeverShowsInTheWrongOrder() async throws {
    for _ in 0..<10 {
      let bench = try await lateAnswersAfterSortAndBack()
      let model = bench.model

      model.tapBook(verne)
      #expect(model.openBook?.isSortOn == true)
      #expect(
        model.chaptersState == .loading || Array(bench.chapterTitles.prefix(11)) == fileNameHead)
      model.toggleSort()
      model.back()
      model.tapBook(verne)

      #expect(model.openBook?.isSortOn == false)
      #expect(
        model.chaptersState == .loading || Array(bench.chapterTitles.prefix(11)) == sourceHead)
      try await bench.until("listed") { $0.chaptersState == .listed }
      #expect(Array(bench.chapterTitles.prefix(11)) == sourceHead)
    }
  }

  /// The book of 80 chapters opens while the source waits. SORT and BACK come before the source
  /// answers. Then the source answers both questions, and the model handles both answers.
  private func lateAnswersAfterSortAndBack() async throws -> ModelBench {
    let bench = ModelBench(gate: .tracks)
    let model = bench.model
    try await bench.untilListed()
    model.tapBook(verne)
    try await bench.fake.waitUntilWaiting(1, for: .tracks)
    model.toggleSort()
    model.back()
    bench.fake.openGate(for: .tracks)
    try await bench.untilAnswered(2, for: verne)
    #expect(model.openBook == nil)
    return bench
  }

  // MARK: - A tap on a chapter

  @Test func aTapOnAChapterGoesToTheAppTargetWithTheBookAndTheChapter() async throws {
    let bench = ModelBench()
    let model = bench.model
    try await bench.untilListed()
    try await bench.openListed(ModelBench.verne)
    let chapter = ModelBench.trackKey(ModelBench.verne, "chapter-03")

    model.tapChapter(chapter)
    model.tapChapter(ModelBench.trackKey("dracula", "chapter-03"))

    #expect(bench.record.taps == [ModelBench.Tap(book: verne, track: chapter)])
    #expect(model.openBook?.key == verne)
  }

  // MARK: - The place of the marked row

  /// When the book in the player opens, the list stands so that the marked row is on the screen.
  @Test func whenTheBookInThePlayerOpensTheListStandsAtTheMarkedRow() async throws {
    let facts = ListeningFacts(
      inPlayer: .init(
        collection: verne, track: ModelBench.trackKey(ModelBench.verne, "chapter-30")),
      books: [:])
    let bench = ModelBench(facts: facts)
    let model = bench.model
    try await bench.untilListed()
    let before = model.place.serial

    try await bench.openListed(ModelBench.verne)

    #expect(model.markedChapterRow == 29)
    #expect(model.place.row == 29)
    #expect(model.place.kind == .onScreen)
    #expect(model.place.serial > before)
  }

  /// Another book opens at its first row.
  @Test func anotherBookOpensAtItsFirstRow() async throws {
    let facts = ListeningFacts(
      inPlayer: .init(
        collection: verne, track: ModelBench.trackKey(ModelBench.verne, "chapter-30")),
      books: [:])
    let bench = ModelBench(facts: facts)
    let model = bench.model
    try await bench.untilListed()
    model.listScrolled(toRow: 5)

    try await bench.openListed("treasure-island")

    #expect(model.markedChapterRow == nil)
    #expect(model.place.row == 0)
    #expect(model.place.kind == .top)
  }
}
