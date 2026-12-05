import Foundation
import SourceAPI
import SourceFake
import Testing

@testable import PlayerCore

/// How the stream adapter feeds a range the player asks for: reads of at most 256 KiB, in order,
/// each read's bytes handed on as they arrive, the next read where the bytes ended, until the
/// range is complete; no read outside the range; two ranges at the same time each on their own.
/// Spec E-02, "The first part of the player", C8 (AC2 of #106); ADR-0003, V1; CONTRACTS.md, MS-1
/// and MS-21.
///
/// Every wait ends by an event: the end of the task that feeds a range, the end of a request, or
/// the gate of the fake source. A wait that does not end is caught by the time limit.
@Suite(.timeLimit(.minutes(1))) struct RangeFeedingTests {
  typealias Support = AdapterTestSupport

  /// 600,000 bytes from 1,000 of the 12-hour track: two reads of 256 KiB and one of the rest. At
  /// each hand-over the log holds exactly the reads before it: the bytes of a read are handed on
  /// before the next read starts, not gathered.
  @Test func aRangeIsFedWithReadsOfAtMost256KiBInOrderUntilItIsComplete() async throws {
    let source = Support.standardSource()
    let (track, stream) = try await Support.open(Support.twelveHours, of: source)
    let failures = FailureLog()
    let loader = Support.loader(of: stream, track: track, failures: failures)
    let readsAtHandOver = TestLocked<[[Asked]]>([])
    let request = TestRequest(offset: 1_000, length: 600_000) { _ in
      readsAtHandOver.withLock { $0.append(Support.reads(of: Support.twelveHours, in: source)) }
    }

    await Support.value(of: Support.start(request, on: loader))
    await request.waitUntilEnded()

    let expectedReads = [
      Asked(offset: 1_000, length: 262_144),
      Asked(offset: 263_144, length: 262_144),
      Asked(offset: 525_288, length: 75_712),
    ]
    #expect(Support.reads(of: Support.twelveHours, in: source) == expectedReads)
    #expect(
      readsAtHandOver.withLock { $0 }
        == [Array(expectedReads[..<1]), Array(expectedReads[..<2]), expectedReads])
    #expect(request.events.map(\.byteCount) == [262_144, 262_144, 75_712, nil])
    #expect(request.events.last == .finished)
    #expect(request.bytes == (try Support.expectedBytes(at: 1_000, count: 600_000)))
    #expect(request.callsOffTheQueue == 0)
    #expect(failures.all.isEmpty)
  }

  /// A range that asks for all data ignores the length it names and ends at the end of the
  /// stream: the last 600,000 bytes of the 12-hour track.
  @Test func aRangeThatAsksForAllDataIsFedToTheEndOfTheStream() async throws {
    let source = Support.standardSource()
    let (track, stream) = try await Support.open(Support.twelveHours, of: source)
    let loader = Support.loader(of: stream, track: track)
    let start = Support.twelveHoursSize - 600_000
    let request = TestRequest(range: RequestedRange(offset: start, length: 2, toEnd: true))

    await Support.value(of: Support.start(request, on: loader))
    await request.waitUntilEnded()

    #expect(
      Support.reads(of: Support.twelveHours, in: source) == [
        Asked(offset: start, length: 262_144),
        Asked(offset: start + 262_144, length: 262_144),
        Asked(offset: start + 524_288, length: 75_712),
      ])
    #expect(request.events.last == .finished)
    #expect(request.bytes == (try Support.expectedBytes(at: start, count: 600_000)))
  }

  /// The player asks "to the end" with a length of `Int.max` before it knows the size (Apple,
  /// `requestedLength`): the length does not overflow the end of the range.
  @Test func aRangeOfTheLargestLengthEndsAtTheEndOfTheStream() async throws {
    let source = Support.standardSource()
    let (track, stream) = try await Support.open(Support.soundCheck, of: source)
    let loader = Support.loader(of: stream, track: track)
    let request = TestRequest(offset: 100_000, length: Int.max)

    await Support.value(of: Support.start(request, on: loader))
    await request.waitUntilEnded()

    #expect(
      Support.reads(of: Support.soundCheck, in: source) == [Asked(offset: 100_000, length: 140_000)]
    )
    #expect(request.bytes == (try Support.expectedBytes(at: 100_000, count: 140_000)))
    #expect(request.events.last == .finished)
  }

  /// A source may return fewer bytes than asked (MS-21): here at most 100,000 of each read. The
  /// next read starts where the bytes ended and asks for no more than is left of the range.
  @Test func afterAShortReadTheNextReadStartsWhereTheBytesEnded() async throws {
    let source = Support.standardSource()
    let (track, stream) = try await Support.open(Support.twelveHours, of: source)
    let loader = Support.loader(of: ShortReadStream(base: stream, limit: 100_000), track: track)
    let request = TestRequest(offset: 50_000, length: 500_000)

    await Support.value(of: Support.start(request, on: loader))
    await request.waitUntilEnded()

    #expect(
      Support.reads(of: Support.twelveHours, in: source) == [
        Asked(offset: 50_000, length: 262_144),
        Asked(offset: 150_000, length: 262_144),
        Asked(offset: 250_000, length: 262_144),
        Asked(offset: 350_000, length: 200_000),
        Asked(offset: 450_000, length: 100_000),
      ])
    #expect(request.events.map(\.byteCount) == [100_000, 100_000, 100_000, 100_000, 100_000, nil])
    #expect(request.bytes == (try Support.expectedBytes(at: 50_000, count: 500_000)))
    #expect(request.events.last == .finished)
  }

  /// A range that goes past the end of the stream ends at the end: no read starts at or after it.
  @Test func aRangeLongerThanTheStreamEndsAtItsEnd() async throws {
    let source = Support.standardSource()
    let (track, stream) = try await Support.open(Support.soundCheck, of: source)
    let loader = Support.loader(of: stream, track: track)
    let request = TestRequest(offset: 239_000, length: 5_000)

    await Support.value(of: Support.start(request, on: loader))
    await request.waitUntilEnded()

    #expect(
      Support.reads(of: Support.soundCheck, in: source) == [Asked(offset: 239_000, length: 1_000)])
    #expect(request.bytes == (try Support.expectedBytes(at: 239_000, count: 1_000)))
    #expect(request.events.last == .finished)
  }

  /// A range with nothing of the stream in it is finished at once, without a read: at the end of
  /// the stream, beyond it, before its start, or of no length.
  @Test(arguments: [
    RequestedRange(offset: 240_000, length: 10, toEnd: false),
    RequestedRange(offset: 240_000, length: 10, toEnd: true),
    RequestedRange(offset: 300_000, length: 10, toEnd: false),
    RequestedRange(offset: -1, length: 10, toEnd: false),
    RequestedRange(offset: 0, length: 0, toEnd: false),
    RequestedRange(offset: 0, length: -5, toEnd: false),
  ])
  func aRangeWithNothingOfTheStreamInItIsFinishedWithoutARead(range: RequestedRange) async throws {
    let source = Support.standardSource()
    let (track, stream) = try await Support.open(Support.soundCheck, of: source)
    let failures = FailureLog()
    let loader = Support.loader(of: stream, track: track, failures: failures)
    let request = TestRequest(range: range)

    let task = Support.start(request, on: loader)
    await request.waitUntilEnded()

    #expect(task == nil)
    #expect(request.events == [.finished])
    #expect(source.reads.isEmpty)
    #expect(failures.all.isEmpty)
  }

  @Test func aRequestForNeitherInformationNorBytesIsFinished() async throws {
    let source = Support.standardSource()
    let (track, stream) = try await Support.open(Support.soundCheck, of: source)
    let loader = Support.loader(of: stream, track: track)
    let request = TestRequest()

    #expect(Support.start(request, on: loader) == nil)
    await request.waitUntilEnded()

    #expect(request.events == [.finished])
    #expect(source.reads.isEmpty)
  }

  /// Two ranges far apart in the 12-hour track, both held at the gate at the same time (MS-1),
  /// then both fed: each gets its own bytes, and every read lies inside its own range.
  @Test func twoRangesAtTheSameTimeAreEachFedRight() async throws {
    let source = Support.standardSource()
    let (track, stream) = try await Support.open(Support.twelveHours, of: source)
    let failures = FailureLog()
    let loader = Support.loader(of: stream, track: track, failures: failures)
    let near = TestRequest(offset: 0, length: 300_000)
    let far = TestRequest(offset: 316_735_488, length: 400_000)
    source.closeGate(for: .read)

    let nearTask = Support.start(near, on: loader)
    let farTask = Support.start(far, on: loader)
    try await source.waitUntilWaiting(2, for: .read)
    #expect(near.events.isEmpty)
    #expect(far.events.isEmpty)
    source.openGate(for: .read)
    await Support.value(of: nearTask) { source.openGate(for: .read) }
    await Support.value(of: farTask) { source.openGate(for: .read) }
    await near.waitUntilEnded()
    await far.waitUntilEnded()

    #expect(near.bytes == (try Support.expectedBytes(at: 0, count: 300_000)))
    #expect(far.bytes == (try Support.expectedBytes(at: 316_735_488, count: 400_000)))
    #expect(near.events.last == .finished)
    #expect(far.events.last == .finished)
    let reads = Support.reads(of: Support.twelveHours, in: source)
    #expect(
      reads.filter { $0.offset < 300_000 } == [
        Asked(offset: 0, length: 262_144), Asked(offset: 262_144, length: 37_856),
      ])
    #expect(
      reads.filter { $0.offset >= 300_000 } == [
        Asked(offset: 316_735_488, length: 262_144),
        Asked(offset: 316_997_632, length: 137_856),
      ])
    #expect(failures.all.isEmpty)
  }
}

extension TestRequest.Event {
  /// The number of bytes of a hand-over, or nil for any other event.
  var byteCount: Int? {
    if case .bytes(let data) = self {
      return data.count
    }
    return nil
  }
}
