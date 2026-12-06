import AVFoundation
import Foundation
import SourceAPI
import SourceFake
import Testing

@testable import PlayerCore

/// What the tests of the minimal player share. Every player they make has the volume 0, so a run
/// makes no sound (spec E-02, "Decisions", 2026-11-29), and every wait ends at an event or at a
/// time limit, never after a `sleep`.
enum PlayerTestSupport {
  /// The longest a test waits for one event.
  static let limit = Duration.seconds(10)

  static let soundCheck = TrackRef(rawValue: "sound-check/scale")
  static let twelveHours = TrackRef(rawValue: "twelve-hours/twelve-hours")
  /// 42 frames of the test sound once: 8,064 bytes, 1.008 seconds.
  static let oneSecond = TrackRef(rawValue: "short/one-second")
  static let unknownType = TrackRef(rawValue: "unknown/track")

  static let twelveHoursSize: Int64 = 345_600_000
  /// The offset of the 12-hour track from which a test holds its reads: 4,000,000 bytes, more
  /// than eight minutes of sound, so the player plays before it reaches a held read, and it
  /// reaches one while it reads ahead.
  static let heldFrom: Int64 = 4_000_000

  /// The standard catalog with two more books: a track of 42 frames, and a track of a type the
  /// system does not know.
  static let catalog = FakeCatalog(
    books: FakeCatalog.standard.books + [
      FakeCatalog.Book(
        id: "short", title: "Short",
        tracks: [
          FakeCatalog.Track(
            id: "one-second", title: "One second", fileName: "one-second.mp3",
            mimeType: "audio/mpeg", content: FakeCatalog.Content(frames: 42))
        ]),
      FakeCatalog.Book(
        id: "unknown", title: "Unknown",
        tracks: [
          FakeCatalog.Track(
            id: "track", title: "Track", fileName: "chapter-01.xyzq",
            mimeType: "audio/x-clam-unknown", content: FakeCatalog.Content(frames: 42))
        ]),
    ])

  static func fakeSource() -> FakeSource {
    FakeSource(id: SourceID(rawValue: "fake"), catalog: catalog)
  }

  /// The listed track of `ref`.
  static func track(_ ref: TrackRef, of source: any MediaSource) async throws -> MediaTrack {
    let book = CollectionRef(rawValue: String(ref.rawValue.split(separator: "/")[0]))
    return try #require(try await source.tracks(in: book).first { $0.ref == ref })
  }

  /// The reads of `track` in the log of `source`.
  static func reads(of track: TrackRef, in source: FakeSource) -> [FakeRead] {
    source.reads.filter { $0.track == track }
  }

  /// The bytes the reads of `track` returned, by the log of `source`.
  static func bytesReturned(for track: TrackRef, in source: FakeSource) -> Int64 {
    reads(of: track, in: source).reduce(0) { sum, read in
      if case .returned(let count) = read.outcome {
        return sum + Int64(count)
      }
      return sum
    }
  }
}

/// The test did not see what it waited for within its time limit.
struct TimedOut: Error, CustomStringConvertible {
  let what: String
  /// How long the test waited.
  let waited: Duration
  /// How much of `waited` the whole test process stood still (`Heartbeat`).
  let stood: Duration
  /// How long after its deadline the wait ended: the time the waiter could not run, as when the
  /// main actor is blocked while the rest of the process runs.
  let late: Duration

  var description: String {
    "Timed out waiting for \(what) after \(Self.seconds(waited)); the test process stood still"
      + " \(Self.seconds(stood)) of it, and the wait ended \(Self.seconds(late)) after its deadline"
  }

  private static func seconds(_ duration: Duration) -> String {
    duration.formatted(.units(allowed: [.seconds], fractionalPart: .show(length: 1)))
  }
}

