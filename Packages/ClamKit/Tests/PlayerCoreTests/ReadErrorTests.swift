import Foundation
import SourceAPI
import SourceFake
import Testing

@testable import PlayerCore

/// A `SourceError` of a read ends its range: the request finishes with an error, and the owner of
/// the adapter receives that `SourceError` itself, not a text (ADR-0002, rule 5). Spec E-02, "The
/// first part of the player", C8 (AC4 of #106).
@Suite(.timeLimit(.minutes(1))) struct ReadErrorTests {
  typealias Support = AdapterTestSupport

  static let errors: [SourceError] = [
    .network, .contentChanged, .rateLimited(retryAfter: .seconds(3)), .authorizationRequired,
    .failed(code: "disk-full"), .notFound,
  ]

  @Test(arguments: errors)
  func aSourceErrorOfAReadFinishesTheRequestAndReachesTheOwner(error: SourceError) async throws {
    let source = Support.standardSource()
    let (track, stream) = try await Support.open(Support.twelveHours, of: source)
    let failures = FailureLog()
    let loader = Support.loader(of: stream, track: track, failures: failures)
    let request = TestRequest(offset: 0, length: 600_000)
    source.failNext(.read, with: error)

    await Support.value(of: Support.start(request, on: loader))
    await request.waitUntilEnded()

    #expect(request.events == [.failed(.source(error))])
    #expect(failures.all == [.source(error)])
    #expect(
      Support.reads(of: Support.twelveHours, in: source) == [Asked(offset: 0, length: 262_144)])
    #expect(request.callsOffTheQueue == 0)
  }

  /// The second read fails: the bytes of the first stay handed on, no third read starts, and the
  /// request ends with the error.
  @Test func anErrorInTheMiddleOfARangeEndsItAfterTheBytesBefore() async throws {
    let source = Support.standardSource()
    let (track, stream) = try await Support.open(Support.twelveHours, of: source)
    let failures = FailureLog()
    let loader = Support.loader(of: stream, track: track, failures: failures)
    // Set at the first hand-over, on the queue, before the second read starts.
    let request = TestRequest(offset: 0, length: 600_000) { _ in
      source.failNext(.read, with: .network)
    }

    await Support.value(of: Support.start(request, on: loader))
    await request.waitUntilEnded()

    #expect(
      request.events == [
        .bytes(try Support.expectedBytes(at: 0, count: 262_144)), .failed(.source(.network)),
      ])
    #expect(failures.all == [.source(.network)])
    #expect(
      Support.reads(of: Support.twelveHours, in: source) == [
        Asked(offset: 0, length: 262_144), Asked(offset: 262_144, length: 262_144),
      ])
  }

  /// The error ends its own range only: the next range the player asks for is fed.
  @Test func anErrorOfOneRangeLeavesTheNextRangeAlone() async throws {
    let source = Support.standardSource()
    let (track, stream) = try await Support.open(Support.twelveHours, of: source)
    let failures = FailureLog()
    let loader = Support.loader(of: stream, track: track, failures: failures)
    let failing = TestRequest(offset: 0, length: 300_000)
    let other = TestRequest(offset: 1_000_000, length: 300_000)
    source.failNext(.read, with: .contentChanged)

    await Support.value(of: Support.start(failing, on: loader))
    await failing.waitUntilEnded()
    await Support.value(of: Support.start(other, on: loader))
    await other.waitUntilEnded()

    #expect(failing.events == [.failed(.source(.contentChanged))])
    #expect(other.bytes == (try Support.expectedBytes(at: 1_000_000, count: 300_000)))
    #expect(other.events.last == .finished)
    #expect(failures.all == [.source(.contentChanged)])
  }

  /// A read that breaks MS-21, with no bytes before the end of the range or more bytes than asked,
  /// is a failure of the source: the request ends with it and hands on nothing of that read.
  @Test(arguments: BrokenLengthStream.Fault.allCases)
  func aReadOfTheWrongLengthEndsTheRequest(fault: BrokenLengthStream.Fault) async throws {
    let source = Support.standardSource()
    let (track, stream) = try await Support.open(Support.twelveHours, of: source)
    let failures = FailureLog()
    let loader = Support.loader(
      of: BrokenLengthStream(base: stream, fault: fault), track: track, failures: failures)
    let request = TestRequest(offset: 0, length: 600_000)

    await Support.value(of: Support.start(request, on: loader))
    await request.waitUntilEnded()

    let expected = StreamFailure.source(.failed(code: "read-length"))
    #expect(request.events == [.failed(expected)])
    #expect(failures.all == [expected])
    #expect(source.reads.count == 1)
  }
}
