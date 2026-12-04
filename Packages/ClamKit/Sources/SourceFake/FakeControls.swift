import Foundation
import SourceAPI

// The controls of `FakeSource`: methods beyond the contract, for tests only. The app target uses
// none of them. Spec E-02, "The fake source"; every control may run while other tasks call the
// source.

extension FakeSource {
  /// A kind of call that a failure or a gate names: one for each method of `MediaSource` and one
  /// for `MediaStream.read(at:maxLength:)`.
  public enum Call: Hashable, Sendable, CaseIterable {
    /// `collection(at:)`.
    case collectionAtLocator
    /// `collection(_:)`.
    case collection
    /// `collections()`.
    case collections
    /// `tracks(in:)`.
    case tracks
    /// `open(_:)`.
    case open
    /// `submit(_:to:)`.
    case submit
    /// `signOut()`.
    case signOut
    /// `read(at:maxLength:)` of a stream of the source.
    case read

    /// The calls that throw `authorizationRequired` while the source is not signed in (MS-9).
    var isContentCall: Bool {
      switch self {
      case .collectionAtLocator, .collection, .collections, .tracks, .open, .read: true
      case .submit, .signOut: false
      }
    }
  }

  // MARK: - Failures

  /// The next `times` calls of `kind` throw `error`, then the calls of `kind` succeed again. It
  /// replaces a failure set before for `kind`; the calls of other kinds are not touched. It does
  /// not count a call that throws `cancelled` (MS-4), nor a content call that MS-9 refuses while
  /// the source is not signed in: a set failure is a failure of the storage, which such a call
  /// does not reach. `submit` and `signOut()` are no content calls and throw it in any state.
  public func failNext(_ kind: Call, with error: SourceError, times: Int = 1) {
    precondition(times >= 1, "A failure needs at least one call to fail, not \(times)")
    state.withLock { $0.failures[kind] = Failure(error: error, remaining: times) }
  }

  /// The calls of `kind` no longer fail.
  public func clearFailure(_ kind: Call) {
    state.withLock { $0.failures[kind] = nil }
  }

  // MARK: - The gate

  /// From now on the calls of `kind` wait at their start, after the check of MS-4, until
  /// `openGate(for:)`. A waiting call whose task is cancelled throws `cancelled` at once.
  public func closeGate(for kind: Call) {
    state.withLock { _ = $0.closedGates.insert(kind) }
  }

  /// Releases every call of `kind` that waits, and lets later ones through until the gate is
  /// closed again.
  public func openGate(for kind: Call) {
    let released = state.withLock { state in
      state.closedGates.remove(kind)
      return state.takeWaiters(of: kind)
    }
    for waiter in released {
      waiter.resume(returning: true)
    }
  }

  /// How many calls of `kind` wait at the gate now.
  public func waitingCallCount(for kind: Call) -> Int {
    state.withLock { $0.waitingCount(of: kind) }
  }

  /// Returns as soon as at least `count` calls of `kind` wait at the gate, so a test knows that a
  /// call has reached it without a `sleep`. Throws `CancellationError` when its own task is
  /// cancelled first, for example by the time limit of a test.
  public func waitUntilWaiting(_ count: Int, for kind: Call) async throws(CancellationError) {
    let id = state.withLock { $0.newID() }
    let reached = await withTaskCancellationHandler {
      await withCheckedContinuation { (continuation: CheckedContinuation<Bool, Never>) in
        let now: Bool? = state.withLock { state in
          if state.waitingCount(of: kind) >= count {
            return true
          }
          if Task.isCancelled {
            return false
          }
          state.watchers[id] = Watcher(kind: kind, count: count, continuation: continuation)
          return nil
        }
        if let now {
          continuation.resume(returning: now)
        } else {
          for probe in reachedProbes() {
            probe.continuation.resume(returning: true)
          }
        }
      }
    } onCancel: {
      state.withLock { $0.watchers.removeValue(forKey: id) }?.continuation.resume(returning: false)
    }
    guard reached else {
      throw CancellationError()
    }
  }

  /// The probes of `waitUntilWatched` that the watchers registered now satisfy, taken out of the
  /// state.
  private func reachedProbes() -> [Watcher] {
    state.withLock { state in
      let reached = state.watchProbes.filter {
        state.watcherCount(of: $0.value.kind) >= $0.value.count
      }
      for probe in reached.keys {
        state.watchProbes[probe] = nil
      }
      return Array(reached.values)
    }
  }

  /// How many `waitUntilWaiting` calls for `kind` are registered and wait now. For the tests of
  /// the gate itself.
  func watcherCount(for kind: Call) -> Int {
    state.withLock { $0.watcherCount(of: kind) }
  }