/// The end of a wait: its limit after its start, plus the time the whole test process stood still
/// in between. A runner of GitHub Actions has stopped the process of the tests for about 30
/// seconds (#107, the `compat` job of PR #119, twice; the second time every test in flight, also
/// the ones that touch neither the main actor nor AVFoundation, took that much longer). Such a
/// stop is not the player's time. A block of the main actor alone is: the heartbeat goes on, and
/// the wait fails at its limit.
struct WaitDeadline: Sendable {
  let start: ContinuousClock.Instant
  let limit: Duration

  init(_ limit: Duration) {
    Heartbeat.shared.start()
    start = .now
    self.limit = limit
  }

  /// How long the process stood still since the start.
  var stood: Duration { Heartbeat.shared.stood(since: start) }

  /// When the wait ends, as known now.
  var instant: ContinuousClock.Instant { start + limit + stood }

  var hasPassed: Bool { ContinuousClock.now >= instant }

  /// The error of the wait for `what`, once it has passed.
  func timedOut(waitingFor what: String) -> TimedOut {
    let now = ContinuousClock.now
    let stood = self.stood
    return TimedOut(
      what: what, waited: now - start, stood: stood, late: now - (start + limit + stood))
  }
}

/// The ticks of a heartbeat, and the parts of the gaps between them in which the process stood
/// still. A tick comes every `interval`; a gap longer than `threshold` counts, less one interval.
struct StallLedger: Sendable {
  static let interval = Duration.milliseconds(50)
  static let threshold = Duration.seconds(1)

  private(set) var lastTick: ContinuousClock.Instant
  private var stalls: [Range<ContinuousClock.Instant>] = []

  init(start: ContinuousClock.Instant) {
    lastTick = start
  }

  mutating func tick(at now: ContinuousClock.Instant) {
    if now - lastTick > Self.threshold {
      stalls.append(lastTick + Self.interval..<now)
    }
    lastTick = now
  }

  /// How long the process stood still between `start` and `now`; the gap since the last tick
  /// counts too, once it is too long.
  func stood(from start: ContinuousClock.Instant, to now: ContinuousClock.Instant) -> Duration {
    var all = stalls
    if now - lastTick > Self.threshold {
      all.append(lastTick + Self.interval..<now)
    }
    return all.reduce(Duration.zero) { total, stall in
      let from = max(stall.lowerBound, start)
      let to = min(stall.upperBound, now)
      return from < to ? total + (to - from) : total
    }
  }
}

/// A timer on a queue of its own that ticks every 50 ms, so the waits of the tests know when the
/// whole process stood still. A blocked main actor does not stop it.
///
/// `@unchecked Sendable`: the timer is set up and resumed once, under the lock of `started`, and
/// never touched after; the ledger is behind its lock.
final class Heartbeat: @unchecked Sendable {
  static let shared = Heartbeat()

  private let ledger = TestLocked(StallLedger(start: .now))
  private let started = TestLocked(false)
  private let timer = DispatchSource.makeTimerSource(
    queue: DispatchQueue(label: "PlayerCoreTests.heartbeat", qos: .userInitiated))

  private init() {}

  /// Starts the ticks, once.
  func start() {
    started.withLock { started in
      guard !started else {
        return
      }
      started = true
      let ledger = self.ledger
      ledger.withLock { $0 = StallLedger(start: .now) }
      timer.schedule(deadline: .now(), repeating: .milliseconds(50), leeway: .milliseconds(10))
      timer.setEventHandler {
        ledger.withLock { $0.tick(at: .now) }
      }
      timer.resume()
    }
  }

  /// How long the process stood still since `start`.
  func stood(since start: ContinuousClock.Instant) -> Duration {
    ledger.withLock { $0.stood(from: start, to: .now) }
  }
}

/// Everything a `MinimalPlayer` yields from `states()`, read one after the other by the test.
@MainActor
final class StateRecorder {
  /// Every state yielded so far, the current one at the start first.
  private(set) var seen: [MinimalPlayer.State] = []
  /// How many of `seen` the test has read with `next()`.
  private var cursor = 0
  private var waiter: (id: Int, continuation: CheckedContinuation<Void, Never>)?
  private var lastWaiterID = 0

