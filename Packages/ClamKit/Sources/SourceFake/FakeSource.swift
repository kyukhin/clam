import Foundation
import SourceAPI

/// A source over a `FakeCatalog`, in memory, with no network and no sign-in: the source of the
/// everyday development and of the tests, by the rules of `docs/architecture/CONTRACTS.md`. Spec
/// E-02, "The fake source".
///
/// The forms of its identifiers, which no other module reads into (ID-7):
/// - the key of a book is `fake:<book>`, the key of a track `fake:<book>/<track>`, built from the
///   identifiers of the catalog only, never from a place in a list or a title (ID-2, ID-3);
/// - the ref of a book is `<book>`, the ref of a track `<book>/<track>`: what the source needs to
///   find the item in its catalog, and nothing that expires, so every instance over an equal
///   catalog accepts them (ID-6);
/// - the revision of a track is `<frames>x<repeats>`, made from its content and from nothing else
///   (ID-5);
/// - the locator of a book is `fake://<book>`, exactly; any other text is no address of this
///   storage (MS-12).
///
/// It is an actor, so any call may come from any task at the same time as any other (MS-1).
public actor FakeSource: MediaSource {
  /// The most bytes one read returns (MS-21 lets a source return fewer than asked): 1 MiB, so a
  /// read of a 12-hour track never allocates more than that.
  static let maximumReadLength = 1 << 20

  public nonisolated let id: SourceID
  public nonisolated let capabilities = SourceCapabilities(listsCollections: true)

  /// The books the source serves.
  let catalog: FakeCatalog
  /// The bytes of the test sound, or nil when the bundle lacks them.
  private let sound: Data?

  /// A source over `catalog`, named `id` in the records of the library; the app target gives it
  /// `fake`.
  public init(id: SourceID, catalog: FakeCatalog) {
    self.init(id: id, catalog: catalog, sound: try? TestSound.bytes())
  }

  /// A source over `catalog` that reads its bytes from `sound`; a test hands in other bytes or
  /// none.
  init(id: SourceID, catalog: FakeCatalog, sound: Data?) {
    self.id = id
    self.catalog = catalog
    self.sound = sound
  }

  // MARK: - State and authorization

  /// The fake source never asks for authorization: every stream yields `ready` at once (MS-7).
  public nonisolated func states() -> AsyncStream<SourceState> {
    AsyncStream { continuation in
      continuation.yield(.ready)
    }
  }

  /// No form is ever current, so every answer is to a form that is not (MS-10).
  public func submit(_ answers: [AuthFieldKind: String], to form: AuthForm.ID)
    async throws(SourceError)
  {
    try Self.checkCancellation()
    throw .invalidRequest
  }

  /// The fake source keeps no session, so this does nothing (MS-11).
  public func signOut() async throws(SourceError) {
    try Self.checkCancellation()
  }

  // MARK: - Collections

  public func collection(at locator: String) async throws(SourceError) -> MediaCollection {
    try Self.checkCancellation()
    let scheme = "fake://"
    guard locator.utf8.starts(with: scheme.utf8) else {
      throw .unsupportedLocator
    }
    let bookID = String(decoding: locator.utf8.dropFirst(scheme.utf8.count), as: UTF8.self)
    guard FakeCatalog.isIdentifier(bookID) else {
      throw .unsupportedLocator
    }
    return try Self.collection(of: book(bookID))
  }

  public func collection(_ ref: CollectionRef) async throws(SourceError) -> MediaCollection {
    try Self.checkCancellation()
    return try Self.collection(of: book(ref.rawValue))
  }

  public func collections() async throws(SourceError) -> [MediaCollection] {
    try Self.checkCancellation()
    return catalog.books.map(Self.collection(of:))
  }

  public func tracks(in collection: CollectionRef) async throws(SourceError) -> [MediaTrack] {
    try Self.checkCancellation()
    let book = try book(collection.rawValue)
    return book.tracks.map { track in
      MediaTrack(
        key: TrackKey(rawValue: "fake:\(book.id)/\(track.id)"),
        ref: TrackRef(rawValue: "\(book.id)/\(track.id)"),
        revision: Self.revision(of: track.content),
        title: track.title,
        fileName: track.fileName,
        mimeType: track.mimeType,
        byteSize: track.content.byteSize,
        duration: track.content.duration
      )
    }
  }

  // MARK: - Reading

  public func open(_ track: TrackRef) async throws(SourceError) -> any MediaStream {
    try Self.checkCancellation()
    let parts = track.rawValue.split(separator: "/", omittingEmptySubsequences: false)
    guard parts.count == 2,
      let found = catalog.book(String(parts[0]))?.tracks.first(where: { $0.id == parts[1] })
    else {
      throw .notFound
    }
    return FakeStream(
      source: self, content: found.content, revision: Self.revision(of: found.content),
      mimeType: found.mimeType)
  }

  /// The bytes of `content` from `offset`: at least 1 and at most `maxLength` of them, and at most
  /// `maximumReadLength` (MS-21, MS-22). The byte at offset `o` is byte `o mod period` of the test
  /// sound; only what is returned is allocated.
  func read(_ content: FakeCatalog.Content, at offset: Int64, maxLength: Int)
    throws(SourceError) -> Data
  {
    try Self.checkCancellation()
    let size = content.byteSize
    guard maxLength >= 1, offset >= 0, offset <= size else {
      throw .invalidRequest
    }
    guard let sound, Int64(sound.count) >= content.period else {
      throw .failed(code: "test-sound-missing")
    }
    let count = Int(min(Int64(min(maxLength, Self.maximumReadLength)), size - offset))
    let period = Int(content.period)
    var position = Int(offset % content.period)
    var bytes = Data(capacity: count)
    while bytes.count < count {
      let length = min(count - bytes.count, period - position)
      let start = sound.startIndex + position
      bytes.append(sound[start..<start + length])
      position = 0
    }
    return bytes
  }

  // MARK: - Helpers

  /// MS-4: a call made from a cancelled task throws `cancelled` before it does anything.
  private static func checkCancellation() throws(SourceError) {
    if Task.isCancelled {
      throw .cancelled
    }
  }

  private static func revision(of content: FakeCatalog.Content) -> TrackRevision {
    TrackRevision(rawValue: "\(content.frames)x\(content.repeats)")
  }

  private func book(_ id: String) throws(SourceError) -> FakeCatalog.Book {
    guard let book = catalog.book(id) else {
      throw .notFound
    }
    return book
  }

  private static func collection(of book: FakeCatalog.Book) -> MediaCollection {
    MediaCollection(
      key: CollectionKey(rawValue: "fake:\(book.id)"),
      ref: CollectionRef(rawValue: book.id),
      title: book.title,
      trackCount: book.tracks.count
    )
  }
}

/// A track of a `FakeSource`, opened: what `open` saw, and reads that the source computes.
struct FakeStream: MediaStream {
  let source: FakeSource
  let content: FakeCatalog.Content
  let revision: TrackRevision
  let mimeType: String?

  var size: Int64 { content.byteSize }

  func read(at offset: Int64, maxLength: Int) async throws(SourceError) -> Data {
    try await source.read(content, at: offset, maxLength: maxLength)
  }
}