  /// Returns as soon as at least `count` `waitUntilWaiting` calls for `kind` are registered, so a
  /// test of the gate knows that such a wait reached its continuation; false when its own task
  /// is cancelled first. For the tests of the gate itself.
  func waitUntilWatched(_ count: Int, for kind: Call) async -> Bool {
    let id = state.withLock { $0.newID() }
    return await withTaskCancellationHandler {
      await withCheckedContinuation { (continuation: CheckedContinuation<Bool, Never>) in
        let now: Bool? = state.withLock { state in
          if state.watcherCount(of: kind) >= count {
            return true
          }
          if Task.isCancelled {
            return false
          }
          state.watchProbes[id] = Watcher(kind: kind, count: count, continuation: continuation)
          return nil
        }
        if let now {
          continuation.resume(returning: now)
        }
      }
    } onCancel: {
      state.withLock { $0.watchProbes.removeValue(forKey: id) }?.continuation.resume(
        returning: false)
    }
  }

  /// Waits while the gate of `kind` is closed. Throws `cancelled` when the task is cancelled
  /// while it waits, whichever of the opening and the cancellation comes first; the continuation
  /// is resumed once, by the one that takes it out of the state under the lock.
  func passGate(_ kind: Call) async throws(SourceError) {
    guard state.withLock({ $0.closedGates.contains(kind) }) else {
      return
    }
    let id = state.withLock { $0.newID() }
    let passed = await withTaskCancellationHandler {
      await withCheckedContinuation { (continuation: CheckedContinuation<Bool, Never>) in
        // Cancelled before this point: the handler found nothing to resume, so it is resumed
        // here. Cancelled after it: the handler, which runs after the flag is set, takes the
        // lock after this block and finds the waiter.
        let (now, reachedWatchers): (Bool?, [Watcher]) = state.withLock { state in
          if Task.isCancelled {
            return (false, [])
          }
          if !state.closedGates.contains(kind) {
            return (true, [])
          }
          state.waiters[id] = Waiter(kind: kind, continuation: continuation)
          return (nil, state.takeReachedWatchers())
        }
        if let now {
          continuation.resume(returning: now)
        }
        for watcher in reachedWatchers {
          watcher.continuation.resume(returning: true)
        }
      }
    } onCancel: {
      state.withLock { $0.waiters.removeValue(forKey: id) }?.continuation.resume(returning: false)
    }
    guard passed else {
      throw .cancelled
    }
  }

  // MARK: - Content

  /// The track gets `content`: its key stays, its revision becomes that of `content` (ID-4,
  /// ID-5). A stream opened before throws `contentChanged` on its next read when the revision
  /// differs (MS-24); a new `open` serves `content`. Throws `notFound` when the source has no
  /// such track.
  public func changeContent(of track: TrackRef, to content: FakeCatalog.Content)
    throws(SourceError)
  {
    let ids = try Self.ids(of: track)
    try state.withLock { (state) throws(SourceError) in
      guard let changed = state.catalog.replacingContent(of: ids.track, in: ids.book, with: content)
      else {
        throw .notFound
      }
      state.catalog = changed
    }
  }

  /// The track is no longer listed and `open` throws `notFound` for it; a stream opened before
  /// throws `contentChanged` on its next read (MS-24). Throws `notFound` when the source has no
  /// such track.
  public func removeTrack(_ track: TrackRef) throws(SourceError) {
    let ids = try Self.ids(of: track)
    try state.withLock { (state) throws(SourceError) in
      guard let changed = state.catalog.removingTrack(ids.track, from: ids.book) else {
        throw .notFound
      }
      state.catalog = changed
    }
  }

  /// The book is no longer in `collections()`; `collection(at:)`, `collection(_:)` and
  /// `tracks(in:)` throw `notFound` for it, and so does `open` for its tracks. A stream of one
  /// of its tracks throws `contentChanged` on its next read. Throws `notFound` when the source
  /// has no such book.
  public func removeCollection(_ collection: CollectionRef) throws(SourceError) {
    try state.withLock { (state) throws(SourceError) in
      guard let changed = state.catalog.removingBook(collection.rawValue) else {
        throw .notFound
      }
      state.catalog = changed
    }
  }

  // MARK: - The session

  /// Ends the session from outside, as another device would: the state becomes
  /// `needsAuthorization` with the first form of the script again, as after `signOut()`
  /// (MS-11). A source without a script has no session, and nothing changes.
  public func endSession() {
    state.withLock { $0.endSession() }
    deliverStates()
  }

  // MARK: - The log of reads

  /// Every read of every stream of the source, in the order the reads started, also of reads
  /// that ran at the same time.
  public var reads: [FakeRead] {
    state.withLock { $0.reads }
  }
}

/// A read of a stream of a `FakeSource`, as its log holds it.
public struct FakeRead: Hashable, Sendable {
  /// How the read ended.
  public enum Outcome: Hashable, Sendable {
    /// The read has not ended yet: it waits at the gate, or computes its bytes.
    case running
    /// The read returned this many bytes.
    case returned(Int)
    /// The read threw this error.
    case failed(SourceError)
  }

  /// The ref of the track the stream was opened with.
  public let track: TrackRef
  /// The offset asked.
  public let offset: Int64
  /// The length asked.
  public let maxLength: Int
  /// How the read ended, or `running`.
  public internal(set) var outcome: Outcome

  public init(track: TrackRef, offset: Int64, maxLength: Int, outcome: Outcome) {
    self.track = track
    self.offset = offset
    self.maxLength = maxLength
    self.outcome = outcome
  }
}

