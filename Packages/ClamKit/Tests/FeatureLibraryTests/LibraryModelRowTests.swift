import Foundation
import LibraryCore
import SourceAPI
import SourceFake
import Testing

@testable import FeatureLibrary

/// The rows of the model for facts that the test gives: the percent of a book by "Progress", its
/// place by the last listening, the mark of the book and of the chapter in the player, and the
/// number and the duration of a chapter (spec E-07, C7).
@MainActor
@Suite(.timeLimit(.minutes(1))) struct LibraryModelRowTests {
  private let verne = ModelBench.key(ModelBench.verne)
  private let start = Date(timeIntervalSince1970: 1_800_000_000)

  private func fact(_ share: Double, minutes: Double = 0) -> ListeningFacts.BookFact {
    ListeningFacts.BookFact(share: share, lastListened: start.addingTimeInterval(minutes * 60))
  }

  // MARK: - Progress

  /// Whole percent, down. A share over 0 is 1 percent at least, and only the share 1 is 100.
  @Test(arguments: [
    (0.0, 0), (0.000_1, 1), (0.01, 1), (0.019_9, 1), (0.29, 29), (0.375, 37), (0.57, 57),
    (0.999_9, 99), (1.0, 100), (-0.5, 0), (1.5, 100), (Double.nan, 0),
  ])
  func theShareIsWholePercentDown(share: Double, percent: Int) {
    #expect(LibraryFigures.percent(of: share) == percent)
  }

  /// The rows give the percent of each book from the facts, and 0 for a book with no fact.
  @Test func aBookRowHasItsPercentByProgress() async throws {
    let facts = ListeningFacts(
      inPlayer: nil,
      books: [
        ModelBench.key("b1"): fact(0.375), ModelBench.key("b2"): fact(1),
        ModelBench.key("b3"): fact(0.001),
      ])
    let bench = ModelBench(
      catalog: ModelBench.catalog(["One", "Two", "Three", "Four"]), facts: facts)
    try await bench.until("the facts") { $0.bookRows.contains { $0.percent == 100 } }

    let rows = bench.model.bookRows
    let byTitle = Dictionary(uniqueKeysWithValues: rows.map { ($0.title, $0) })
    #expect(byTitle["One"]?.percent == 37)
    #expect(byTitle["One"]?.end == "37%")
    #expect(byTitle["Two"]?.end == "100%")
    #expect(byTitle["Three"]?.end == "1%")
    #expect(byTitle["Four"]?.end == "0%")
    #expect(byTitle["One"]?.chapters == "1 chapter")
    #expect(byTitle["One"]?.label == "One, 1 chapter, 37 percent")
  }

  /// Until E-08 the facts are `none`: each book has 0 percent, and no row is marked.
  @Test func withNoFactEachBookHasZeroPercentAndNoMark() async throws {
    let bench = ModelBench()
    try await bench.untilListed()

    let rows = bench.model.bookRows
    #expect(rows.allSatisfy { $0.percent == 0 && $0.end == "0%" && !$0.isInPlayer })
    #expect(bench.model.markedBookRow == nil)
    #expect(rows.first { $0.id == verne }?.chapters == "80 chapters")
    #expect(
      rows.first { $0.id == verne }?.label
        == "Jules Verne - Twenty Thousand Leagues Under the Sea, 80 chapters, 0 percent")
  }

  // MARK: - The last listening

  /// The books of the test library came at a fixed time before each listening date of these
  /// tests, so the order of the rows does not depend on the date of the machine.
  @Test func theBooksOfTheTestLibraryCameAtAFixedTimeBeforeEachListening() async throws {
    let bench = ModelBench()
    try await bench.untilListed()

    let books = try await bench.library.books()

    #expect(books.allSatisfy { $0.addedAt == ModelBench.added })
    #expect(ModelBench.added < start)
  }

  /// The book with the latest listening is first. A book with no listening has the time when it
  /// came, and books with the same time keep the order in which they came.
  @Test func theBooksStandByTheirLastListening() async throws {
    let bench = ModelBench(catalog: ModelBench.catalog(["One", "Two", "Three", "Four", "Five"]))
    try await bench.untilListed()
    #expect(bench.titles == ["One", "Two", "Three", "Four", "Five"])
    let added = try #require(try await bench.library.books().first?.addedAt)

    bench.give(
      ListeningFacts(
        inPlayer: nil,
        books: [
          ModelBench.key("b4"): .init(share: 0.5, lastListened: added.addingTimeInterval(120)),
          ModelBench.key("b2"): .init(share: 0.5, lastListened: added.addingTimeInterval(60)),
          ModelBench.key("b5"): .init(share: 0.5, lastListened: added.addingTimeInterval(-60)),
        ]))
    try await bench.until("the new order") { _ in bench.titles.first == "Four" }

    #expect(bench.titles == ["Four", "Two", "One", "Three", "Five"])
  }

  // MARK: - The marks

  @Test func theRowOfTheBookInThePlayerIsMarked() async throws {
    let bench = ModelBench()
    try await bench.untilListed()

    bench.give(
      ListeningFacts(
        inPlayer: .init(
          collection: verne, track: ModelBench.trackKey(ModelBench.verne, "chapter-03")),
        books: [verne: fact(0.375, minutes: 1)]))
    try await bench.until("the mark") { $0.markedBookRow != nil }

    let marked = try #require(bench.model.markedBookRow)
    #expect(marked == 0)
    let row = try #require(bench.model.bookRow(at: marked))
    #expect(row.id == verne)
    #expect(row.isInPlayer)
    #expect(
      row.label
        == "Jules Verne - Twenty Thousand Leagues Under the Sea, 80 chapters, 37 percent, in the player"
    )
    #expect(bench.model.bookRows.count(where: \.isInPlayer) == 1)
  }

  @Test func theRowOfTheChapterInThePlayerIsMarked() async throws {
    let facts = ListeningFacts(
      inPlayer: .init(
        collection: verne, track: ModelBench.trackKey(ModelBench.verne, "chapter-04")),
      books: [:])
    let bench = ModelBench(facts: facts)
    let model = bench.model
    try await bench.untilListed()
    try await bench.openListed(ModelBench.verne)

    #expect(model.markedChapterRow == 4)
    let row = try #require(model.chapterRow(at: 4))
    #expect(row.isInPlayer)
    #expect(row.title == "Chapter 04. Ned Land")
    #expect(row.label == "5, Chapter 04. Ned Land, 26 minutes 2 seconds, in the player")
    #expect(model.chapterRows.count(where: \.isInPlayer) == 1)

    model.toggleSort()
    try await bench.until("the mark moves with the row") { $0.markedChapterRow == 3 }
    #expect(model.chapterRow(at: 3)?.title == "Chapter 04. Ned Land")

    bench.give(.none)
    try await bench.until("no mark") { $0.markedChapterRow == nil }
    #expect(model.chapterRows.allSatisfy { !$0.isInPlayer })
  }

  /// A source may give the same track key in two books (ID-2 does not forbid it). The chapter
  /// with that key in the other book is not marked; the one in the book in the player is.
  @Test func theChapterWithTheSameKeyInAnotherBookIsNotMarked() async throws {
    let shared = CountingSource.sharedKey("chapter-01")
    let facts = ListeningFacts(inPlayer: .init(collection: verne, track: shared), books: [:])
    let bench = ModelBench(facts: facts, sharedTrackKeys: true)
    let model = bench.model
    try await bench.untilListed()

    try await bench.openListed("treasure-island")

    #expect(model.chapterRow(at: 0)?.id == shared)
    #expect(model.markedChapterRow == nil)
    #expect(model.chapterRows.allSatisfy { !$0.isInPlayer })
    model.back()
    try await bench.openListed(ModelBench.verne)
    #expect(model.chapterRow(at: 0)?.id == shared)
    #expect(model.markedChapterRow == 0)
  }

  // MARK: - The number and the duration

  /// The number is the place of the row in the order on the screen, from 1. The duration is in
  /// whole seconds, down: the chapters of the fake source are a part of a second longer.
  @Test func aChapterRowHasItsNumberAndItsDuration() async throws {
    let bench = ModelBench()
    let model = bench.model
    try await bench.untilListed()
    try await bench.openListed(ModelBench.verne)

    let first = try #require(model.chapterRow(at: 0))
    #expect(first.number == 1)
    #expect(first.numberText == "1.")
    #expect(first.title == "Chapter 01. A Shifting Reef")
    #expect(first.duration == "21:07")
    #expect(first.label == "1, Chapter 01. A Shifting Reef, 21 minutes 7 seconds")
    let fourth = try #require(model.chapterRow(at: 3))
    #expect(fourth.number == 4)
    #expect(fourth.title == "Chapter 05. At a Venture")
    #expect(fourth.duration == "24:31")
    #expect(model.chapterRows.map(\.number) == Array(1...80))
    #expect(model.chapterRow(at: 80) == nil)

    model.toggleSort()
    try await bench.until("by file name") { $0.chapterRow(at: 3)?.title == "Chapter 04. Ned Land" }
    #expect(model.chapterRow(at: 3)?.number == 4)
    #expect(model.chapterRow(at: 3)?.numberText == "4.")
  }

  @Test func aChapterOfTwelveHoursHasHours() async throws {
    let bench = ModelBench()
    try await bench.untilListed()

    try await bench.openListed(ModelBench.twelveHours)

    let row = try #require(bench.model.chapterRow(at: 0))
    #expect(bench.model.chapterRowCount == 1)
    #expect(row.duration == "12:00:00")
    #expect(row.label == "1, Twelve hours in one file, 12 hours 0 minutes 0 seconds")
  }

  /// A chapter with no duration from the source has no end text, and a duration is in whole
  /// seconds, down.
  @Test func aChapterWithNoDurationHasNoEndText() {
    let track = MediaTrack(
      key: TrackKey(rawValue: "k"), ref: TrackRef(rawValue: "r"),
      revision: TrackRevision(rawValue: "1"), title: "No length", fileName: nil, mimeType: nil,
      byteSize: nil, duration: nil)

    let row = ChapterRow(track, number: 7, isInPlayer: false)

    #expect(row.duration == nil)
    #expect(row.label == "7, No length")
    #expect(row.numberText == "7.")
  }

  @Test(arguments: [
    (Duration.milliseconds(59_999), 59), (.seconds(303), 303), (.milliseconds(1_267_900), 1_267),
    (.zero, 0), (.seconds(-3), 0),
  ])
  func aDurationIsInWholeSecondsDown(duration: Duration, seconds: Int) {
    #expect(LibraryFigures.wholeSeconds(of: duration) == seconds)
  }
}

extension LibraryModel {
  /// Each row of the books, in order.
  var bookRows: [BookRow] {
    (0..<bookRowCount).compactMap { bookRow(at: $0) }
  }

  /// Each row of the chapters, in order.
  var chapterRows: [ChapterRow] {
    (0..<chapterRowCount).compactMap { chapterRow(at: $0) }
  }
}
