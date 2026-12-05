import Foundation
import SourceAPI
import SourceFake
import Testing

@testable import PlayerCore

/// The close of the adapter, which the minimal player makes when it no longer plays an asset:
/// the loader feeds no range any more, every request the player still waits for is finished with
/// `closedFailure`, a later request is finished at once without a read, and the owner learns of
/// none of it. Spec E-02, "The first part of the player", C9: the thin layer over the requests of
/// AVFoundation, driven here with the stand-in for its request, as C8 drives the loader.
///
/// The fake's gate holds a read until the test has closed the adapter; the end of the task that
/// fed the range is the event that says the reading has stopped. When the test is cancelled by
/// its time limit, the gate opens, so a task that does not end makes the test fail instead of
/// hanging.
@Suite(.timeLimit(.minutes(1))) struct AdapterCloseTests {
  typealias Support = AdapterTestSupport

  /// A range whose first read is held at the gate when the adapter closes: the request is
  /// finished with `closedFailure` at once, the held read ends in its cancelled task, and no
  /// further read starts after the gate opens.
  @Test func aCloseFinishesAnOpenRequestAndStopsItsReading() async throws {
    let source = Support.standardSource()
    let (track, stream) = try await Support.open(Support.twelveHours, of: source)
    let failures = FailureLog()
    let adapter = StreamAdapter(
      loader: Support.loader(of: stream, track: track, failures: failures))
    let request = TestRequest(offset: 0, length: 600_000)
    source.closeGate(for: .read)

    let task = Self.take(request, by: adapter)
    try await source.waitUntilWaiting(1, for: .read)
    adapter.close()

    #expect(request.events == [.failed(StreamAdapter.closedFailure)])
    source.openGate(for: .read)
    await Support.value(of: task)
    #expect(source.reads.map(\.outcome) == [.failed(.cancelled)])
    #expect(request.events == [.failed(StreamAdapter.closedFailure)])
    #expect(request.callsOffTheQueue == 0)
    #expect(failures.all.isEmpty)
  }

  /// A request that comes after the close is finished at once with `closedFailure`, and nothing
  /// is read for it.
  @Test func aRequestAfterTheCloseIsFinishedAtOnceWithoutARead() async throws {
    let source = Support.standardSource()
    let (track, stream) = try await Support.open(Support.soundCheck, of: source)
    let failures = FailureLog()
    let adapter = StreamAdapter(
      loader: Support.loader(of: stream, track: track, failures: failures))
    let request = TestRequest(
      contentInformation: true, range: RequestedRange(offset: 0, length: 2, toEnd: false))

    adapter.close()
    let task = Self.take(request, by: adapter)

    #expect(task == nil)
    #expect(request.events == [.failed(StreamAdapter.closedFailure)])
    #expect(source.reads.isEmpty)
    #expect(failures.all.isEmpty)
  }

  /// A request the loader finished before the close, and one the player cancelled, are not
  /// finished again by it; a second close changes nothing.
  @Test func aCloseLeavesFinishedAndCancelledRequestsAlone() async throws {
    let source = Support.standardSource()
    let (track, stream) = try await Support.open(Support.twelveHours, of: source)
    let adapter = StreamAdapter(loader: Support.loader(of: stream, track: track))
    let finished = TestRequest(offset: 0, length: 100)
    let cancelled = TestRequest(offset: 1_000_000, length: 600_000)
    await Support.value(of: Self.take(finished, by: adapter))
    source.closeGate(for: .read)
    let task = Self.take(cancelled, by: adapter)
    try await source.waitUntilWaiting(1, for: .read)
    adapter.loader.queue.sync { adapter.drop(cancelled.id) }

    adapter.close()
    adapter.close()

    source.openGate(for: .read)
    await Support.value(of: task)
    #expect(finished.events == [.bytes(try Support.expectedBytes(at: 0, count: 100)), .finished])
    #expect(cancelled.events.isEmpty)
  }

  /// Hands `request` to `adapter` on the queue of its loader, as the resource loader does, and
  /// returns the task that feeds its range, or nil.
  static func take(_ request: TestRequest, by adapter: StreamAdapter) -> Task<Void, Never>? {
    request.expect(queue: adapter.loader.queue)
    return adapter.loader.queue.sync { adapter.take(request) }
  }
}
