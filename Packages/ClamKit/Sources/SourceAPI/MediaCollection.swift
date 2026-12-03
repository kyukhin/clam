import Foundation

/// A collection of a storage: what the user adds as one thing, a book. Returned by
/// `MediaSource.collection(at:)`, `collection(_:)` and `collections()`: MS-12 to MS-15 of
/// `docs/architecture/CONTRACTS.md`.
public struct MediaCollection: Hashable, Sendable {
  /// The lasting identity of the collection (ID-1 to ID-4).
  public let key: CollectionKey
  /// What the source needs to find the collection again; the caller keeps the newest (ID-6).
  public let ref: CollectionRef
  /// The title the storage holds, unchanged (MS-5, MS-13).
  public let title: String
  /// The number of tracks if the storage tells it without a listing, or nil (MS-15).
  public let trackCount: Int?

  public init(key: CollectionKey, ref: CollectionRef, title: String, trackCount: Int?) {
    self.key = key
    self.ref = ref
    self.title = title
    self.trackCount = trackCount
  }
}
