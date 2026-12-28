import Foundation
import SourceAPI
import SourceFake
import Testing

@testable import LibraryCore

/// The read of the books from two fake sources, the removal and the stream of changes. Spec E-07,
/// C3; ticket #176, AC2 and AC3. The gate of the fake source holds a listing while a second read
/// comes.
@Suite(.timeLimit(.minutes(1))) struct LibraryReadTests {
  typealias Support = LibraryTestSupport

  /// Two counting sources over the two catalogs, and a library over them in this order.
  private struct Setup {
    let first = CountingSource(Support.fake("first", Support.firstCatalog))
    let second = CountingSource(Support.fake("second", Support.secondCatalog))
    let clock = TestClock()
    let log = JoinLog()
    let library: Library

    init() {
      let clock = clock
      library = Library(sources: [first, second], clock: { clock.now() }, onJoin: log.report)
    }
  }

  // MARK: - The first read

  @Test func theFirstReadTakesEachCollectionOfTwoSourcesInTheirOrder() async throws {
    let setup = Setup()

    let books = try await setup.library.books()

    #expect(titles(books) == ["Alpha", "Beta", "Gamma"])
    #expect(books.map(\.id) == [Support.key("alpha"), Support.key("beta"), Support.key("gamma")])
    #expect(books.map(\.source.rawValue) == ["first", "first", "second"])
    #expect(books.map(\.collection.trackCount) == [2, 1, 1])
    #expect(books.allSatisfy { $0.chapterOrder == .source })
    #expect(books.allSatisfy { $0.addedAt == Support.start })
    #expect(setup.first.count(of: "collections") == 1)
    #expect(setup.second.count(of: "collections") == 1)
  }

  @Test func aLaterReadAsksNoSourceAndKeepsTheTimeOfTheFirst() async throws {
    let setup = Setup()
    let first = try await setup.library.books()
    setup.clock.set(Support.start.addingTimeInterval(3_600))

    let later = try await setup.library.books()

    #expect(later == first)
    #expect(later.allSatisfy { $0.addedAt == Support.start })
    #expect(setup.first.count(of: "collections") == 1)
    #expect(setup.second.count(of: "collections") == 1)
  }

  /// The second read comes while the first waits for the first source. It joins that read: each
  /// source is asked one time, and both reads give the same books, with the time when the
  /// listing ended.
  @Test func twoReadsAtTheSameTimeAskEachSourceOneTime() async throws {
    let setup = Setup()
    setup.first.base.closeGate(for: .collections)
    let library = setup.library
    let firstRead = Task { try await library.books() }
    try await setup.first.base.waitUntilWaiting(1, for: .collections)

    let secondRead = Task { try await library.books() }
    let second = try await Support.secondCall(
      of: setup.log, or: setup.first.base, at: .collections)
    setup.clock.set(Support.start.addingTimeInterval(60))
    setup.first.base.openGate(for: .collections)
    let firstBooks = try await firstRead.value
    let secondBooks = try await secondRead.value

    #expect(second == .joined)
    #expect(titles(firstBooks) == ["Alpha", "Beta", "Gamma"])
    #expect(secondBooks == firstBooks)
    #expect(firstBooks.allSatisfy { $0.addedAt == Support.start.addingTimeInterval(60) })
    #expect(setup.first.count(of: "collections") == 1)
    #expect(setup.second.count(of: "collections") == 1)
  }

  /// Only one of the two reads keeps the books of the joined listing, so the stream tells of the
  /// first read one time. The next change after it is the removal.
  @Test func twoReadsAtTheSameTimeTellTheStreamOfTheFirstReadOneTime() async throws {
    let setup = Setup()
    let library = setup.library
    // The library has no book yet, so the stream gives nothing at once.
    var changes = await library.changes().makeAsyncIterator()
    setup.first.base.closeGate(for: .collections)
    let firstRead = Task { try await library.books() }
    try await setup.first.base.waitUntilWaiting(1, for: .collections)
    let secondRead = Task { try await library.books() }
    let second = try await Support.secondCall(
      of: setup.log, or: setup.first.base, at: .collections)
    setup.first.base.openGate(for: .collections)
    _ = try await firstRead.value
    _ = try await secondRead.value

    await library.remove(Support.key("beta"))

    #expect(second == .joined)
    #expect(await changes.next().map(titles) == ["Alpha", "Beta", "Gamma"])
    #expect(await changes.next().map(titles) == ["Alpha", "Gamma"])
  }

  @Test func aSourceThatDoesNotListItsCollectionsGivesNoBook() async throws {
    let silent = CountingSource(
      Support.fake("silent", Support.firstCatalog, listsCollections: false))
    let second = CountingSource(Support.fake("second", Support.secondCatalog))
    let library = Library(sources: [silent, second])

    let books = try await library.books()

    #expect(titles(books) == ["Gamma"])
    #expect(silent.count(of: "collections") == 0)
  }

  @Test func aLibraryWithNoBookGivesAnEmptyList() async throws {
    let empty = CountingSource(Support.fake("empty", FakeCatalog(books: [])))
    let library = Library(sources: [empty])

    #expect(try await library.books().isEmpty)
    #expect(try await library.books().isEmpty)
    #expect(empty.count(of: "collections") == 1)
  }

  // MARK: - A failed read

  @Test(arguments: [
    SourceError.network, .accessDenied, .authorizationRequired, .failed(code: "storage-down"),
  ])
  func aFailedListingFailsTheReadAndTheNextReadAsksAgain(error: SourceError) async throws {
    let setup = Setup()
    setup.second.base.failNext(.collections, with: error)

    await #expect(throws: LibraryFailure.source(error)) { try await setup.library.books() }
    let books = try await setup.library.books()

    #expect(titles(books) == ["Alpha", "Beta", "Gamma"])
    #expect(setup.first.count(of: "collections") == 2)
    #expect(setup.second.count(of: "collections") == 2)
  }

  @Test func twoReadsAtTheSameTimeFailTogetherAndTheNextReadAsksAgain() async throws {
    let setup = Setup()
    setup.first.base.closeGate(for: .collections)
    setup.first.base.failNext(.collections, with: .network)
    let library = setup.library
    let firstRead = Task { try await library.books() }
    try await setup.first.base.waitUntilWaiting(1, for: .collections)
    let secondRead = Task { try await library.books() }
    let second = try await Support.secondCall(
      of: setup.log, or: setup.first.base, at: .collections)

    setup.first.base.openGate(for: .collections)

    #expect(second == .joined)
    await #expect(throws: LibraryFailure.source(.network)) { try await firstRead.value }
    await #expect(throws: LibraryFailure.source(.network)) { try await secondRead.value }
    #expect(setup.first.count(of: "collections") == 1)
    #expect(try await titles(library.books()) == ["Alpha", "Beta", "Gamma"])
    #expect(setup.first.count(of: "collections") == 2)
  }

  // MARK: - The removal

  @Test func aRemovalCallsNoMethodOfASourceAndTheStreamTellsOfIt() async throws {
    let setup = Setup()
    _ = try await setup.library.books()
    var changes = await setup.library.changes().makeAsyncIterator()
    #expect(await changes.next().map(titles) == ["Alpha", "Beta", "Gamma"])
    let callsBefore = (setup.first.total, setup.second.total)

    await setup.library.remove(Support.key("beta"))

    #expect(await changes.next().map(titles) == ["Alpha", "Gamma"])
    #expect(try await titles(setup.library.books()) == ["Alpha", "Gamma"])
    #expect(setup.first.total == callsBefore.0)
    #expect(setup.second.total == callsBefore.1)
  }

  @Test func theRemovalOfAKeyTheLibraryDoesNotHoldChangesNothing() async throws {
    let setup = Setup()
    _ = try await setup.library.books()
    var changes = await setup.library.changes().makeAsyncIterator()
    _ = await changes.next()

    await setup.library.remove(Support.key("nowhere"))
    await setup.library.remove(Support.key("alpha"))

    // The next change is the second removal: the first one told nothing.
    #expect(await changes.next().map(titles) == ["Beta", "Gamma"])
    #expect(try await titles(setup.library.books()) == ["Beta", "Gamma"])
  }

  // MARK: - The stream of changes

  @Test func theStreamTellsOfTheFirstRead() async throws {
    let setup = Setup()
    var changes = await setup.library.changes().makeAsyncIterator()

    let books = try await setup.library.books()

    #expect(await changes.next() == books)
  }

  @Test func aFailedReadTellsTheStreamNothing() async throws {
    let setup = Setup()
    setup.first.base.failNext(.collections, with: .network)
    var changes = await setup.library.changes().makeAsyncIterator()

    await #expect(throws: LibraryFailure.source(.network)) { try await setup.library.books() }
    let books = try await setup.library.books()

    #expect(await changes.next() == books)
  }

  @Test func moreThanOneCallerFollowsTheChanges() async throws {
    let setup = Setup()
    var first = await setup.library.changes().makeAsyncIterator()
    var second = await setup.library.changes().makeAsyncIterator()

    _ = try await setup.library.books()
    await setup.library.remove(Support.key("alpha"))

    #expect(await first.next().map(titles) == ["Alpha", "Beta", "Gamma"])
    #expect(await first.next().map(titles) == ["Beta", "Gamma"])
    #expect(await second.next().map(titles) == ["Alpha", "Beta", "Gamma"])
    #expect(await second.next().map(titles) == ["Beta", "Gamma"])
  }

  @Test func theStreamTellsOfAnOrderSwitchAndNotOfTheSameOrder() async throws {
    let setup = Setup()
    _ = try await setup.library.books()
    var changes = await setup.library.changes().makeAsyncIterator()
    _ = await changes.next()

    await setup.library.setChapterOrder(.source, for: Support.key("alpha"))
    await setup.library.setChapterOrder(.fileName, for: Support.key("alpha"))

    let changed = try #require(await changes.next())
    #expect(changed.map(\.chapterOrder) == [.fileName, .source, .source])
  }
}