/// A state to hand to some streams of `states()`.
struct StateDelivery: Sendable {
  let subscribers: [AsyncStream<SourceState>.Continuation]
  let state: SourceState
}

/// A failure that a control set for a kind of call.
struct Failure: Sendable {
  let error: SourceError
  var remaining: Int
}

/// A call that waits at a closed gate.
struct Waiter: Sendable {
  let kind: FakeSource.Call
  let continuation: CheckedContinuation<Bool, Never>
}

/// A test that waits until enough calls of a kind wait at the gate.
struct Watcher: Sendable {
  let kind: FakeSource.Call
  let count: Int
  let continuation: CheckedContinuation<Bool, Never>
}

/// Everything of a `FakeSource` that changes, kept under one lock.
struct FakeState: Sendable {
  /// The books the source serves now.
  var catalog: FakeCatalog
  /// The sign-in script, or nil for a source that never asks for authorization.
  let signIn: FakeSignIn?
  /// The index of the step whose form is current, or nil when the source is `ready`.
  var currentStep: Int?
  /// The continuations of the streams of `states()`, by an id of their own.
  var subscribers: [Int: AsyncStream<SourceState>.Continuation] = [:]
  /// The states not yet handed to their streams, in the order of the changes. They are yielded by
  /// `FakeSource.deliverStates()` after the lock is released, never under it.
  var pendingStates: [StateDelivery] = []
  var failures: [FakeSource.Call: Failure] = [:]
  var closedGates: Set<FakeSource.Call> = []
  var waiters: [Int: Waiter] = [:]
  var watchers: [Int: Watcher] = [:]
  /// The waits of the tests of the gate for registered watchers (`waitUntilWatched`).
  var watchProbes: [Int: Watcher] = [:]
  var reads: [FakeRead] = []
  private var lastID = 0

  init(catalog: FakeCatalog, signIn: FakeSignIn?) {
    self.catalog = catalog
    self.signIn = signIn
    self.currentStep = signIn == nil ? nil : 0
  }

  /// A new id for a waiter, a watcher or a subscriber.
  mutating func newID() -> Int {
    lastID += 1
    return lastID
  }

  // MARK: - Failures and the gate

  /// The error of the failure set for `kind`, counting the call, or nil.
  mutating func takeFailure(_ kind: FakeSource.Call) -> SourceError? {
    guard var failure = failures[kind] else {
      return nil
    }
    failure.remaining -= 1
    failures[kind] = failure.remaining > 0 ? failure : nil
    return failure.error
  }

  func waitingCount(of kind: FakeSource.Call) -> Int {
    waiters.values.count { $0.kind == kind }
  }

  func watcherCount(of kind: FakeSource.Call) -> Int {
    watchers.values.count { $0.kind == kind }
  }

  /// Takes the waiters of `kind` out of the state, in the order they came.
  mutating func takeWaiters(of kind: FakeSource.Call) -> [CheckedContinuation<Bool, Never>] {
    let ids = waiters.filter { $0.value.kind == kind }.keys.sorted()
    return ids.compactMap { waiters.removeValue(forKey: $0)?.continuation }
  }

  /// Takes out of the state the watchers whose count of waiting calls is reached.
  mutating func takeReachedWatchers() -> [Watcher] {
    let reached = watchers.filter { waitingCount(of: $0.value.kind) >= $0.value.count }
    for id in reached.keys {
      watchers[id] = nil
    }
    return Array(reached.values)
  }

  // MARK: - The session

  /// What `states()` yields now.
  var sourceState: SourceState {
    guard let signIn, let currentStep else {
      return .ready
    }
    return .needsAuthorization(signIn.steps[currentStep].form)
  }

  /// Moves the session to `step`. When the state changes, the new state is queued for every
  /// stream of `states()` that exists now, behind the changes made before it; the caller hands
  /// it on with `FakeSource.deliverStates()` once the lock is released (MS-7).
  mutating func moveSession(to step: Int?) {
    let before = sourceState
    currentStep = step
    let after = sourceState
    guard after != before else {
      return
    }
    pendingStates.append(StateDelivery(subscribers: Array(subscribers.values), state: after))
  }

  /// `needsAuthorization` with the first form again; nothing for a source without a script
  /// (MS-11).
  mutating func endSession() {
    if signIn != nil {
      moveSession(to: 0)
    }
  }

  /// Checks `answers` against the current form, by MS-10, and moves on when they are right.
  mutating func submit(_ answers: [AuthFieldKind: String], to formID: AuthForm.ID)
    throws(SourceError)
  {
    guard let signIn, let currentStep, signIn.steps[currentStep].form.id == formID else {
      throw .invalidRequest
    }
    let step = signIn.steps[currentStep]
    guard step.form.fields.allSatisfy({ answers[$0.kind] != nil }) else {
      throw .invalidRequest
    }
    if let wrong = step.form.fields.first(where: { answers[$0.kind] != step.answers[$0.kind] }) {
      throw .rejected(wrong.kind)
    }
    moveSession(to: currentStep + 1 < signIn.steps.count ? currentStep + 1 : nil)
  }
}
