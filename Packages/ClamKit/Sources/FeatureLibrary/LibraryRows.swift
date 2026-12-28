import Foundation
import LibraryCore
import Localization
import SourceAPI

/// A row of the level "books", with the texts that the list window shows and VoiceOver reads
/// (spec E-07, "The level 'books'" and "VoiceOver").
public struct BookRow: Hashable, Sendable, Identifiable {
  /// The key of the book.
  public let id: CollectionKey
  public let title: String
  /// The count of the chapters, `80 chapters`, or nil when the source gave no count (E-11).
  public let chapters: String?
  /// The progress in whole percent, from 0 to 100, for the progress mark.
  public let percent: Int
  /// The end text: `37%`.
  public let end: String
  /// True for the row of the book in the player: the marked row.
  public let isInPlayer: Bool
  /// What VoiceOver reads: `[title], 80 chapters, 37 percent`, and `in the player` for the marked
  /// row.
  public let label: String

  init(_ row: Shelf.Row) {
    let collection = row.book.collection
    let percent = LibraryFigures.percent(of: row.share)
    id = row.id
    title = collection.title
    chapters = collection.trackCount.map(LibraryStrings.chapterCount)
    self.percent = percent
    end = LibraryStrings.percent(percent)
    isInPlayer = row.isInPlayer
    label = LibraryStrings.bookLabel(
      title: collection.title, chapterCount: collection.trackCount, percent: percent,
      inPlayer: row.isInPlayer)
  }
}

/// A row of the level "chapters" (spec E-07, "The level 'chapters'" and "VoiceOver").
public struct ChapterRow: Hashable, Sendable, Identifiable {
  /// The key of the chapter.
  public let id: TrackKey
  /// The place of the row in the order on the screen, from 1.
  public let number: Int
  /// The number as the row shows it: `3.`.
  public let numberText: String
  public let title: String
  /// The end text: `21:07`, `12:00:00`, or nil for a chapter with no duration from the source.
  public let duration: String?
  /// True for the row of the chapter in the player: the marked row.
  public let isInPlayer: Bool
  /// What VoiceOver reads: `3, [title], 42 minutes 10 seconds`, and `in the player` for the
  /// marked row.
  public let label: String

  init(_ track: MediaTrack, number: Int, isInPlayer: Bool) {
    let seconds = track.duration.map(LibraryFigures.wholeSeconds)
    id = track.key
    self.number = number
    numberText = LibraryStrings.chapterNumber(number)
    title = track.title
    duration = seconds.map { LibraryStrings.duration(seconds: $0) }
    self.isInPlayer = isInPlayer
    label = LibraryStrings.chapterLabel(
      number: number, title: track.title, seconds: seconds, inPlayer: isInPlayer)
  }
}

/// A message in the place of the rows: L1, L4, L6, L8, L12, L18 and L19. VoiceOver reads the whole
/// text.
public struct LibraryMessage: Hashable, Sendable {
  /// The whole text: for a failure, the text and then the reason.
  public let text: String
  /// True for a message with the busy mark: Loading.
  public let isBusy: Bool
  /// The text of the action, `Try again`, or nil for a message with no action.
  public let action: String?
}

/// The confirmation of L7b, for one book.
public struct LibraryConfirmationText: Hashable, Sendable {
  /// The key of the book that "Remove" takes out of the library.
  public let book: CollectionKey
  /// `Remove the book?`, a heading for VoiceOver.
  public let title: String
  /// `[title] leaves Clam. Nothing changes in the source.`
  public let text: String
  public let cancel: String
  public let remove: String
}

/// What the black box under the list is.
public enum LibraryBox: Hashable, Sendable {
  /// The search field with this prompt. Its text is `LibraryModel.searchText`.
  case search(prompt: String)
  /// While REM is on: a line that takes no typing, `Tap a book`.
  case line(String)
  /// On the level of the chapters: the title of the book, which VoiceOver reads as a text.
  case title(String)
}

/// Where the list stands, as the model asks for it. The view moves the list once for each new
/// value: `serial` grows with each place that the model gives.
public struct ListPlace: Hashable, Sendable {
  public enum Kind: Hashable, Sendable {
    /// The row stands at the top of the list.
    case top
    /// The row is on the screen: the marked row, when the book in the player opens.
    case onScreen
  }

  /// The place of the row, from 0.
  public let row: Int
  public let kind: Kind
  public let serial: Int
}

/// The figures of a row (spec E-07, "Progress", and ticket #179).
enum LibraryFigures {
  /// The share of a book in whole percent, down. A share over 0 is 1 percent at least, and only
  /// the share 1 is 100 percent. A share under 0, or no number, is 0; over 1 it is 100. The small
  /// addition keeps a share such as 0.29, which a `Double` holds as a little less, at 29.
  static func percent(of share: Double) -> Int {
    guard share > 0 else {
      return 0
    }
    guard share < 1 else {
      return 100
    }
    let whole = Int((share * 100 + 1e-9).rounded(.down))
    return min(99, max(1, whole))
  }

  /// A duration in whole seconds, down. A duration under 0 is 0.
  static func wholeSeconds(of duration: Duration) -> Int {
    let seconds = duration.components.seconds
    return seconds > 0 ? Int(clamping: seconds) : 0
  }
}
