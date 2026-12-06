import Foundation
import Testing

/// The waits of the player's tests count only the time the test process ran (`WaitDeadline`):
/// what the heartbeat counts as a stop of the whole process, and that a blocked main actor is not
/// one.
@Suite(.timeLimit(.minutes(1))) struct StallLedgerTests {
  private let start = ContinuousClock.now

  private func at(_ milliseconds: Int) -> ContinuousClock.Instant {
    start + .milliseconds(milliseconds)
  }

  /// Ticks that come on time leave nothing.
  @Test func ticksOnTimeAreNoStop() {
    var ledger = StallLedger(start: at(0))
    for tick in stride(from: 50, through: 10_000, by: 50) {
      ledger.tick(at: at(tick))
    }

    #expect(ledger.stood(from: at(0), to: at(10_000)) == .zero)
  }

  /// A gap of 30 seconds is a stop of 30 seconds less one interval; one of up to 1 second is none.
  @Test func aLongGapIsAStopAndAShortOneIsNot() {
    var ledger = StallLedger(start: at(0))
    ledger.tick(at: at(50))
    ledger.tick(at: at(1_050))
    ledger.tick(at: at(31_050))
    ledger.tick(at: at(31_100))

    #expect(ledger.stood(from: at(0), to: at(31_100)) == .milliseconds(29_950))
  }

  /// Only the part of a stop after the start of the wait counts, and only the part before now.
  @Test func onlyThePartOfAStopInsideTheWaitCounts() {
    var ledger = StallLedger(start: at(0))
    ledger.tick(at: at(50))
    ledger.tick(at: at(20_050))

    #expect(ledger.stood(from: at(10_100), to: at(20_050)) == .milliseconds(9_950))
    #expect(ledger.stood(from: at(0), to: at(5_100)) == .milliseconds(5_000))
  }

  /// A gap that has not ended yet counts once it is longer than the threshold.
  @Test func aStopThatGoesOnCountsUntilNow() {
    var ledger = StallLedger(start: at(0))
    ledger.tick(at: at(50))

    #expect(ledger.stood(from: at(0), to: at(1_000)) == .zero)
    #expect(ledger.stood(from: at(0), to: at(5_050)) == .milliseconds(4_950))
  }

  /// A wait that ends at its limit says how long it waited, how much of it the process stood
  /// still, and how late it ended, so that a stop or a block shows in the failure of a test.
  @Test func aWaitThatEndsAtItsLimitSaysWhatItMeasured() async throws {
    let condition = Condition()

    let error = try #require(
      await #expect(throws: TimedOut.self) {
        try await condition.wait(for: "nothing", within: .milliseconds(200)) { false }
      })

    #expect(error.waited >= .milliseconds(200))
    #expect(error.late >= .zero)
    #expect(error.description.hasPrefix("Timed out waiting for nothing after "))
    #expect(error.description.contains("the test process stood still"))
    #expect(error.description.contains("after its deadline"))
  }

  /// The heartbeat ticks on a queue of its own: while the main actor is blocked for 1.5 seconds,
  /// it counts no stop, so a wait on the main actor is not lengthened by the block. The block is
  /// the test's own, a loop on the clock.
  @MainActor @Test func aBlockedMainActorIsNoStop() {
    Heartbeat.shared.start()
    let blocked = ContinuousClock.now
    while ContinuousClock.now - blocked < .milliseconds(1_500) {}

    #expect(Heartbeat.shared.stood(since: blocked) < .milliseconds(500))
  }
}