  init(_ player: MinimalPlayer) {
    let states = player.states()
    Task { [weak self] in
      for await state in states {
        self?.record(state)
      }
    }
  }

  /// The next state the test has not read yet. Throws `TimedOut` when none comes within `limit`
  /// (`WaitDeadline`).
  func next(within limit: Duration = PlayerTestSupport.limit) async throws -> MinimalPlayer.State {
    try await next(by: WaitDeadline(limit))
  }

  /// Reads states until `state` comes, and returns those read on the way, `state` last. Throws
  /// `TimedOut` when they do not come within `limit` (`WaitDeadline`).
  @discardableResult
  func next(
    until state: MinimalPlayer.State, within limit: Duration = PlayerTestSupport.limit
  ) async throws -> [MinimalPlayer.State] {
    let deadline = WaitDeadline(limit)
    var read: [MinimalPlayer.State] = []
    while read.last != state {
      read.append(try await next(by: deadline))
    }
    return read
  }

  private func next(by deadline: WaitDeadline) async throws -> MinimalPlayer.State {
    while cursor >= seen.count {
      guard !deadline.hasPassed else {
        throw deadline.timedOut(waitingFor: "the state after \(seen)")
      }
      await change(before: deadline.instant)
    }
    defer { cursor += 1 }
    return seen[cursor]
  }

  /// The states yielded that the test has not read.
  var unread: [MinimalPlayer.State] { Array(seen[cursor...]) }

  private func record(_ state: MinimalPlayer.State) {
    seen.append(state)
    wake(nil)
  }

  /// Returns at the next state, or at `deadline`.
  private func change(before deadline: ContinuousClock.Instant) async {
    lastWaiterID += 1
    let id = lastWaiterID
    await withCheckedContinuation { continuation in
      waiter = (id, continuation)
      Task { [weak self] in
        try? await Task.sleep(until: deadline)
        self?.wake(id)
      }
    }
  }

  /// Resumes the waiter: any one when `id` is nil, else only the one with `id`.
  private func wake(_ id: Int?) {
    guard let waiter, id == nil || waiter.id == id else {
      return
    }
    self.waiter = nil
    waiter.continuation.resume()
  }
}

/// A condition other tasks change: a test waits until it holds, or until its time limit.
final class Condition: Sendable {
  private let waiters = TestLocked<[Int: CheckedContinuation<Void, Never>]>([:])
  private let lastID = TestLocked(0)

  /// Wakes every waiter, which checks its condition again. Called after every change.
  func changed() {
    let all = waiters.withLock { waiters in
      defer { waiters.removeAll() }
      return Array(waiters.values)
    }
    for waiter in all {
      waiter.resume()
    }
  }

  /// Returns when `holds` is true, checked at once and after every `changed()`. Throws `TimedOut`
  /// when it is still false after `limit` (`WaitDeadline`).
  func wait(
    for what: String, within limit: Duration = PlayerTestSupport.limit,
    until holds: @escaping @Sendable () -> Bool
  ) async throws {
    let wait = WaitDeadline(limit)
    while !holds() {
      guard !wait.hasPassed else {
        throw wait.timedOut(waitingFor: what)
      }
      let deadline = wait.instant
      let id = lastID.withLock { id in
        id += 1
        return id
      }
      await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
        // Checked under the lock of the waiters: a change made after the check calls `changed()`
        // after this block, and finds the waiter.
        let now = waiters.withLock { waiters in
          if holds() {
            return true
          }
          waiters[id] = continuation
          return false
        }
        if now {
          continuation.resume()
        } else {
          Task {
            try? await Task.sleep(until: deadline)
            self.waiters.withLock { $0.removeValue(forKey: id) }?.resume()
          }
        }
      }
    }
  }
}

