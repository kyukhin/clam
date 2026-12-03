import Foundation

/// A track of a collection: one audio file, a chapter. Returned by `MediaSource.tracks(in:)`:
/// MS-16 to MS-19 of `docs/architecture/CONTRACTS.md`.
public struct MediaTrack: Hashable, Sendable {
  /// The lasting identity of the track, to which positions are bound (ID-1 to ID-4).
  public let key: TrackKey
  /// What the source needs to open the track again; the caller keeps the newest (ID-6).
  public let ref: TrackRef
  /// The version of the bytes of the track at the listing (ID-5).
  public let revision: TrackRevision
  /// The title of the track, never empty (MS-19).
  public let title: String
  /// The file name the storage holds, or nil (MS-19).
  public let fileName: String?
  /// The MIME type the storage tells, or nil (MS-19).
  public let mimeType: String?
  /// The size in bytes the storage tells without opening the file, or nil (MS-19).
  public let byteSize: Int64?
  /// The playing time the storage tells without opening the file, or nil (MS-19).
  public let duration: Duration?

  public init(
    key: TrackKey, ref: TrackRef, revision: TrackRevision, title: String, fileName: String?,
    mimeType: String?, byteSize: Int64?, duration: Duration?
  ) {
    self.key = key
    self.ref = ref
    self.revision = revision
    self.title = title
    self.fileName = fileName
    self.mimeType = mimeType
    self.byteSize = byteSize
    self.duration = duration
  }
}
