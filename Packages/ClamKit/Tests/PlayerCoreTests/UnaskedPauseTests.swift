import AVFoundation
import Foundation
import SourceAPI
import SourceFake
import Testing

@testable import PlayerCore

/// A pause the minimal player did not ask for: the system player pauses by itself at an
/// interruption and when the headphones are pulled out (Apple, "Handling audio interruptions").
/// The test pauses it from outside, as the system does. Spec E-02, "The first part of the player",
/// C13. In the suite of the player, so it runs alone as its tests do.
extension MinimalPlayerTests {
  /// Paused from outside while it plays and reads ahead: idle, the read in flight ended, the item
  /// freed and its stream released; a later `play()` of the system player waits with no item to
  /// play, starts no sound and reads nothing.
  @Test func aPauseFromOutsideLeadsToIdleAndNothingPlaysAgainByItself() async throws {
    let fake = Support.fakeSource()
    let source = TrackedSource(base: fake, heldReads: [Support.twelveHours: Support.heldFrom])
    let track = try await Support.track(Support.twelveHours, of: source)
    let player = MinimalPlayer(volume: 0)
    let states = StateRecorder(player)
    player.play(track, of: source)
    try await states.next(until: .playing)
    try await source.tracking.waitUntilHeld()

    player.player.pause()

    #expect(try await states.next() == .idle)
    // The state and the freeing change in one turn of the main actor.
    let afterThePause = ReadsMark(source)
    #expect(player.player.currentItem == nil)
    #expect(source.tracking.heldCount == 0)
    try await source.waitUntilReleased(of: Support.twelveHours)
    #expect(afterThePause.readsOfCancelledTasksOnly(of: Support.twelveHours))
    let readsBeforeThePlay = (source.tracking.attempts.count, fake.reads.count)
    let system = SystemPlayerWatch(player.player)

    player.player.play()

    try await system.waitUntilWaitingWithNoItem()
    #expect(player.player.timeControlStatus != .playing)
    #expect(player.player.currentItem == nil)
    #expect(!system.seen.contains(.playing))
    #expect(player.state == .idle)
    #expect(states.unread.isEmpty)
    #expect(source.tracking.attempts.count == readsBeforeThePlay.0)
    #expect(fake.reads.count == readsBeforeThePlay.1)
  }

  /// Paused from outside in the moment it is asked to play, before it plays, as the system does
  /// when it does not let the sound start: idle without playing, and the item freed.
  @Test func aPauseFromOutsideBeforeItPlaysLeadsToIdle() async throws {
    let source = TrackedSource(base: Support.fakeSource())
    let track = try await Support.track(Support.soundCheck, of: source)
    let player = MinimalPlayer(volume: 0)
    let states = StateRecorder(player)
    let paused = TestLocked(false)
    // The rate changes in the call of `play()` on the system player, on the main thread, so the
    // pause comes before the system player can report that it plays.
    let observation = player.player.observe(\.rate, options: [.new]) { @Sendable system, change in
      let first = paused.withLock { paused in
        defer { paused = true }
        return !paused
      }
      if first, let rate = change.newValue, rate > 0 {
        system.pause()
      }
    }

    player.play(track, of: source)

    #expect(try await states.next(until: .idle) == [.idle])
    #expect(try await states.next(until: .idle) == [.loading, .idle])
    #expect(paused.withLock { $0 })
    #expect(player.player.currentItem == nil)
    try await source.waitUntilReleased(of: Support.soundCheck)
    observation.invalidate()
  }
}

/// Follows the `timeControlStatus` of a system player.
@MainActor
final class SystemPlayerWatch {
  private let player: AVPlayer
  private let changes = Condition()
  private let statuses = TestLocked<[AVPlayer.TimeControlStatus]>([])
  private var observation: NSKeyValueObservation?

  init(_ player: AVPlayer) {
    self.player = player
    let statuses = self.statuses
    let changes = self.changes
    observation = player.observe(\.timeControlStatus, options: [.initial, .new]) {
      @Sendable _, change in
      if let status = change.newValue {
        statuses.withLock { $0.append(status) }
      }
      changes.changed()
    }
  }

  /// Every status seen, the one at the start first.
  var seen: [AVPlayer.TimeControlStatus] { statuses.withLock { $0 } }

  /// Returns when the system player waits to play because it has no item
  /// (`AVPlayer.WaitingReason.noItemToPlay`); throws `TimedOut` after the time limit. The two
  /// properties may be read on any thread (`NS_SWIFT_NONISOLATED`).
  func waitUntilWaitingWithNoItem() async throws {
    let player = self.player
    try await changes.wait(for: "the system player waiting with no item") {
      player.timeControlStatus == .waitingToPlayAtSpecifiedRate
        && player.reasonForWaitingToPlay == .noItemToPlay
    }
  }
}