/// A source that hands every call to a `FakeSource`, so its log, its gate and its failures see
/// them, and wraps every stream it opens. Through the wrapped streams it learns of every read
/// asked for and of every stream released, after which no read of it can start; and it can make
/// the reads of a track fail, return zeros, or wait from an offset on until their task is
/// cancelled, as a storage that does not answer does.
struct TrackedSource: MediaSource {
  let base: FakeSource
  /// What the streams report.
  let tracking = Tracking()
  /// The errors of the reads of a track, in order; the last one repeats. No entry: the reads go
  /// to `base`.
  let failingReads: [TrackRef: [SourceError]]
  /// The tracks whose reads return as many zero bytes as `base` returns bytes: no sound.
  let zeroedReads: Set<TrackRef>
  /// For a track, the offset from which on its reads wait in the hold of `tracking` until their
  /// task is cancelled, and never reach `base`.
  let heldReads: [TrackRef: Int64]

  init(
    base: FakeSource, failingReads: [TrackRef: [SourceError]] = [:],
    zeroedReads: Set<TrackRef> = [], heldReads: [TrackRef: Int64] = [:]
  ) {
    self.base = base
    self.failingReads = failingReads
    self.zeroedReads = zeroedReads
    self.heldReads = heldReads
  }

  var id: SourceID { base.id }
  var capabilities: SourceCapabilities { base.capabilities }

  func states() -> AsyncStream<SourceState> { base.states() }

  func submit(_ answers: [AuthFieldKind: String], to form: AuthForm.ID) async throws(SourceError) {
    try await base.submit(answers, to: form)
  }

  func signOut() async throws(SourceError) {
    try await base.signOut()
  }

  func collection(at locator: String) async throws(SourceError) -> MediaCollection {
    try await base.collection(at: locator)
  }

  func collection(_ ref: CollectionRef) async throws(SourceError) -> MediaCollection {
    try await base.collection(ref)
  }

  func collections() async throws(SourceError) -> [MediaCollection] {
    try await base.collections()
  }

  func tracks(in collection: CollectionRef) async throws(SourceError) -> [MediaTrack] {
    try await base.tracks(in: collection)
  }

  func open(_ track: TrackRef) async throws(SourceError) -> any MediaStream {
    TrackedStream(
      base: try await base.open(track), track: track, tracking: tracking,
      errors: failingReads[track], zeroed: zeroedReads.contains(track),
      heldFrom: heldReads[track])
  }

  /// How many streams of `track` were released.
  func releaseCount(of track: TrackRef) -> Int {
    tracking.releaseCount(of: track)
  }

  /// Returns when `count` streams of `track` were released; throws `TimedOut` after `limit`.
  func waitUntilReleased(
    _ count: Int = 1, of track: TrackRef, within limit: Duration = PlayerTestSupport.limit
  ) async throws {
    let tracking = self.tracking
    try await tracking.changes.wait(
      for: "\(count) streams of \(track.rawValue) released", within: limit
    ) {
      tracking.releaseCount(of: track) >= count
    }
  }
}

/// The reads of a `TrackedSource` up to a moment, taken right after a command returned, so the
/// test can say what was read after it.
struct ReadsMark {
  let source: TrackedSource
  let attempts: Int
  let reads: Int

  init(_ source: TrackedSource) {
    self.source = source
    attempts = source.tracking.attempts.count
    reads = source.base.reads.count
  }

  /// True when every read of `track` asked for after the mark came from a task that was
  /// cancelled already, and every such read that reached the fake source threw `cancelled`: a
  /// read the adapter had decided on before the command, which ends in its cancelled task. No
  /// read started after the command reads a byte. Usually there is none at all.
  func readsOfCancelledTasksOnly(of track: TrackRef) -> Bool {
    let laterAttempts = source.tracking.attempts.dropFirst(attempts).filter { $0.track == track }
    let laterReads = source.base.reads.dropFirst(reads).filter { $0.track == track }
    return laterAttempts.allSatisfy(\.cancelled)
      && laterReads.allSatisfy { $0.outcome == .failed(.cancelled) }
  }
}

