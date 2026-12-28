import Foundation
import LibraryCore
import Observation
import SourceAPI
import SourceFake
import Synchronization
import Testing

@testable import FeatureLibrary

/// What the tests of the model share: a `Library` over `SourceFake`, a stream of facts that the
/// test feeds, a record of the taps on a chapter and of the answers of the library, and the waits
/// for a state of the model. Every wait ends at an event or at a time limit, never after a `sleep`.
@MainActor
final class ModelBench {
  let fake: FakeSource
  let source: CountingSource
  let library: Library
  let model: LibraryModel
  let record = Record()
  private let feed: AsyncStream<ListeningFacts>.Continuation

  /// What the model reported to the app target and to the test.
  @MainActor @Observable final class Record {
    /// The taps on a chapter, as the app target gets them.
    var taps: [Tap] = []
    /// The answers of the library that the model handled, in order: the key of the book for an
    /// answer of chapters, nil for an answer of books.
    var answers: [CollectionKey?] = []
  }

  struct Tap: Hashable {
    let book: CollectionKey
    let track: TrackKey
  }

  /// `sharedTrackKeys` gives the chapters of the source keys that do not name their book, so two
  /// books can have a chapter with the same key (ID-2 allows it).
  init(
    catalog: FakeCatalog = .standard, facts: ListeningFacts = .none, gate: FakeSource.Call? = nil,
    sharedTrackKeys: Bool = false
  ) {
    fake = FakeSource(id: SourceID(rawValue: "fake"), catalog: catalog)
    if let gate {
      fake.closeGate(for: gate)
    }
    source = CountingSource(fake, sharedTrackKeys: sharedTrackKeys)
    library = Library(sources: [source], clock: { ModelBench.added })
    let (stream, feed) = AsyncStream<ListeningFacts>.makeStream()
    self.feed = feed
    feed.yield(facts)
    let record = record
    model = LibraryModel(
      library: library, facts: stream,
      onChapter: { book, track in record.taps.append(Tap(book: book.id, track: track.key)) },
      answered: { record.answers.append($0) })
  }

  /// Gives the model new facts.
  func give(_ facts: ListeningFacts) {
    feed.yield(facts)
  }

  /// Waits until `holds` is true for the model.
  func until(
    _ what: String, within limit: Duration = .seconds(30),
    _ holds: @escaping @MainActor (LibraryModel) -> Bool
  ) async throws {
    let model = model
    try await Self.until(what, within: limit) { holds(model) }
  }

  /// Waits until the model has handled `count` answers of chapters for `book` in all.
  func untilAnswered(_ count: Int, for book: CollectionKey) async throws {
    let record = record
    try await Self.until("\(count) answers for \(book.rawValue)") {
      record.answers.count(where: { $0 == book }) >= count
    }
  }

  /// Waits until `holds` is true. It reads only observable state.
  static func until(
    _ what: String, within limit: Duration = .seconds(30),
    _ holds: @escaping @MainActor () -> Bool
  ) async throws {
    if holds() {
      return
    }
    let waiter = Task { @MainActor () -> Bool in
      for await done in Observations({ holds() }) where done {
        return true
      }
      return false
    }
    let timeout = Task {
      try? await Task.sleep(for: limit)
      waiter.cancel()
    }
    let done = await withTaskCancellationHandler {
      await waiter.value
    } onCancel: {
      waiter.cancel()
    }
    timeout.cancel()
    guard done else {
      throw TimedOut(what: what, waited: limit)
    }
  }

  /// Waits until the books are listed.
  func untilListed() async throws {
    try await until("the books listed") { $0.booksState == .listed }
  }

  var titles: [String] {
    (0..<model.bookRowCount).compactMap { model.bookRow(at: $0)?.title }
  }

  var chapterTitles: [String] {
    (0..<model.chapterRowCount).compactMap { model.chapterRow(at: $0)?.title }
  }

  /// Opens the book `id` of the fake source and waits for its rows.
  func openListed(_ id: String) async throws {
    model.tapBook(ModelBench.key(id))
    try await until("the chapters of \(id) listed") {
      $0.openBook?.key == ModelBench.key(id) && $0.chaptersState == .listed
    }
  }

  /// The key of the book `id` of the fake source.
  static func key(_ id: String) -> CollectionKey {
    CollectionKey(rawValue: "fake:\(id)")
  }

