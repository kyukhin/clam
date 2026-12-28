import Foundation
import SourceAPI
import SourceFake
import Testing

@testable import LibraryCore

/// The shelf of a library of 3,000 books, read from a fake source: the rows in 1 second, and the
/// rows of a search in 0.5 seconds (PRD §10). Spec E-07, C4; ticket #176, AC5.
@Suite(.timeLimit(.minutes(1))) struct ShelfSpeedTests {
  typealias Support = LibraryTestSupport

  static let count = 3_000

  /// 3,000 books with one chapter each. Every tenth title has the word "Sea" and every
  /// hundredth also the word "Ocean", with letters that have accent marks in it.
  static let catalog = FakeCatalog(
    books: (0..<count).map { index in
      let words =
        index % 100 == 0
        ? "Sea and the Océan" : index % 10 == 0 ? "Sea Stories" : "Tales of the Hills"
      return FakeCatalog.Book(
        id: "book-\(index)", title: "Book \(index) - \(words)",
        tracks: [Support.track("one", fileName: "one.mp3")])
    })

  /// The books of the catalog, which all came at `start`.
  static func books() async throws -> [Book] {
    try await Library(sources: [Support.fake("fake", catalog)], clock: { Support.start }).books()
  }

  /// Facts for every third book, each listened at another time after `start`.
  static func facts(for books: [Book]) -> ListeningFacts {
    var facts: [CollectionKey: ListeningFacts.BookFact] = [:]
    for (index, book) in books.enumerated() where index % 3 == 0 {
      facts[book.id] = ListeningFacts.BookFact(
        share: Double(index) / Double(count),
        lastListened: Support.start.addingTimeInterval(Double(index + 1)))
    }
    return ListeningFacts(
      inPlayer: ListeningFacts.InPlayer(
        collection: books[42].id, track: TrackKey(rawValue: "fake:book-42/one")),
      books: facts)
  }

  @Test func theRowsOf3000BooksComeIn1Second() async throws {
    let books = try await Self.books()
    let facts = Self.facts(for: books)
    var rows: [Shelf.Row] = []

    let elapsed = ContinuousClock().measure {
      rows = Shelf.rows(of: books, facts: facts, search: "")
    }

    #expect(books.count == Self.count)
    #expect(rows.count == Self.count)
    #expect(rows.first?.book.collection.ref.rawValue == "book-2997")
    #expect(rows.filter(\.isInPlayer).count == 1)
    #expect(elapsed < .seconds(1), "The rows took \(elapsed)")
  }

  @Test func theRowsOfASearchIn3000BooksComeIn05Seconds() async throws {
    let books = try await Self.books()
    let facts = Self.facts(for: books)
    var sea: [Shelf.Row] = []
    var ocean: [Shelf.Row] = []

    let oneWord = ContinuousClock().measure {
      sea = Shelf.rows(of: books, facts: facts, search: "sea")
    }
    let twoWords = ContinuousClock().measure {
      ocean = Shelf.rows(of: books, facts: facts, search: "SEA ocean")
    }

    #expect(sea.count == Self.count / 10)
    #expect(ocean.count == Self.count / 100)
    #expect(ocean.first?.book.collection.ref.rawValue == "book-2700")
    #expect(oneWord < .milliseconds(500), "The search of one word took \(oneWord)")
    #expect(twoWords < .milliseconds(500), "The search of two words took \(twoWords)")
  }
}
