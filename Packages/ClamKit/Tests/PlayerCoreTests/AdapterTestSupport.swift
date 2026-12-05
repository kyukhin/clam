import Foundation
import SourceAPI
import SourceFake
import Testing

@testable import PlayerCore

/// A loading request as the player would make it, for the tests of the stream adapter: it records
/// what the adapter does with it, in order. It stands in for `AVAssetResourceLoadingRequest`, which
/// a test cannot make (spec E-02, C8).
final class TestRequest: LoadingRequest, Sendable {
  /// What the adapter did with the request.
  enum Event: Equatable, Sendable {
    case contentInformation(ContentInformation)
    case bytes(Data)
    case finished
    case failed(StreamFailure)
    /// `finishLoading(with:)` with an error that is no `StreamFailure`: always a mistake.
    case failedWithAnotherError
  }

  let asksForContentInformation: Bool
  let allowedContentTypes: [String]?
  let requestedRange: RequestedRange?
  /// Runs on the queue of the adapter at every `respond(with:)`, before the bytes are recorded.
  private let onRespond: @Sendable (Data) -> Void
  private let state = TestLocked(State())
  private let ends: AsyncStream<Void>
  private let endsContinuation: AsyncStream<Void>.Continuation

  private struct State {
    var events: [Event] = []
    var callsOffTheQueue = 0
  }

  /// The queue the adapter has to call the request on, set by `start(_:on:)`.
  private let queue = TestLocked<DispatchQueue?>(nil)

  init(
    contentInformation: Bool = false, allowedContentTypes: [String]? = nil,
    range: RequestedRange? = nil, onRespond: @escaping @Sendable (Data) -> Void = { _ in }
  ) {
    self.asksForContentInformation = contentInformation
    self.allowedContentTypes = allowedContentTypes
    self.requestedRange = range
    self.onRespond = onRespond
    (ends, endsContinuation) = AsyncStream.makeStream(of: Void.self)
  }

  /// A request for bytes only: from `offset`, `length` of them.
  convenience init(
    offset: Int64, length: Int, onRespond: @escaping @Sendable (Data) -> Void = { _ in }
  ) {
    self.init(
      range: RequestedRange(offset: offset, length: length, toEnd: false), onRespond: onRespond)
  }

  var id: ObjectIdentifier { ObjectIdentifier(self) }

  /// Everything the adapter did with the request, in order.
  var events: [Event] { state.withLock { $0.events } }

  /// The bytes handed on, joined.
  var bytes: Data {
    events.reduce(into: Data()) { joined, event in
      if case .bytes(let part) = event {
        joined.append(part)
      }
    }
  }

  /// True until the adapter finishes the request, with or without an error. The stand-in is never
  /// cancelled by a player: a test cancels it through the adapter or the loader.
  var isOpen: Bool {
    !events.contains { event in
      switch event {
      case .finished, .failed, .failedWithAnotherError: true
      case .contentInformation, .bytes: false
      }
    }
  }

  /// How many calls the adapter made on another queue than its own; always 0.
  var callsOffTheQueue: Int { state.withLock { $0.callsOffTheQueue } }

  /// Returns when the request has been finished, with or without an error. A request that is
  /// never finished leaves the test to its time limit.
  func waitUntilEnded() async {
    for await _ in ends {
      return
    }
  }

  func setContentInformation(_ information: ContentInformation) {
    record(.contentInformation(information))
  }

  func respond(with data: Data) {
    onRespond(data)
    record(.bytes(data))
  }

  func finishLoading() {
    record(.finished)
    endsContinuation.yield()
  }

  func finishLoading(with error: any Error) {
    record((error as? StreamFailure).map(Event.failed) ?? .failedWithAnotherError)
    endsContinuation.yield()
  }

  func expect(queue: DispatchQueue) {
    self.queue.withLock { $0 = queue }
  }

  private func record(_ event: Event) {
    let expected = queue.withLock { $0 }
    let onQueue = expected.map { queue in
      // `dispatchPrecondition` would stop the test process; the count lets the test fail instead.
      DispatchQueue.getSpecific(key: AdapterTestSupport.queueKey) == ObjectIdentifier(queue)
    }
    state.withLock { state in
      state.events.append(event)
      if onQueue == false {
        state.callsOffTheQueue += 1
      }
    }
  }
}

/// What the owner of the adapter learns: every failure, in order.
final class FailureLog: Sendable {
  private let failures = TestLocked<[StreamFailure]>([])

  var all: [StreamFailure] { failures.withLock { $0 } }

  func record(_ failure: StreamFailure) {
    failures.withLock { $0.append(failure) }
  }
}

