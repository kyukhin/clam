import Foundation
import SourceAPI

/// A source over a `FakeCatalog`, in memory, with no network: the source of the everyday
/// development and of the tests, by the rules of `docs/architecture/CONTRACTS.md`. Spec E-02,
/// "The fake source". Its controls for tests, beyond the contract, are in `FakeControls.swift`.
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
/// Everything that changes is kept under one lock (`Locked`), so any call may come from any task
/// at the same time as any other call and any control (MS-1). Every call does, in this order: the
/// check of MS-4, which throws `cancelled`; the gate of its kind, where it waits; for a content
/// call, the check of MS-9, which throws `authorizationRequired` and leaves the failure set for
/// its kind alone; the failure set for its kind, which it throws and counts; and then its work on
/// the catalog as it was when the last two were decided, both under one hold of the lock. A
/// change of the session is handed to the streams of `states()` after the lock is released
/// (`deliverStates()`).
public final class FakeSource: MediaSource {
  /// The most bytes one read returns (MS-21 lets a source return fewer than asked): 1 MiB, so a
  /// read of a 12-hour track never allocates more than that.
  static let maximumReadLength = 1 << 20

  public let id: SourceID
  public let capabilities: SourceCapabilities

  /// The bytes of the test sound, or nil when the bundle lacks them.
  private let sound: Data?
  /// The catalog, the session, the controls and the log of reads.
  let state: Locked<FakeState>
  /// Held while queued states are yielded to the streams of `states()`, so that every stream gets
  /// them in the order of the changes (MS-7); it counts the states yielded. It is taken only when
  /// `state` is not held, and the termination handler of a stream does not take it: a yield never
  /// runs under the lock of the source, so a stream cancelled during a yield cannot stop the
  /// source.
  private let delivery = Locked<Int>(0)

  /// A source over `catalog`, named `id` in the records of the library; the app target gives it
  /// `fake` and the standard catalog. A test may give it a sign-in script, with which it starts
  /// at `needsAuthorization`, and make it a source that does not list its collections.
  public convenience init(
    id: SourceID, catalog: FakeCatalog, signIn: FakeSignIn? = nil, listsCollections: Bool = true
  ) {
    self.init(
      id: id, catalog: catalog, signIn: signIn, listsCollections: listsCollections,
      sound: try? TestSound.bytes())
  }

  /// A source that reads its bytes from `sound`; a test hands in other bytes or none.
  init(
    id: SourceID, catalog: FakeCatalog, signIn: FakeSignIn? = nil, listsCollections: Bool = true,
    sound: Data?
  ) {
    self.id = id
    self.capabilities = SourceCapabilities(listsCollections: listsCollections)
    self.sound = sound
    self.state = Locked(FakeState(catalog: catalog, signIn: signIn))
  }

  // MARK: - State and authorization

  /// A new stream that yields the current state at once and then every change, in order (MS-7).
  /// Without a sign-in script the state is always `ready`.
  public func states() -> AsyncStream<SourceState> {
    AsyncStream { continuation in
      let id = state.withLock { state in
        let id = state.newID()
        state.subscribers[id] = continuation
        state.pendingStates.append(
          StateDelivery(subscribers: [continuation], state: state.sourceState))
        return id
      }
      continuation.onTermination = { [weak state] _ in
        state?.withLock { _ = $0.subscribers.removeValue(forKey: id) }
      }
      deliverStates()
    }
  }

  /// Yields the queued states, in the order of the changes, outside the lock of the source. One
  /// caller at a time empties the queue; a caller that finds it empty returns, and by then every
  /// state it queued has been yielded, by itself or by the caller before it.
  func deliverStates() {
    delivery.withLock { yielded in
      while true {
        let batch = state.withLock { state in
          defer { state.pendingStates.removeAll() }
          return state.pendingStates
        }
        if batch.isEmpty {
          return
        }
        for item in batch {
          for subscriber in item.subscribers {
            subscriber.yield(item.state)
            yielded += 1
          }
        }
      }
    }
  }

  /// Answers the current form of the sign-in script (MS-10). Without a script no form is ever
  /// current, so every answer is to a form that is not.
  public func submit(_ answers: [AuthFieldKind: String], to form: AuthForm.ID)
    async throws(SourceError)
  {
    try await begin(.submit)
    defer { deliverStates() }
    try state.withLock { (state) throws(SourceError) in try state.submit(answers, to: form) }
  }

  /// Ends the session: the state becomes `needsAuthorization` with the first form of the script
  /// again. A source without a script keeps no session, and this does nothing (MS-11).
  public func signOut() async throws(SourceError) {
    try await begin(.signOut)
    state.withLock { $0.endSession() }
    deliverStates()
  }

  // MARK: - Collections

