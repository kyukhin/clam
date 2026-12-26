import Foundation
import SourceAPI

/// A book of the library: a collection of a source, as the source gave it, with what the library
/// keeps for it. Its identity is the key of the collection (ID-2), so no two books of one library
/// share one. Spec E-07, "The library".
public struct Book: Hashable, Sendable, Identifiable {
  /// The source the book came from, as the app target named it.
  public let source: SourceID
  /// The collection as the source gave it at the read (MS-14).
  public let collection: MediaCollection
  /// The order of the chapters of the book: the one of the source, or by file name. The library
  /// keeps it for each book (`Library.setChapterOrder(_:for:)`).
  public internal(set) var chapterOrder: ChapterOrder
  /// The time when the book came into the library. A book with no listening has this time in the
  /// order of the shelf (spec E-07, "Order").
  public let addedAt: Date

  public init(
    source: SourceID, collection: MediaCollection, chapterOrder: ChapterOrder, addedAt: Date
  ) {
    self.source = source
    self.collection = collection
    self.chapterOrder = chapterOrder
    self.addedAt = addedAt
  }

  /// The key of the collection.
  public var id: CollectionKey { collection.key }
}

/// The order of the chapters of a book (spec E-07, "The level 'chapters'", "Order" and "By file
/// name"). The player plays the chapters in the same order.
public enum ChapterOrder: Hashable, Sendable, CaseIterable {
  /// The order of the source (MS-17).
  case source
  /// By file name: a number in a name compares by its value, capital and small letters are the
  /// same, a chapter with no file name takes its title, and chapters with the same name keep the
  /// order of the source.
  case fileName

  /// `chapters` in this order. `chapters` is in the order of the source.
  public func arrange(_ chapters: [MediaTrack]) -> [MediaTrack] {
    switch self {
    case .source:
      return chapters
    case .fileName:
      let names = chapters.map { $0.fileName ?? $0.title }
      return chapters.indices.sorted { first, second in
        switch Collation.compareNames(names[first], names[second]) {
        case .orderedAscending: true
        case .orderedDescending: false
        case .orderedSame: first < second
        }
      }.map { chapters[$0] }
    }
  }
}
