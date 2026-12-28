import Foundation
import SourceAPI

/// What the listening tells the library: the book and the chapter in the player, and for a book
/// its share and the time of its last listening. Each fact has a key of the contract, and none
/// has a place in a list or a title (invariant 3, ID-3). The model gets these values from the app
/// target; until E-08 there is only `none`. Spec E-07, "The listening facts".
public struct ListeningFacts: Hashable, Sendable {
  /// The book and the chapter in the player.
  public struct InPlayer: Hashable, Sendable {
    public let collection: CollectionKey
    public let track: TrackKey

    public init(collection: CollectionKey, track: TrackKey) {
      self.collection = collection
      self.track = track
    }
  }

  /// What the listening tells of one book.
  public struct BookFact: Hashable, Sendable {
    /// How much of the book the user has listened to, from 0 to 1.
    public let share: Double
    /// The time of the last listening.
    public let lastListened: Date

    public init(share: Double, lastListened: Date) {
      self.share = share
      self.lastListened = lastListened
    }
  }

  /// The book and the chapter in the player, or nil.
  public let inPlayer: InPlayer?
  /// The facts of the books, by their keys. A book with no fact has the share 0 and the time when
  /// it came into the library.
  public let books: [CollectionKey: BookFact]

  public init(inPlayer: InPlayer?, books: [CollectionKey: BookFact]) {
    self.inPlayer = inPlayer
    self.books = books
  }

  /// No book in the player and no fact for a book: the facts until E-08.
  public static let none = ListeningFacts(inPlayer: nil, books: [:])
}