/// A read that a stream of `TrackedSource` was asked for.
struct ReadAttempt: Equatable, Sendable {
  let track: TrackRef
  let offset: Int64
  /// Whether the task that asked for it was cancelled already.
  let cancelled: Bool
}

/// What the streams of a `TrackedSource` report, and the reads they hold.
final class Tracking: Sendable {
  /// Changed at every report and at every change of the hold.
  let changes = Condition()
  private let state = TestLocked(State())

  private struct State {
    var attempts: [ReadAttempt] = []
    var released: [TrackRef] = []
    var held: [Int: CheckedContinuation<Void, Never>] = [:]
    var lastHoldID = 0
  }

  /// Every read asked for, in order.
  var attempts: [ReadAttempt] { state.withLock { $0.attempts } }

  /// How many reads wait in the hold now.
  var heldCount: Int { state.withLock { $0.held.count } }

  func releaseCount(of track: TrackRef) -> Int {
    state.withLock { $0.released.count { $0 == track } }
  }

  func attempted(_ attempt: ReadAttempt) {
    state.withLock { $0.attempts.append(attempt) }
    changes.changed()
  }

  func released(_ track: TrackRef) {
    state.withLock { $0.released.append(track) }
    changes.changed()
  }

  /// Returns when at least `count` reads wait in the hold; throws `TimedOut` after `limit`.
  func waitUntilHeld(_ count: Int = 1, within limit: Duration = PlayerTestSupport.limit)
    async throws
  {
    try await changes.wait(for: "\(count) reads held", within: limit) {
      self.heldCount >= count
    }
  }

  /// Waits until the task is cancelled, and throws `cancelled` then. The cancellation takes the
  /// read out of the hold at once, in the call that cancels the task.
  func hold() async throws(SourceError) {
    let id = state.withLock { state in
      state.lastHoldID += 1
      return state.lastHoldID
    }
    await withTaskCancellationHandler {
      await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
        // Cancelled before this point: the handler found nothing to resume, so it ends here.
        // Cancelled after it: the handler, which runs after the flag is set, finds the read.
        let cancelled = state.withLock { state in
          if Task.isCancelled {
            return true
          }
          state.held[id] = continuation
          return false
        }
        if cancelled {
          continuation.resume()
        }
        changes.changed()
      }
    } onCancel: {
      state.withLock { $0.held.removeValue(forKey: id) }?.resume()
      changes.changed()
    }
    throw .cancelled
  }
}

/// A stream of `TrackedSource`: it reads through the stream of the fake source, fails with the
/// errors given, returns zeros or holds the read, and says when it is released.
final class TrackedStream: MediaStream {
  let base: any MediaStream
  private let track: TrackRef
  private let tracking: Tracking
  private let errors: [SourceError]?
  private let zeroed: Bool
  private let heldFrom: Int64?
  private let readCount = TestLocked(0)

  init(
    base: any MediaStream, track: TrackRef, tracking: Tracking, errors: [SourceError]?,
    zeroed: Bool, heldFrom: Int64?
  ) {
    self.base = base
    self.track = track
    self.tracking = tracking
    self.errors = errors
    self.zeroed = zeroed
    self.heldFrom = heldFrom
  }

  deinit {
    tracking.released(track)
  }

  var size: Int64 { base.size }
  var revision: TrackRevision { base.revision }
  var mimeType: String? { base.mimeType }

  func read(at offset: Int64, maxLength: Int) async throws(SourceError) -> Data {
    tracking.attempted(ReadAttempt(track: track, offset: offset, cancelled: Task.isCancelled))
    if let heldFrom, offset >= heldFrom {
      try await tracking.hold()
    }
    if let errors, let last = errors.last {
      let index = readCount.withLock { count in
        defer { count += 1 }
        return count
      }
      throw index < errors.count ? errors[index] : last
    }
    let bytes = try await base.read(at: offset, maxLength: maxLength)
    return zeroed ? Data(count: bytes.count) : bytes
  }
}
