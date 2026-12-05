import Foundation
import SourceAPI
import SourceFake
import Testing

@testable import PlayerCore

/// When the player cancels a request, the reading of its range stops: no read starts after the
/// cancel, the bytes of a read in flight are not handed on, the request is not finished and the
/// owner learns of no failure. Spec E-02, "The first part of the player", C8 (AC3 of #106);
/// Apple, `resourceLoader(_:didCancel:)`.
///
/// The fake's gate holds a read until the test has cancelled; the end of the task that fed the
/// range is the event that says the reading has stopped. When the test is cancelled by its time
/// limit, the gate opens, so a task that does not end makes the test fail instead of hanging.
@Suite(.timeLimit(.minutes(1))) struct CancellationTests {
  typealias Support = AdapterTestSupport

  /// A range of three reads; the first is held at the gate when the player cancels. The held read
  /// ends with the cancel, and after the gate opens no further read is in the log.
  @Test func aCancelledRangeStartsNoFurtherReadAndGetsNoBytes() async throws {
    let source = Support.standardSource()
    let (track, stream) = try await Support.open(Support.twelveHours, of: source)
    let failures = FailureLog()
    let loader = Support.loader(of: stream, track: track, failures: failures)
    let request = TestRequest(offset: 0, length: 600_000)
    source.closeGate(for: .read)

    let task = Support.start(request, on: loader)
    try await source.waitUntilWaiting(1, for: .read)
    Support.cancel(request, on: loader)
    source.openGate(for: .read)
    await Support.value(of: task)

    #expect(
      Support.reads(of: Support.twelveHours, in: source) == [Asked(offset: 0, length: 262_144)])
    #expect(request.events.isEmpty)
    #expect(failures.all.isEmpty)
  }

  /// A read that ignores the cancel and returns its bytes after it, as a storage that cannot stop
  /// a transfer in flight does: the bytes are not handed on, and no further read starts.
  @Test func theBytesOfAReadInFlightAtTheCancelAreNotHandedOn() async throws {
    let source = Support.standardSource()
    let (track, stream) = try await Support.open(Support.twelveHours, of: source)
    let failures = FailureLog()
    let loader = Support.loader(
      of: UncancellableStream(base: stream), track: track, failures: failures)
    let request = TestRequest(offset: 0, length: 600_000)
    source.closeGate(for: .read)

    let task = Support.start(request, on: loader)
    try await source.waitUntilWaiting(1, for: .read)
    Support.cancel(request, on: loader)
    source.openGate(for: .read)
    await Support.value(of: task)

    #expect(source.reads.map(\.outcome) == [.returned(262_144)])
    #expect(
      Support.reads(of: Support.twelveHours, in: source) == [Asked(offset: 0, length: 262_144)])
    #expect(request.events.isEmpty)
    #expect(failures.all.isEmpty)
  }

  /// A cancel that comes after the first bytes were handed on: what was handed on stays, nothing
  /// more is, and the request is not finished.
  @Test func aCancelInTheMiddleOfARangeStopsItAfterTheBytesBefore() async throws {
    let source = Support.standardSource()
    let (track, stream) = try await Support.open(Support.twelveHours, of: source)
    let loader = Support.loader(of: UncancellableStream(base: stream), track: track)
    // The gate closes at the first hand-over, on the queue, before the next read can start. Once
    // the test has cancelled, a hand-over leaves the gate open, so a loader that ignored the cancel
    // would read to the end and fail the test instead of blocking it.
    let cancelled = TestLocked(false)
    let request = TestRequest(offset: 0, length: 600_000) { _ in
      if !cancelled.withLock({ $0 }) {
        source.closeGate(for: .read)
      }
    }

    let task = Support.start(request, on: loader)
    try await source.waitUntilWaiting(1, for: .read)
    cancelled.withLock { $0 = true }
    Support.cancel(request, on: loader)
    source.openGate(for: .read)
    await Support.value(of: task) { source.openGate(for: .read) }

    #expect(
      Support.reads(of: Support.twelveHours, in: source) == [
        Asked(offset: 0, length: 262_144), Asked(offset: 262_144, length: 262_144),
      ])
    #expect(request.events == [.bytes(try Support.expectedBytes(at: 0, count: 262_144))])
  }

  /// The player cancels right after it asked, in the same turn of the queue, before the task that
  /// feeds the range has run: the range is not read at all, whenever that task runs.
  @Test func aCancelBeforeTheFirstReadReadsNothing() async throws {
    let source = Support.standardSource()
    let (track, stream) = try await Support.open(Support.twelveHours, of: source)
    let loader = Support.loader(of: stream, track: track)
    let request = TestRequest(offset: 0, length: 600_000)

    let task = loader.queue.sync {
      request.expect(queue: loader.queue)
      let task = loader.start(request)
      loader.cancel(request.id)
      return task
    }
    await Support.value(of: task)

    #expect(source.reads.isEmpty)
    #expect(request.events.isEmpty)
  }

  /// Of two ranges held at the gate, one is cancelled: the other is fed to its end.
  @Test func aCancelOfOneRangeLeavesTheOtherFeeding() async throws {
    let source = Support.standardSource()
    let (track, stream) = try await Support.open(Support.twelveHours, of: source)
    let failures = FailureLog()
    let loader = Support.loader(of: stream, track: track, failures: failures)
    let kept = TestRequest(offset: 0, length: 300_000)
    let cancelled = TestRequest(offset: 100_000_000, length: 600_000)
    source.closeGate(for: .read)

    let keptTask = Support.start(kept, on: loader)
    let cancelledTask = Support.start(cancelled, on: loader)
    try await source.waitUntilWaiting(2, for: .read)
    Support.cancel(cancelled, on: loader)
    source.openGate(for: .read)
    await Support.value(of: keptTask)
    await Support.value(of: cancelledTask)
    await kept.waitUntilEnded()

    #expect(kept.bytes == (try Support.expectedBytes(at: 0, count: 300_000)))
    #expect(kept.events.last == .finished)
    #expect(cancelled.events.isEmpty)
    #expect(
      Support.reads(of: Support.twelveHours, in: source).filter { $0.offset >= 100_000_000 } == [
        Asked(offset: 100_000_000, length: 262_144)
      ])
    #expect(failures.all.isEmpty)
  }

  /// A cancel of a request that is finished, or that the loader never saw, changes nothing.
  @Test func aCancelOfAFinishedOrUnknownRequestChangesNothing() async throws {
    let source = Support.standardSource()
    let (track, stream) = try await Support.open(Support.soundCheck, of: source)
    let loader = Support.loader(of: stream, track: track)
    let request = TestRequest(offset: 0, length: 1_000)

    await Support.value(of: Support.start(request, on: loader))
    await request.waitUntilEnded()
    Support.cancel(request, on: loader)
    Support.cancel(TestRequest(offset: 0, length: 1_000), on: loader)

    #expect(request.events == [.bytes(try Support.expectedBytes(at: 0, count: 1_000)), .finished])
    #expect(source.reads.count == 1)
  }

  /// When the asset is gone, so is its adapter, and the reading of every range stops with it.
  @Test func anAdapterThatIsGoneStopsItsReading() async throws {
    let source = Support.standardSource()
    let (track, stream) = try await Support.open(Support.twelveHours, of: source)
    var adapter: StreamAdapter? = StreamAdapter(
      loader: Support.loader(of: stream, track: track))
    let loader = try #require(adapter?.loader)
    let request = TestRequest(offset: 0, length: 600_000)
    source.closeGate(for: .read)

    let task = Support.start(request, on: loader)
    try await source.waitUntilWaiting(1, for: .read)
    let gone = WeakReference(adapter)
    adapter = nil
    // Nothing but its owner holds the adapter, not the reading it started.
    #expect(gone.object == nil)
    // The adapter cancels on the queue; this returns when that is done.
    loader.queue.sync {}
    source.openGate(for: .read)
    await Support.value(of: task)

    #expect(
      Support.reads(of: Support.twelveHours, in: source) == [Asked(offset: 0, length: 262_144)])
    #expect(request.events.isEmpty)
  }
}

/// An object, held without keeping it alive.
private struct WeakReference<Object: AnyObject> {
  weak var object: Object?

  init(_ object: Object?) {
    self.object = object
  }
}