/// What the tests of the adapter share.
enum AdapterTestSupport {
  static let soundCheck = TrackRef(rawValue: "sound-check/scale")
  static let twelveHours = TrackRef(rawValue: "twelve-hours/twelve-hours")
  static let soundCheckSize: Int64 = 240_000
  static let twelveHoursSize: Int64 = 345_600_000
  static let readLimit = 262_144

  /// Marks the queue of every loader the tests make, so a request can tell whether it is called
  /// on it.
  static let queueKey = DispatchSpecificKey<ObjectIdentifier>()

  static func standardSource() -> FakeSource {
    FakeSource(id: SourceID(rawValue: "fake"), catalog: .standard)
  }

  /// A source of one book with one short track that has `fileName` and `mimeType`.
  static func source(fileName: String?, mimeType: String?) -> FakeSource {
    let track = FakeCatalog.Track(
      id: "track", title: "Track", fileName: fileName, mimeType: mimeType,
      content: FakeCatalog.Content(frames: 10))
    return FakeSource(
      id: SourceID(rawValue: "fake"),
      catalog: FakeCatalog(books: [FakeCatalog.Book(id: "book", title: "Book", tracks: [track])]))
  }

  /// The listed track of `ref` and its opened stream.
  static func open(_ ref: TrackRef, of source: FakeSource) async throws -> (
    MediaTrack, any MediaStream
  ) {
    let book = CollectionRef(rawValue: String(ref.rawValue.split(separator: "/")[0]))
    let track = try #require(try await source.tracks(in: book).first { $0.ref == ref })
    return (track, try await source.open(ref))
  }

  /// A loader of `stream` on a queue of its own, which reports to `failures`.
  static func loader(
    of stream: any MediaStream, track: MediaTrack, failures: FailureLog = FailureLog()
  ) -> StreamLoader {
    let queue = DispatchQueue(label: "PlayerCoreTests.loader")
    queue.setSpecific(key: queueKey, value: ObjectIdentifier(queue))
    return StreamLoader(stream: stream, track: track, queue: queue) { failures.record($0) }
  }

  /// Hands `request` to `loader` on its queue, as the resource loader does, and returns the task
  /// that feeds its range, or nil when the loader finished it at once.
  @discardableResult
  static func start(_ request: TestRequest, on loader: StreamLoader) -> Task<Void, Never>? {
    request.expect(queue: loader.queue)
    return loader.queue.sync { loader.start(request) }
  }

  /// Cancels `request` on the queue of `loader`, as the resource loader does.
  static func cancel(_ request: TestRequest, on loader: StreamLoader) {
    loader.queue.sync { loader.cancel(request.id) }
  }

  /// The value of `task`. When the test is cancelled first, which is what its time limit does,
  /// `onCancel` runs: it opens what holds the task, so the test fails instead of hanging.
  static func value(of task: Task<Void, Never>?, onCancel: @escaping @Sendable () -> Void = {})
    async
  {
    guard let task else {
      return
    }
    await withTaskCancellationHandler {
      await task.value
    } onCancel: {
      onCancel()
    }
  }

  /// The bytes of the fake source's track content from `offset`, `count` of them: the test sound
  /// repeated, as the fake serves it (spec E-02, "The fake source").
  static func expectedBytes(at offset: Int64, count: Int) throws -> Data {
    let sound = try TestSound.bytes()
    var bytes = Data(capacity: count)
    var position = Int(offset % Int64(sound.count))
    while bytes.count < count {
      let length = min(count - bytes.count, sound.count - position)
      bytes.append(sound[sound.startIndex + position..<sound.startIndex + position + length])
      position = 0
    }
    return bytes
  }

  /// The reads of `track` in the log of `source`: offset and length asked.
  static func reads(of track: TrackRef, in source: FakeSource) -> [Asked] {
    source.reads.filter { $0.track == track }.map { Asked(offset: $0.offset, length: $0.maxLength) }
  }
}

/// A read as the log of the fake source holds it: where it started and how much it asked for.
struct Asked: Equatable, CustomStringConvertible {
  let offset: Int64
  let length: Int

  var description: String { "\(offset)+\(length)" }
}

/// A value that tasks share, read and written only under a lock.
///
/// `@unchecked Sendable` is safe here: the one stored value is private, and the only way to it is
/// `withLock`, which holds the lock for the whole of the synchronous `body`.
final class TestLocked<Value>: @unchecked Sendable {
  private let lock = NSLock()
  private var value: Value

  init(_ value: Value) {
    self.value = value
  }

  func withLock<Result>(_ body: (inout Value) throws -> Result) rethrows -> Result {
    lock.lock()
    defer { lock.unlock() }
    return try body(&value)
  }
}
