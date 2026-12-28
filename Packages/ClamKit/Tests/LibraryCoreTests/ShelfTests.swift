import Foundation
import SourceAPI
import Testing

@testable import LibraryCore

/// The rows of the level "books", for the facts and the text that the test gives. Spec E-07, C4;
/// ticket #176, AC4.
struct ShelfTests {
  typealias Support = LibraryTestSupport

  /// A book of the source `fake` with this title, which came at `start` plus `seconds`.
  private static func book(_ id: String, _ title: String, cameAfter seconds: Double = 0) -> Book {
    Book(
      source: SourceID(rawValue: "fake"),
      collection: MediaCollection(
        key: Support.key(id), ref: CollectionRef(rawValue: id), title: title, trackCount: 1),
      chapterOrder: .source, addedAt: Support.start.addingTimeInterval(seconds))
  }

  private static func fact(share: Double, after seconds: Double) -> ListeningFacts.BookFact {
    ListeningFacts.BookFact(share: share, lastListened: Support.start.addingTimeInterval(seconds))
  }

  private static let sea = book("sea", "Jules Verne - Twenty Thousand Leagues Under the Sea")
  private static let miserables = book("miserables", "Victor Hugo - Les Misérables")
  private static let island = book("island", "Robert Louis Stevenson - Treasure Island")
  private static let ecole = book("ecole", "ÉCOLE DES FEMMES")
  private static let four = [sea, miserables, island, ecole]

  private func titles(_ rows: [Shelf.Row]) -> [String] {
    rows.map(\.book.collection.title)
  }

  private func ids(_ rows: [Shelf.Row]) -> [String] {
    rows.map(\.book.collection.ref.rawValue)
  }

  // MARK: - Order

  @Test func booksWithTheSameTimeKeepTheOrderInWhichTheyCame() {
    let rows = Shelf.rows(of: Self.four, facts: .none, search: "")

    #expect(ids(rows) == ["sea", "miserables", "island", "ecole"])
    #expect(rows.allSatisfy { $0.share == 0 && !$0.isInPlayer })
  }

  /// The time of a book is the time of its last listening, or the time when it came. The latest
  /// time is first.
  @Test func theBookWithTheLatestTimeIsFirst() {
    let books = [
      Self.book("a", "A"), Self.book("b", "B"), Self.book("c", "C"),
      Self.book("d", "D", cameAfter: 75),
    ]
    let facts = ListeningFacts(
      inPlayer: nil,
      books: [
        Support.key("b"): Self.fact(share: 0.5, after: 100),
        Support.key("c"): Self.fact(share: 0.25, after: 50),
      ])

    let rows = Shelf.rows(of: books, facts: facts, search: "")

    #expect(ids(rows) == ["b", "d", "c", "a"])
  }

  @Test func booksListenedAtTheSameTimeKeepTheOrderInWhichTheyCame() {
    let books = [Self.book("a", "A"), Self.book("b", "B"), Self.book("c", "C")]
    let facts = ListeningFacts(
      inPlayer: nil,
      books: [
        Support.key("c"): Self.fact(share: 0.1, after: 10),
        Support.key("b"): Self.fact(share: 0.1, after: 10),
      ])

    let rows = Shelf.rows(of: books, facts: facts, search: "")

    #expect(ids(rows) == ["b", "c", "a"])
  }

  // MARK: - The facts of a row

  @Test func aRowHasTheShareOfItsBookAndTheMarkOfTheBookInThePlayer() {
    let facts = ListeningFacts(
      inPlayer: ListeningFacts.InPlayer(
        collection: Support.key("island"), track: TrackKey(rawValue: "fake:island/one")),
      books: [
        Support.key("island"): Self.fact(share: 0.42, after: 10),
        Support.key("sea"): Self.fact(share: 1, after: 5),
      ])

    let rows = Shelf.rows(of: Self.four, facts: facts, search: "")

    #expect(ids(rows) == ["island", "sea", "miserables", "ecole"])
    #expect(rows.map(\.share) == [0.42, 1, 0, 0])
    #expect(rows.map(\.isInPlayer) == [true, false, false, false])
    #expect(rows.map(\.id) == rows.map(\.book.id))
  }

  // MARK: - Search

  @Test func aTitleIsInTheRowsWhenItHasEachWordAtAnyPlace() {
    #expect(ids(Shelf.rows(of: Self.four, facts: .none, search: "sea")) == ["sea"])
    #expect(ids(Shelf.rows(of: Self.four, facts: .none, search: "sea twenty")) == ["sea"])
    #expect(ids(Shelf.rows(of: Self.four, facts: .none, search: "leag verne")) == ["sea"])
    #expect(ids(Shelf.rows(of: Self.four, facts: .none, search: "sea hugo")).isEmpty)
    #expect(
      ids(Shelf.rows(of: Self.four, facts: .none, search: "  er  ")) == [
        "sea", "miserables", "island",
      ])
  }

  @Test func aCapitalAndASmallLetterAreTheSameLetter() {
    #expect(ids(Shelf.rows(of: Self.four, facts: .none, search: "TREASURE")) == ["island"])
    #expect(ids(Shelf.rows(of: Self.four, facts: .none, search: "femmes")) == ["ecole"])
  }

  @Test func aLetterWithAnAccentMarkIsTheSameAsTheLetterWithoutIt() {
    #expect(ids(Shelf.rows(of: Self.four, facts: .none, search: "miserables")) == ["miserables"])
    #expect(ids(Shelf.rows(of: Self.four, facts: .none, search: "MISÉR")) == ["miserables"])
    #expect(ids(Shelf.rows(of: Self.four, facts: .none, search: "école")) == ["ecole"])
    #expect(ids(Shelf.rows(of: Self.four, facts: .none, search: "ecole")) == ["ecole"])
  }

  @Test(arguments: ["", " ", "   ", "\t", " \n "])
  func aTextOfSpacesOnlyIsNoSearch(text: String) {
    #expect(ids(Shelf.rows(of: Self.four, facts: .none, search: text)) == ids(Self.fourRows))
  }

  @Test func noTitleHasTheTextGivesNoRow() {
    #expect(Shelf.rows(of: Self.four, facts: .none, search: "zzz").isEmpty)
    #expect(Shelf.rows(of: [], facts: .none, search: "").isEmpty)
  }

  @Test func theSearchDoesNotChangeTheOrderOfTheRows() {
    let facts = ListeningFacts(
      inPlayer: nil,
      books: [
        Support.key("island"): Self.fact(share: 0.3, after: 20),
        Support.key("miserables"): Self.fact(share: 0.6, after: 10),
      ])

    let all = Shelf.rows(of: Self.four, facts: facts, search: "")
    let found = Shelf.rows(of: Self.four, facts: facts, search: "is")

    #expect(ids(all) == ["island", "miserables", "sea", "ecole"])
    #expect(ids(found) == ["island", "miserables"])
    #expect(found.map(\.share) == [0.3, 0.6])
  }

  private static let fourRows = Shelf.rows(of: four, facts: .none, search: "")
}
