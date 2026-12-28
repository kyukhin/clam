import Foundation
import SourceAPI

/// The rows of the level "books": a function with no state, from the books, the facts of the
/// listening and the text of the search. The phone and, from E-19, the car screen show the same
/// rows. Spec E-07, "The level 'books'", "Search" and "The library".
public enum Shelf {
  /// A row of a book.
  public struct Row: Hashable, Sendable, Identifiable {
    public let book: Book
    /// The share of the book from the facts, from 0 to 1, and 0 for a book with no fact.
    public let share: Double
    /// True for the book in the player.
    public let isInPlayer: Bool

    public init(book: Book, share: Double, isInPlayer: Bool) {
      self.book = book
      self.share = share
      self.isInPlayer = isInPlayer
    }

    /// The key of the book.
    public var id: CollectionKey { book.id }
  }

  /// The rows of `books` by the rules of "Order" and "Search".
  ///
  /// - The book with the latest time is first. The time of a book is the time of its last
  ///   listening, or the time when it came into the library. Books with the same time keep their
  ///   order in `books`, which is the order in which they came.
  /// - A text of spaces only is no search. Otherwise a book is in the rows when its title has
  ///   each word of the text, at any place, with no difference between a capital and a small
  ///   letter and with no accent mark. The search does not change the order.
  public static func rows(of books: [Book], facts: ListeningFacts, search: String) -> [Row] {
    let words = search.split(whereSeparator: \.isWhitespace).map {
      Collation.searchForm(of: String($0))
    }
    let found =
      words.isEmpty
      ? books
      : books.filter { book in
        let title = Collation.searchForm(of: book.collection.title)
        return words.allSatisfy { title.contains($0) }
      }
    let times = found.map { facts.books[$0.id]?.lastListened ?? $0.addedAt }
    let order = found.indices.sorted { first, second in
      times[first] != times[second] ? times[first] > times[second] : first < second
    }
    let playing = facts.inPlayer?.collection
    return order.map { index in
      let book = found[index]
      return Row(
        book: book, share: facts.books[book.id]?.share ?? 0, isInPlayer: book.id == playing)
    }
  }
}