  public func collection(at locator: String) async throws(SourceError) -> MediaCollection {
    let catalog = try await begin(.collectionAtLocator)
    let scheme = "fake://"
    guard locator.utf8.starts(with: scheme.utf8) else {
      throw .unsupportedLocator
    }
    let bookID = String(decoding: locator.utf8.dropFirst(scheme.utf8.count), as: UTF8.self)
    guard FakeCatalog.isIdentifier(bookID) else {
      throw .unsupportedLocator
    }
    return try Self.collection(of: Self.book(bookID, in: catalog))
  }

  public func collection(_ ref: CollectionRef) async throws(SourceError) -> MediaCollection {
    let catalog = try await begin(.collection)
    return try Self.collection(of: Self.book(ref.rawValue, in: catalog))
  }

  /// The books in the order of the catalog, or `invalidRequest` when the source does not list
  /// its collections (MS-14).
  public func collections() async throws(SourceError) -> [MediaCollection] {
    let catalog = try await begin(.collections)
    guard capabilities.listsCollections else {
      throw .invalidRequest
    }
    return catalog.books.map(Self.collection(of:))
  }

  public func tracks(in collection: CollectionRef) async throws(SourceError) -> [MediaTrack] {
    let catalog = try await begin(.tracks)
    let book = try Self.book(collection.rawValue, in: catalog)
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
    let catalog = try await begin(.open)
    guard let ids = try? Self.ids(of: track), let found = catalog.track(ids.track, in: ids.book)
    else {
      throw .notFound
    }
    return FakeStream(
      source: self, track: track, content: found.content,
      revision: Self.revision(of: found.content), mimeType: found.mimeType)
  }

  /// A read of `stream`, logged in `reads` from its start to its end.
  func read(_ stream: FakeStream, at offset: Int64, maxLength: Int) async throws(SourceError)
    -> Data
  {
    let entry = FakeRead(
      track: stream.track, offset: offset, maxLength: maxLength, outcome: .running)
    let index = state.withLock { state in
      state.reads.append(entry)
      return state.reads.count - 1
    }
    do throws(SourceError) {
      let bytes = try await bytes(of: stream, at: offset, maxLength: maxLength)
      state.withLock { $0.reads[index].outcome = .returned(bytes.count) }
      return bytes
    } catch {
      state.withLock { $0.reads[index].outcome = .failed(error) }
      throw error
    }
  }

  /// The bytes of the content of `stream` from `offset`: at least 1 and at most `maxLength` of
  /// them, and at most `maximumReadLength` (MS-21, MS-22). The byte at offset `o` is byte
  /// `o mod period` of the test sound; only what is returned is allocated. When the catalog no
  /// longer serves the revision of the stream, the read throws `contentChanged` (MS-24).
  private func bytes(of stream: FakeStream, at offset: Int64, maxLength: Int)
    async throws(SourceError) -> Data
  {
    let catalog = try await begin(.read)
    let ids = try Self.ids(of: stream.track)
    guard let current = catalog.track(ids.track, in: ids.book),
      Self.revision(of: current.content) == stream.revision
    else {
      throw .contentChanged
    }
    let content = stream.content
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

  /// What every call does before its work, in this order: MS-4, which throws `cancelled`; the
  /// gate of its kind; for a content call, MS-9, which throws `authorizationRequired` without
  /// touching the failure set for the kind; the failure set for the kind, which is thrown and
  /// counted. The last two are decided under one hold of the lock, and the catalog returned is
  /// the one of that moment, so the work of the call sees the state that let it through.
  @discardableResult
  private func begin(_ call: Call) async throws(SourceError) -> FakeCatalog {
    try Self.checkCancellation()
    try await passGate(call)
    return try state.withLock { (state) throws(SourceError) -> FakeCatalog in
      if call.isContentCall, state.currentStep != nil {
        throw .authorizationRequired
      }
      if let error = state.takeFailure(call) {
        throw error
      }
      return state.catalog
    }
  }

  /// MS-4: a call made from a cancelled task throws `cancelled` before it does anything.
  private static func checkCancellation() throws(SourceError) {
    if Task.isCancelled {
      throw .cancelled
    }
  }

  /// The identifiers of the book and of the track in a track ref, `<book>/<track>`; `notFound`
  /// when the ref has another form.
  static func ids(of ref: TrackRef) throws(SourceError) -> (book: String, track: String) {
    let parts = ref.rawValue.split(separator: "/", omittingEmptySubsequences: false)
    guard parts.count == 2 else {
      throw .notFound
    }
    return (String(parts[0]), String(parts[1]))
  }

  private static func revision(of content: FakeCatalog.Content) -> TrackRevision {
    TrackRevision(rawValue: "\(content.frames)x\(content.repeats)")
  }

  private static func book(_ id: String, in catalog: FakeCatalog) throws(SourceError)
    -> FakeCatalog.Book
  {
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
  /// The ref the stream was opened with.
  let track: TrackRef
  let content: FakeCatalog.Content
  let revision: TrackRevision
  let mimeType: String?

  var size: Int64 { content.byteSize }

  func read(at offset: Int64, maxLength: Int) async throws(SourceError) -> Data {
    try await source.read(self, at: offset, maxLength: maxLength)
  }
}
