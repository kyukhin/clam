import Foundation
import SourceAPI
import SourceFake
import Testing

@testable import LibraryCore

/// The chapters of a book: when the library asks the source, and their order. Spec E-07, C5;
/// ticket #176, AC6. The gate of the fake source holds a listing while a second call comes.
@Suite(.timeLimit(.minutes(1))) struct LibraryChapterTests {
  typealias Support = LibraryTestSupport

  /// A book of ten chapters whose source order has chapter 5 before chapter 4 and chapter 10
  /// before chapter 9, as the test book of 80 chapters has. The file name of a chapter is its
  /// number.
  static let tenChapters = FakeCatalog.Book(
    id: "ten", title: "Ten",
    tracks: [1, 2, 3, 5, 4, 6, 7, 8, 10, 9].map {
      Support.track("c\($0)", title: "Chapter \($0)", fileName: "\($0).mp3")
    })

  /// A book whose file names differ in case and in the width of a number, with a chapter that has
  /// no file name and two chapters with the same name.
  static let mixed = FakeCatalog.Book(
    id: "mixed", title: "Mixed",
    tracks: [
      Support.track("ten", title: "Ten", fileName: "10 - Ten.mp3"),
      Support.track("two", title: "Two", fileName: "2 - two.mp3"),
      Support.track("one", title: "1 - One", fileName: nil),
      Support.track("two-again", title: "Two again", fileName: "2 - TWO.mp3"),
      Support.track("eleven", title: "Eleven", fileName: "11 - eleven.MP3"),
    ])

  private struct Setup {
    let source = CountingSource(
      Support.fake(
        "fake", FakeCatalog(books: Support.firstCatalog.books + [tenChapters, mixed])))
    let log = JoinLog()
    let library: Library

    init() {
      library = Library(sources: [source], clock: { Support.start }, onJoin: log.report)
    }

    /// The library after its first read.
    func read() async throws -> Library {
      _ = try await library.books()
      return library
    }
  }

  private func titles(_ chapters: [MediaTrack]) -> [String] {
    chapters.map(\.title)
  }

  // MARK: - When the library asks

  @Test func theFirstCallAsksTheSourceAndALaterCallDoesNot() async throws {
    let setup = Setup()
    let library = try await setup.read()

    let first = try await library.chapters(of: Support.key("alpha"))
    let later = try await library.chapters(of: Support.key("alpha"))

    #expect(titles(first) == ["one", "two"])
    #expect(first.map(\.key.rawValue) == ["fake:alpha/one", "fake:alpha/two"])
    #expect(later == first)
    #expect(setup.source.count(of: "tracks") == 1)
  }

  @Test func eachBookIsAskedForItself() async throws {
    let setup = Setup()
    let library = try await setup.read()

    let alpha = try await library.chapters(of: Support.key("alpha"))
    let beta = try await library.chapters(of: Support.key("beta"))
    _ = try await library.chapters(of: Support.key("alpha"))

    #expect(alpha.map(\.key.rawValue) == ["fake:alpha/one", "fake:alpha/two"])
    #expect(beta.map(\.key.rawValue) == ["fake:beta/one"])
    #expect(setup.source.count(of: "tracks") == 2)
  }

  /// The second call comes while the first waits for the source. It joins that listing, so the
  /// source is asked one time.
  @Test func twoCallsAtTheSameTimeAskTheSourceOneTime() async throws {
    let setup = Setup()
    let library = try await setup.read()
    setup.source.base.closeGate(for: .tracks)
    let firstCall = Task { try await library.chapters(of: Support.key("alpha")) }
    try await setup.source.base.waitUntilWaiting(1, for: .tracks)

    let secondCall = Task { try await library.chapters(of: Support.key("alpha")) }
    let second = try await Support.secondCall(of: setup.log, or: setup.source.base, at: .tracks)
    setup.source.base.openGate(for: .tracks)
    let firstChapters = try await firstCall.value
    let secondChapters = try await secondCall.value

    #expect(second == .joined)
    #expect(titles(firstChapters) == ["one", "two"])
    #expect(secondChapters == firstChapters)
    #expect(setup.source.count(of: "tracks") == 1)
    _ = try await library.chapters(of: Support.key("alpha"))
    #expect(setup.source.count(of: "tracks") == 1)
  }

  @Test(arguments: [SourceError.network, .notFound, .rateLimited(retryAfter: .seconds(5))])
  func aFailedListingFailsTheCallAndTheNextCallAsksAgain(error: SourceError) async throws {
    let setup = Setup()
    let library = try await setup.read()
    setup.source.base.failNext(.tracks, with: error)

    await #expect(throws: LibraryFailure.source(error)) {
      try await library.chapters(of: Support.key("alpha"))
    }
    let chapters = try await library.chapters(of: Support.key("alpha"))

    #expect(titles(chapters) == ["one", "two"])
    #expect(setup.source.count(of: "tracks") == 2)
  }

  @Test func twoCallsAtTheSameTimeFailTogetherAndTheNextCallAsksAgain() async throws {
    let setup = Setup()
    let library = try await setup.read()
    setup.source.base.closeGate(for: .tracks)
    setup.source.base.failNext(.tracks, with: .network)
    let firstCall = Task { try await library.chapters(of: Support.key("alpha")) }
    try await setup.source.base.waitUntilWaiting(1, for: .tracks)
    let secondCall = Task { try await library.chapters(of: Support.key("alpha")) }
    let second = try await Support.secondCall(of: setup.log, or: setup.source.base, at: .tracks)

    setup.source.base.openGate(for: .tracks)

    #expect(second == .joined)
    await #expect(throws: LibraryFailure.source(.network)) { try await firstCall.value }
    await #expect(throws: LibraryFailure.source(.network)) { try await secondCall.value }
    #expect(setup.source.count(of: "tracks") == 1)
    #expect(try await titles(library.chapters(of: Support.key("alpha"))) == ["one", "two"])
    #expect(setup.source.count(of: "tracks") == 2)
  }

  @Test func aBookTheLibraryDoesNotHoldFailsWithNotFoundAndAsksNoSource() async throws {
    let setup = Setup()

    await #expect(throws: LibraryFailure.source(.notFound)) {
      try await setup.library.chapters(of: Support.key("alpha"))
    }
    let library = try await setup.read()
    await #expect(throws: LibraryFailure.source(.notFound)) {
      try await library.chapters(of: Support.key("nowhere"))
    }

    #expect(setup.source.count(of: "tracks") == 0)
  }

  @Test func aRemovedBookKeepsNoChapters() async throws {
    let setup = Setup()
    let library = try await setup.read()
    _ = try await library.chapters(of: Support.key("alpha"))

    await library.remove(Support.key("alpha"))

    await #expect(throws: LibraryFailure.source(.notFound)) {
      try await library.chapters(of: Support.key("alpha"))
    }
    #expect(setup.source.count(of: "tracks") == 1)
  }

  /// The book goes while its chapters load: the call gives them, and the library keeps none.
  @Test func aBookRemovedWhileItsChaptersLoadKeepsNone() async throws {
    let setup = Setup()
    let library = try await setup.read()
    setup.source.base.closeGate(for: .tracks)
    let call = Task { try await library.chapters(of: Support.key("alpha")) }
    try await setup.source.base.waitUntilWaiting(1, for: .tracks)

    await library.remove(Support.key("alpha"))
    setup.source.base.openGate(for: .tracks)

    #expect(try await titles(call.value) == ["one", "two"])
    await #expect(throws: LibraryFailure.source(.notFound)) {
      try await library.chapters(of: Support.key("alpha"))
    }
  }

  // MARK: - The order

  @Test func theChaptersStandInTheOrderOfTheSource() async throws {
    let library = try await Setup().read()

    let chapters = try await library.chapters(of: Support.key("ten"))

    #expect(chapters.map(\.fileName) == [1, 2, 3, 5, 4, 6, 7, 8, 10, 9].map { "\($0).mp3" })
  }

  /// SORT changes the rows 4, 5, 9 and 10, and a number compares by its value: `2.mp3` is before
  /// `10.mp3`. The source is not asked again.
  @Test func byFileNameANumberComparesByItsValue() async throws {
    let setup = Setup()
    let library = try await setup.read()
    _ = try await library.chapters(of: Support.key("ten"))

    await library.setChapterOrder(.fileName, for: Support.key("ten"))
    let sorted = try await library.chapters(of: Support.key("ten"))

    #expect(sorted.map(\.fileName) == (1...10).map { "\($0).mp3" })
    #expect(setup.source.count(of: "tracks") == 1)
  }

  /// Capital and small letters are the same, a chapter with no file name takes its title, and
  /// chapters with the same name keep the order of the source.
  @Test func byFileNameTheCaseIsTheSameAndATitleStandsInForNoFileName() async throws {
    let library = try await Setup().read()
    await library.setChapterOrder(.fileName, for: Support.key("mixed"))

    let sorted = try await library.chapters(of: Support.key("mixed"))

    #expect(titles(sorted) == ["1 - One", "Two", "Two again", "Ten", "Eleven"])
  }

  @Test func theOrderReturnsToTheSourceWhenTheSwitchIsOff() async throws {
    let library = try await Setup().read()
    await library.setChapterOrder(.fileName, for: Support.key("ten"))
    _ = try await library.chapters(of: Support.key("ten"))

    await library.setChapterOrder(.source, for: Support.key("ten"))

    let chapters = try await library.chapters(of: Support.key("ten"))
    #expect(chapters.map(\.fileName) == [1, 2, 3, 5, 4, 6, 7, 8, 10, 9].map { "\($0).mp3" })
  }

  @Test func theLibraryKeepsTheChoiceForEachBook() async throws {
    let library = try await Setup().read()

    await library.setChapterOrder(.fileName, for: Support.key("ten"))

    let books = try await library.books()
    #expect(books.map(\.chapterOrder) == [.source, .source, .fileName, .source])
    let ten = try await library.chapters(of: Support.key("ten"))
    let mixed = try await library.chapters(of: Support.key("mixed"))
    #expect(ten.map(\.fileName) == (1...10).map { "\($0).mp3" })
    #expect(titles(mixed) == ["Ten", "Two", "1 - One", "Two again", "Eleven"])
  }

  /// A call that waits for the source gives the chapters in the order that the book has when
  /// they come.
  @Test func aSwitchWhileTheChaptersLoadGivesTheNewOrder() async throws {
    let setup = Setup()
    let library = try await setup.read()
    setup.source.base.closeGate(for: .tracks)
    let call = Task { try await library.chapters(of: Support.key("ten")) }
    try await setup.source.base.waitUntilWaiting(1, for: .tracks)

    await library.setChapterOrder(.fileName, for: Support.key("ten"))
    setup.source.base.openGate(for: .tracks)

    #expect(try await call.value.map(\.fileName) == (1...10).map { "\($0).mp3" })
  }

  @Test func anOrderSwitchOfABookTheLibraryDoesNotHoldChangesNothing() async throws {
    let library = try await Setup().read()

    await library.setChapterOrder(.fileName, for: Support.key("nowhere"))

    let books = try await library.books()
    #expect(books.allSatisfy { $0.chapterOrder == .source })
  }
}
