import Foundation
import SourceAPI
import Testing

@testable import SourceFake

/// The log of reads of a `FakeSource`, and a source that does not list its collections. Spec
/// E-02, "The fake source", C6; `CONTRACTS.md`, MS-14.
@Suite(.timeLimit(.minutes(1))) struct FakeReadLogTests {
  typealias Support = ControlTestSupport

  // MARK: - The log of reads

  @Test func aNewSourceHasReadNothing() async throws {
    let source = Support.standard()
    _ = try await source.open(Support.twelveHours)
    #expect(source.reads.isEmpty)
  }

  /// Every read, in order, with its track, its offset, the length asked and the bytes returned:
  /// fewer than asked at the end of the file and at the cap, none at the size.
  @Test func theLogListsEveryReadWithWhatWasAskedAndReturned() async throws {
    let source = Support.standard()
    let short = try await source.open(Support.soundCheck)
    let long = try await source.open(Support.twelveHours)

    _ = try await short.read(at: 0, maxLength: 16)
    _ = try await long.read(at: 345_000_000, maxLength: 5_000)
    _ = try await short.read(at: 239_990, maxLength: 100)
    _ = try await long.read(at: 0, maxLength: Int.max)
    _ = try await short.read(at: 240_000, maxLength: 7)

    #expect(
      source.reads == [
        FakeRead(track: Support.soundCheck, offset: 0, maxLength: 16, outcome: .returned(16)),
        FakeRead(
          track: Support.twelveHours, offset: 345_000_000, maxLength: 5_000,
          outcome: .returned(5_000)),
        FakeRead(
          track: Support.soundCheck, offset: 239_990, maxLength: 100, outcome: .returned(10)),
        FakeRead(
          track: Support.twelveHours, offset: 0, maxLength: Int.max,
          outcome: .returned(1_048_576)),
        FakeRead(track: Support.soundCheck, offset: 240_000, maxLength: 7, outcome: .returned(0)),
      ])
  }

  /// A read that throws is logged with its error: a range outside the file, a failure set by the
  /// test, a changed track and a cancelled task.
  @Test func aReadThatFailsIsLoggedWithItsError() async throws {
    let source = Support.standard()
    let stream = try await source.open(Support.soundCheck)

    _ = try? await stream.read(at: -1, maxLength: 16)
    source.failNext(.read, with: .network)
    _ = try? await stream.read(at: 10, maxLength: 16)
    await Task {
      withUnsafeCurrentTask { $0?.cancel() }
      _ = try? await stream.read(at: 20, maxLength: 16)
    }.value
    try source.changeContent(of: Support.soundCheck, to: FakeCatalog.Content(frames: 1))
    _ = try? await stream.read(at: 30, maxLength: 16)

    #expect(
      source.reads.map(\.outcome) == [
        .failed(.invalidRequest), .failed(.network), .failed(.cancelled),
        .failed(.contentChanged),
      ])
    #expect(source.reads.map(\.offset) == [-1, 10, 20, 30])
  }

  /// Reads made at the same time from many tasks are all logged, each with its own range and the
  /// bytes it returned.
  @Test func readsAtTheSameTimeAreAllLogged() async throws {
    let source = Support.standard()
    let stream = try await source.open(Support.twelveHours)
    let ranges = (0..<64).map { (offset: Int64($0) * 5_000_000, length: 1_000 + $0) }

    await withTaskGroup { group in
      for range in ranges {
        group.addTask { _ = try? await stream.read(at: range.offset, maxLength: range.length) }
      }
    }

    let reads = source.reads
    #expect(reads.count == ranges.count)
    #expect(
      Set(reads)
        == Set(
          ranges.map {
            FakeRead(
              track: Support.twelveHours, offset: $0.offset, maxLength: $0.length,
              outcome: .returned($0.length))
          }))
  }

  /// A read is logged from its start: while it waits at the gate its outcome is `running`, and it
  /// keeps its place before a read that started after it and ended first.
  @Test func aReadIsLoggedWhenItStartsAndCompletedWhenItEnds() async throws {
    let source = Support.standard()
    let stream = try await source.open(Support.soundCheck)
    source.closeGate(for: .read)
    let task = Support.start { try await stream.read(at: 100, maxLength: 50).count }
    try await source.waitUntilWaiting(1, for: .read)

    #expect(
      source.reads
        == [FakeRead(track: Support.soundCheck, offset: 100, maxLength: 50, outcome: .running)])

    let other = try await source.open(Support.twelveHours)
    let late = Support.start { try await other.read(at: 0, maxLength: 1).count }
    try await source.waitUntilWaiting(2, for: .read)
    source.openGate(for: .read)

    #expect(await Support.result(of: task, openingOnCancel: .read, of: source) == .success(50))
    #expect(await Support.result(of: late, openingOnCancel: .read, of: source) == .success(1))
    #expect(
      source.reads == [
        FakeRead(track: Support.soundCheck, offset: 100, maxLength: 50, outcome: .returned(50)),
        FakeRead(track: Support.twelveHours, offset: 0, maxLength: 1, outcome: .returned(1)),
      ])
  }

  @Test func theLogIsTheSameForEveryStreamOfTheSourceAndNotSharedWithAnother() async throws {
    let source = Support.standard()
    let another = Support.standard()
    let first = try await source.open(Support.soundCheck)
    let second = try await source.open(Support.soundCheck)
    let elsewhere = try await another.open(Support.soundCheck)

    _ = try await first.read(at: 1, maxLength: 1)
    _ = try await second.read(at: 2, maxLength: 1)
    _ = try await elsewhere.read(at: 3, maxLength: 1)

    #expect(source.reads.map(\.offset) == [1, 2])
    #expect(another.reads.map(\.offset) == [3])
  }

  // MARK: - A source that does not list its collections

  @Test func aSourceThatDoesNotListItsCollectionsSaysSoAndRefusesTheList() async throws {
    let source = FakeSource(
      id: SourceID(rawValue: "fake"), catalog: .standard, listsCollections: false)

    #expect(source.capabilities == SourceCapabilities(listsCollections: false))
    await #expect(throws: SourceError.invalidRequest) { try await source.collections() }
    let book = try await source.collection(at: "fake://sound-check")
    #expect(book.title == "Sound check")
    #expect(try await source.tracks(in: book.ref).count == 1)
    #expect(try await source.open(Support.soundCheck).size == 240_000)
  }

  @Test func theStandardSourceListsItsCollections() {
    #expect(Support.standard().capabilities == SourceCapabilities(listsCollections: true))
  }
}
