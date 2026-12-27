import Foundation
import SourceAPI
import Testing

@testable import SourceFake

/// The gate of a `FakeSource`: calls of a kind wait at their start until the test opens it; a
/// waiting call whose task is cancelled throws `cancelled` at once (MS-4, second sentence); the
/// test learns that a call waits without a `sleep`; no continuation is left waiting or resumed
/// twice. Spec E-02, "The fake source", C6.
///
/// Every wait here ends by an event. A call that should end and does not is caught by the time
/// limit: `ControlTestSupport.result` opens the gate when the test is cancelled, so the call ends
/// with its value and the test fails instead of hanging.
@Suite(.timeLimit(.minutes(1))) struct FakeGateTests {
  typealias Support = ControlTestSupport

  /// Each kind of call waits at a closed gate, is counted as waiting, and ends as it would without
  /// the gate once the gate opens.
  @Test(arguments: FakeSource.Call.allCases)
  func aGatedCallWaitsUntilTheGateOpensAndThenEnds(kind: FakeSource.Call) async throws {
    let source = Support.standard()
    let stream = try await source.open(Support.soundCheck)
    let expected = await FakeFailureTests.outcome(of: kind, on: source, stream: stream)
    source.closeGate(for: kind)

    let task = Support.start { () async throws in
      if let error = await FakeFailureTests.outcome(of: kind, on: source, stream: stream) {
        throw error
      }
    }
    try await source.waitUntilWaiting(1, for: kind)

    #expect(source.waitingCallCount(for: kind) == 1)
    source.openGate(for: kind)
    let result = await Support.result(of: task, openingOnCancel: kind, of: source)
    #expect(Support.error(of: result) == expected)
    #expect(source.waitingCallCount(for: kind) == 0)
  }

  @Test func aGatedCallReturnsItsValueAndOtherKindsPassMeanwhile() async throws {
    let source = Support.standard()
    source.closeGate(for: .collections)

    let task = Support.start { try await source.collections().map(\.title).prefix(2).map { $0 } }
    try await source.waitUntilWaiting(1, for: .collections)

    #expect(try await source.tracks(in: CollectionRef(rawValue: "sound-check")).count == 1)
    #expect(try await source.open(Support.soundCheck).size == 240_000)
    #expect(source.waitingCallCount(for: .collections) == 1)
    source.openGate(for: .collections)
    #expect(
      await Support.result(of: task, openingOnCancel: .collections, of: source)
        == .success(["Sound check", "Twelve hours"]))
    #expect(source.waitingCallCount(for: .collections) == 0)
  }

  /// One opening releases every waiting call; calls pass while the gate is open; once it is closed
  /// again, a call waits again.
  @Test func anOpeningReleasesEveryWaitingCallUntilTheGateClosesAgain() async throws {
    let source = Support.standard()
    let ref = CollectionRef(rawValue: "twelve-hours")
    source.closeGate(for: .collection)

    let tasks = (0..<3).map { _ in Support.start { try await source.collection(ref).title } }
    try await source.waitUntilWaiting(3, for: .collection)
    #expect(source.waitingCallCount(for: .collection) == 3)

    source.openGate(for: .collection)
    for task in tasks {
      #expect(
        await Support.result(of: task, openingOnCancel: .collection, of: source)
          == .success("Twelve hours"))
    }
    #expect(try await source.collection(ref).title == "Twelve hours")
    #expect(source.waitingCallCount(for: .collection) == 0)

    source.closeGate(for: .collection)
    let late = Support.start { try await source.collection(ref).title }
    try await source.waitUntilWaiting(1, for: .collection)
    #expect(source.waitingCallCount(for: .collection) == 1)
    source.openGate(for: .collection)
    #expect(
      await Support.result(of: late, openingOnCancel: .collection, of: source)
        == .success("Twelve hours"))
  }

  /// The gate stays closed: only the cancellation can end the call, and it ends at once with
  /// `cancelled`. The other call that waits keeps waiting until the gate opens.
  @Test func aWaitingCallWhoseTaskIsCancelledThrowsCancelledBeforeTheGateOpens() async throws {
    let source = Support.standard()
    source.closeGate(for: .open)
    let cancelled = Support.start { try await source.open(Support.soundCheck).size }
    let kept = Support.start { try await source.open(Support.soundCheck).size }
    try await source.waitUntilWaiting(2, for: .open)

    cancelled.cancel()

    #expect(
      await Support.result(of: cancelled, openingOnCancel: .open, of: source)
        == .failure(.cancelled))
    #expect(source.waitingCallCount(for: .open) == 1)
    source.openGate(for: .open)
    #expect(await Support.result(of: kept, openingOnCancel: .open, of: source) == .success(240_000))
    #expect(source.waitingCallCount(for: .open) == 0)
  }

  /// A cancellation after the call has passed the gate does not reach it: the call has its value.
  @Test func aCancellationAfterTheOpeningChangesNothing() async throws {
    let source = Support.standard()
    source.closeGate(for: .tracks)
    let task = Support.start {
      try await source.tracks(in: CollectionRef(rawValue: "sound-check")).count
    }
    try await source.waitUntilWaiting(1, for: .tracks)

    source.openGate(for: .tracks)
    let result = await Support.result(of: task, openingOnCancel: .tracks, of: source)
    task.cancel()

    #expect(result == .success(1))
    #expect(source.waitingCallCount(for: .tracks) == 0)
  }

  /// The opening and the cancellation come at the same time, 200 times: every call ends once,
  /// with its value or with `cancelled`. A second resume of a continuation would stop the test
  /// process; a missing one would hang the call until the time limit.
  @Test func aCallEndsOnceWhenTheOpeningAndTheCancellationComeTogether() async throws {
    var ends: [Result<Int64, SourceError>] = []
    for _ in 0..<200 {
      let source = Support.standard()
      source.closeGate(for: .open)
      let task = Support.start { try await source.open(Support.soundCheck).size }
      try await source.waitUntilWaiting(1, for: .open)

      await withTaskGroup { group in
        group.addTask { task.cancel() }
        group.addTask { source.openGate(for: .open) }
      }

      ends.append(await Support.result(of: task, openingOnCancel: .open, of: source))
      #expect(source.waitingCallCount(for: .open) == 0)
    }
    #expect(ends.allSatisfy { $0 == .success(240_000) || $0 == .failure(.cancelled) })
  }

  /// The cancellation comes while the call is on its way to the gate, 200 times, and the gate
  /// never opens: every call ends with `cancelled`, whether the cancellation came before the call
  /// started, before it reached the gate or while it waited.
  @Test func aCallCancelledOnItsWayToTheGateThrowsCancelled() async throws {
    for _ in 0..<200 {
      let source = Support.standard()
      source.closeGate(for: .read)
      let stream = try await source.open(Support.soundCheck)
      let task = Support.start { try await stream.read(at: 0, maxLength: 16).count }

      task.cancel()

      #expect(
        await Support.result(of: task, openingOnCancel: .read, of: source) == .failure(.cancelled))
      #expect(source.waitingCallCount(for: .read) == 0)
    }
  }

  /// The gate itself, called from a task that is cancelled before it: the cancellation handler
  /// runs before the call reaches the lock, finds nothing to resume, and the call sees the
  /// cancellation under the lock and does not wait.
  @Test func theGateDoesNotHoldACallWhoseTaskWasCancelledBefore() async throws {
    let source = Support.standard()
    source.closeGate(for: .open)

    let task = Task { () async -> SourceError? in
      withUnsafeCurrentTask { $0?.cancel() }
      do throws(SourceError) {
        try await source.passGate(.open)
        return nil
      } catch {
        return error
      }
    }
    let error = await Support.value(of: task) { source.openGate(for: .open) }

    #expect(error == .cancelled)
    #expect(source.waitingCallCount(for: .open) == 0)
  }

  @Test func aCallPassesAnOpenGateAndAGateThatWasNeverClosed() async throws {
    let source = Support.standard()
    #expect(try await source.collections().count == 14)
    source.closeGate(for: .collections)
    source.openGate(for: .collections)
    #expect(try await source.collections().count == 14)
    source.openGate(for: .tracks)
    #expect(try await source.tracks(in: CollectionRef(rawValue: "sound-check")).count == 1)
  }

  // MARK: - Waiting for waiting calls

  @Test func aWaitForCallsThatAlreadyWaitReturnsAtOnce() async throws {
    let source = Support.standard()
    try await source.waitUntilWaiting(0, for: .open)
    source.closeGate(for: .open)
    let task = Support.start { try await source.open(Support.soundCheck).size }
    try await source.waitUntilWaiting(1, for: .open)

    try await source.waitUntilWaiting(1, for: .open)
    try await source.waitUntilWaiting(0, for: .open)

    source.openGate(for: .open)
    #expect(await Support.result(of: task, openingOnCancel: .open, of: source) == .success(240_000))
  }

  /// A wait for more calls than ever come ends when its own task is cancelled while it is
  /// registered: with `CancellationError`, and its registration is gone.
  @Test func aWaitForCallsEndsWhenItsTaskIsCancelled() async throws {
    let source = Support.standard()
    source.closeGate(for: .open)
    let call = Support.start { try await source.open(Support.soundCheck).size }
    try await source.waitUntilWaiting(1, for: .open)

    let wait = Self.wait(for: 2, of: .open, on: source)
    #expect(await source.waitUntilWatched(1, for: .open))
    #expect(source.watcherCount(for: .open) == 1)
    wait.cancel()

    // A wait that missed its cancellation would end only with a second waiting call.
    #expect(
      await Support.value(of: wait) { Task { _ = try? await source.open(Support.soundCheck) } })
    #expect(source.watcherCount(for: .open) == 0)
    source.openGate(for: .open)
    #expect(await Support.result(of: call, openingOnCancel: .open, of: source) == .success(240_000))
  }

  /// A wait from a task that is cancelled before it starts ends with `CancellationError` and
  /// never registers.
  @Test func aWaitFromACancelledTaskEndsWithoutRegistering() async throws {
    let source = Support.standard()
    source.closeGate(for: .open)
    let call = Support.start { try await source.open(Support.soundCheck).size }
    try await source.waitUntilWaiting(1, for: .open)

    let wait = Task { () async -> Bool in
      withUnsafeCurrentTask { $0?.cancel() }
      do {
        try await source.waitUntilWaiting(2, for: .open)
        return false
      } catch {
        return true
      }
    }

    #expect(
      await Support.value(of: wait) { Task { _ = try? await source.open(Support.soundCheck) } })
    #expect(source.watcherCount(for: .open) == 0)
    source.openGate(for: .open)
    #expect(await Support.result(of: call, openingOnCancel: .open, of: source) == .success(240_000))
  }

  /// A registered wait for two calls of one kind is not ended by a call of another kind that
  /// arrives at its gate, and ends when the second call of its kind arrives.
  @Test func aWaitCountsOnlyTheCallsOfItsKind() async throws {
    let source = Support.standard()
    source.closeGate(for: .open)
    source.closeGate(for: .tracks)
    let first = Support.start { try await source.open(Support.soundCheck).size }
    try await source.waitUntilWaiting(1, for: .open)
    let wait = Self.wait(for: 2, of: .open, on: source)
    #expect(await source.waitUntilWatched(1, for: .open))

    let other = Support.start {
      try await source.tracks(in: CollectionRef(rawValue: "sound-check")).count
    }
    try await source.waitUntilWaiting(1, for: .tracks)
    #expect(source.watcherCount(for: .open) == 1)
    #expect(source.waitingCallCount(for: .open) == 1)

    let second = Support.start { try await source.open(Support.twelveHours).size }

    #expect(await Support.value(of: wait) { wait.cancel() } == false)
    #expect(source.watcherCount(for: .open) == 0)
    source.openGate(for: .open)
    source.openGate(for: .tracks)
    #expect(
      await Support.result(of: first, openingOnCancel: .open, of: source) == .success(240_000))
    #expect(
      await Support.result(of: second, openingOnCancel: .open, of: source)
        == .success(345_600_000))
    #expect(await Support.result(of: other, openingOnCancel: .tracks, of: source) == .success(1))
  }

  // MARK: - Helpers

  /// A task that waits until `count` calls of `kind` wait, and ends with true when that wait
  /// threw `CancellationError`, false when it returned.
  static func wait(for count: Int, of kind: FakeSource.Call, on source: FakeSource) -> Task<
    Bool, Never
  > {
    Task {
      do {
        try await source.waitUntilWaiting(count, for: kind)
        return false
      } catch {
        return true
      }
    }
  }
}