  /// The key of the chapter `track` of the book `book` of the fake source.
  static func trackKey(_ book: String, _ track: String) -> TrackKey {
    TrackKey(rawValue: "fake:\(book)/\(track)")
  }

  /// The time when the books of the test library came: a fixed time, 2023-11-14, before each
  /// listening date that a test gives. So the order of the books does not depend on the date of
  /// the machine.
  nonisolated static let added = Date(timeIntervalSince1970: 1_700_000_000)

  static let verne = "twenty-thousand-leagues"
  static let verneTitle = "Jules Verne - Twenty Thousand Leagues Under the Sea"
  static let twelveHours = "twelve-hours"

  /// The titles of the standard catalog, in its order.
  static let standardTitles = FakeCatalog.standard.books.map(\.title)

  /// A track of 42 frames of the test sound.
  static func track(_ id: String, fileName: String? = nil) -> FakeCatalog.Track {
    FakeCatalog.Track(
      id: id, title: id, fileName: fileName, mimeType: "audio/mpeg",
      content: FakeCatalog.Content(frames: 42))
  }

  /// A catalog of books with one chapter each, with these titles; the ids are `b1`, `b2`, ...
  static func catalog(_ titles: [String]) -> FakeCatalog {
    FakeCatalog(
      books: titles.enumerated().map { index, title in
        FakeCatalog.Book(id: "b\(index + 1)", title: title, tracks: [track("one")])
      })
  }
}

/// The test did not see what it waited for within its time limit.
struct TimedOut: Error, CustomStringConvertible {
  let what: String
  let waited: Duration

  var description: String {
    "Timed out waiting for \(what) after \(waited.formatted(.units(allowed: [.seconds])))"
  }
}

/// A source that hands every call to a `FakeSource`, so its gate and its failures see them, and
/// counts every call and every read of a property, so that a test knows how often the model and
/// the library asked.
final class CountingSource: MediaSource {
  let base: FakeSource
  /// True when a chapter gets the key `shared:<chapter>`, with no book in it.
  let sharedTrackKeys: Bool
  private let counts = Mutex<[String: Int]>([:])

  init(_ base: FakeSource, sharedTrackKeys: Bool = false) {
    self.base = base
    self.sharedTrackKeys = sharedTrackKeys
  }

  /// The key of a chapter that has no book in it: `shared:<chapter>`.
  static func sharedKey(_ track: String) -> TrackKey {
    TrackKey(rawValue: "shared:\(track)")
  }

  /// How many calls of `method` the source got.
  func count(of method: String) -> Int {
    counts.withLock { $0[method] ?? 0 }
  }

  /// How many calls of any method and reads of any property the source got.
  var total: Int {
    counts.withLock { $0.values.reduce(0, +) }
  }

  private func counted(_ method: String) {
    counts.withLock { $0[method, default: 0] += 1 }
  }

  var id: SourceID {
    counted("id")
    return base.id
  }

  var capabilities: SourceCapabilities {
    counted("capabilities")
    return base.capabilities
  }

  func states() -> AsyncStream<SourceState> {
    counted("states")
    return base.states()
  }

  func submit(_ answers: [AuthFieldKind: String], to form: AuthForm.ID) async throws(SourceError) {
    counted("submit")
    try await base.submit(answers, to: form)
  }

  func signOut() async throws(SourceError) {
    counted("signOut")
    try await base.signOut()
  }

  func collection(at locator: String) async throws(SourceError) -> MediaCollection {
    counted("collectionAt")
    return try await base.collection(at: locator)
  }

  func collection(_ ref: CollectionRef) async throws(SourceError) -> MediaCollection {
    counted("collection")
    return try await base.collection(ref)
  }

  func collections() async throws(SourceError) -> [MediaCollection] {
    counted("collections")
    return try await base.collections()
  }

  func tracks(in collection: CollectionRef) async throws(SourceError) -> [MediaTrack] {
    counted("tracks")
    let tracks = try await base.tracks(in: collection)
    guard sharedTrackKeys else {
      return tracks
    }
    return tracks.map { track in
      MediaTrack(
        key: Self.sharedKey(String(track.ref.rawValue.split(separator: "/").last ?? "")),
        ref: track.ref, revision: track.revision, title: track.title, fileName: track.fileName,
        mimeType: track.mimeType, byteSize: track.byteSize, duration: track.duration)
    }
  }

  func open(_ track: TrackRef) async throws(SourceError) -> any MediaStream {
    counted("open")
    return try await base.open(track)
  }
}
