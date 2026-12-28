import Foundation
import SourceAPI
import SourceFake
import Synchronization

@testable import LibraryCore

/// What the tests of the library share: catalogs of the fake source, a source that counts its
/// calls, a clock the test sets, and the waits for the calls that join a listing. Every wait ends
/// at an event, never after a `sleep`.
enum LibraryTestSupport {
  /// A track of 42 frames of the test sound.
  static func track(_ id: String, title: String? = nil, fileName: String? = nil)
    -> FakeCatalog.Track
  {
    FakeCatalog.Track(
      id: id, title: title ?? id, fileName: fileName, mimeType: "audio/mpeg",
      content: FakeCatalog.Content(frames: 42))
  }

  /// Two books of the first source: "Alpha" with two chapters, "Beta" with one.
  static let firstCatalog = FakeCatalog(books: [
    FakeCatalog.Book(
      id: "alpha", title: "Alpha",
      tracks: [track("one", fileName: "one.mp3"), track("two", fileName: "two.mp3")]),
    FakeCatalog.Book(id: "beta", title: "Beta", tracks: [track("one", fileName: "one.mp3")]),
  ])

  /// One book of the second source, "Gamma", with one chapter.
  static let secondCatalog = FakeCatalog(books: [
    FakeCatalog.Book(id: "gamma", title: "Gamma", tracks: [track("one", fileName: "one.mp3")])
  ])

  static func fake(_ id: String, _ catalog: FakeCatalog, listsCollections: Bool = true)
    -> FakeSource
  {
    FakeSource(id: SourceID(rawValue: id), catalog: catalog, listsCollections: listsCollections)
  }

  /// The key of the book `id` of a fake source.
  static func key(_ id: String) -> CollectionKey {
    CollectionKey(rawValue: "fake:\(id)")
  }

  static let start = Date(timeIntervalSince1970: 1_800_000_000)
}

/// A clock whose time the test sets.
final class TestClock: Sendable {
  private let time: Mutex<Date>

  init(_ time: Date = LibraryTestSupport.start) {
    self.time = Mutex(time)
  }

  func now() -> Date {
    time.withLock { $0 }
  }

  func set(_ date: Date) {
    time.withLock { $0 = date }
  }
}

/// The calls that join a listing which another call started, as the library reports them.
final class JoinLog: Sendable {
  let joins: AsyncStream<Void>
  private let continuation: AsyncStream<Void>.Continuation

  init() {
    (joins, continuation) = AsyncStream<Void>.makeStream()
  }

  /// What the library calls at each join.
  var report: @Sendable () -> Void {
    { [continuation] in continuation.yield() }
  }
}

/// What came first: the second call joined the listing in progress, or it asked the source again.
enum SecondCall: Equatable {
  case joined
  case askedTheSource
}

extension LibraryTestSupport {
  /// Waits until the second call joins the listing in progress or reaches the closed gate of
  /// `kind` of `fake` as a second call. Throws when the task is cancelled, as by the time limit
  /// of the test.
  static func secondCall(
    of log: JoinLog, or fake: FakeSource, at kind: FakeSource.Call
  ) async throws -> SecondCall {
    try await withThrowingTaskGroup(of: SecondCall?.self) { group in
      group.addTask {
        for await _ in log.joins {
          return .joined
        }
        return nil
      }
      group.addTask {
        try await fake.waitUntilWaiting(2, for: kind)
        return .askedTheSource
      }
      defer { group.cancelAll() }
      while let result = try await group.next() {
        if let result {
          return result
        }
      }
      throw CancellationError()
    }
  }
}

/// A source that hands every call to a `FakeSource`, so its gate and its failures see them, and
/// counts every call, so that a test knows how often the library asked.
final class CountingSource: MediaSource {
  let base: FakeSource
  private let counts = Mutex<[String: Int]>([:])

  init(_ base: FakeSource) {
    self.base = base
  }

  var id: SourceID {
    counted("id")
    return base.id
  }

  var capabilities: SourceCapabilities {
    counted("capabilities")
    return base.capabilities
  }

  /// How many calls of `method` the source got, those that wait at a gate included.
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
    return try await base.tracks(in: collection)
  }

  func open(_ track: TrackRef) async throws(SourceError) -> any MediaStream {
    counted("open")
    return try await base.open(track)
  }
}

/// The titles of `books`, in their order.
func titles(_ books: [Book]) -> [String] {
  books.map(\.collection.title)
}
