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
    #expect(system.seen.contains(.waitingToPlayAtSpecifiedRate))
    #expect(player.player.timeControlStatus != .playing)
    #expect(player.player.currentItem == nil)
    #expect(!system.seen.contains(.playing))
    #expect(player.state == .idle)
    #expect(states.unread.isEmpty)
    #expect(source.tracking.attempts.count == readsBeforeThePlay.0)
    #expect(fake.reads.count == readsBeforeThePlay.1)
  }

  /// Paused from outside in the moment it is asked to play, as the system does when it does not
  /// let the sound start: idle, and the item freed. Whether the system player reports that it
  /// plays before the pause depends on the system and on the moment: on iOS 26.4 it does in some
  /// runs and not in others, and on iOS 27.2 it did (#107, the `check` job of PR #119). So the
  /// state may be `playing` in between only if the system player reported `playing`. The two
  /// tests after it play each case on a stand-in, the same on every system.
  @Test func aPauseFromOutsideInTheMomentOfPlayLeadsToIdle() async throws {
    let source = TrackedSource(base: Support.fakeSource())
    let track = try await Support.track(Support.soundCheck, of: source)
    let player = MinimalPlayer(volume: 0)
    let states = StateRecorder(player)
    let system = SystemPlayerWatch(player.player)
    let paused = TestLocked(false)
    // The first time the rate goes above 0, in or right after the call of `play()`.
    let observation = player.player.observe(\.rate, options: [.new]) { @Sendable system, change in
      guard let rate = change.newValue, rate > 0 else {
        return
      }
      let first = paused.withLock { paused in
        defer { paused = true }
        return !paused
      }
      if first {
        system.pause()
      }
    }

    player.play(track, of: source)

    let before = try await states.next(until: .idle)
    let played = try await states.next(until: .idle)
    #expect(before == [.idle])
    expectIdleAfterAPauseInTheMomentOfPlay(played, system)
    #expect(paused.withLock { $0 })
    #expect(player.player.currentItem == nil)
    try await source.waitUntilReleased(of: Support.soundCheck)
    observation.invalidate()
  }

  /// Asked to play, the system player is stopped before it plays and before its status changes:
  /// its rate tells of it, and its `timeControlStatus` stays paused. The state is idle without
  /// playing, and the item is freed. The system player of iOS 26.4 does so when it is paused from
  /// inside the call of `play()`; a stand-in does it on every system, so that the test does not
  /// depend on when the system reports what.
  @Test func aPauseFromOutsideBeforeItPlaysLeadsToIdle() async throws {
    let source = TrackedSource(base: Support.fakeSource())
    let track = try await Support.track(Support.soundCheck, of: source)
    let stopped = ScriptedSystemPlayer(.stoppedWithinPlay)
    let player = MinimalPlayer(volume: 0, player: stopped)
    let states = StateRecorder(player)
    let system = SystemPlayerWatch(stopped)

    player.play(track, of: source)

    let before = try await states.next(until: .idle)
    let played = try await states.next(until: .idle)
    #expect(before == [.idle])
    #expect(played == [.loading, .idle])
    expectIdleAfterAPauseInTheMomentOfPlay(played, system)
    #expect(stopped.plays == 1)
    #expect(system.seen.allSatisfy { $0 == .paused })
    #expect(stopped.currentItem == nil)
    try await source.waitUntilReleased(of: Support.soundCheck)
  }

  /// Asked to play, the system player reports that it plays and is paused right after, as the
  /// one of iOS 27.2 can be in the moment of `play()`: the state goes through playing to idle, and
  /// the item is freed. A stand-in reports the two statuses one after the other on the main queue,
  /// so that the order is the same on every system.
  @Test func aPauseRightAfterTheSystemPlayerReportedPlayingGoesThroughPlaying() async throws {
    let source = TrackedSource(base: Support.fakeSource())
    let track = try await Support.track(Support.soundCheck, of: source)
    let scripted = ScriptedSystemPlayer(.reportsPlayingThenIsPaused)
    let player = MinimalPlayer(volume: 0, player: scripted)
    let states = StateRecorder(player)
    let system = SystemPlayerWatch(scripted)

    player.play(track, of: source)

    let before = try await states.next(until: .idle)
    let played = try await states.next(until: .idle)
    #expect(before == [.idle])
    #expect(played == [.loading, .playing, .idle])
    #expect(
      system.transitions == [.paused, .playing, .paused], "the system player \(system.names)")
    expectIdleAfterAPauseInTheMomentOfPlay(played, system)
    #expect(scripted.plays == 1)
    #expect(scripted.currentItem == nil)
    try await source.waitUntilReleased(of: Support.soundCheck)
  }

  /// The states of a play paused from outside in the moment it was asked to play: loading, then
  /// idle, with playing in between only if the system player reported `playing`. The watch has
  /// to have seen the system player, so that a watch that sees nothing cannot let a test pass.
  private func expectIdleAfterAPauseInTheMomentOfPlay(
    _ played: [MinimalPlayer.State], _ system: SystemPlayerWatch,
    sourceLocation: SourceLocation = #_sourceLocation
  ) {
    #expect(!system.seen.isEmpty, "the watch saw no status", sourceLocation: sourceLocation)
    let allowed: [[MinimalPlayer.State]] =
      system.seen.contains(.playing)
      ? [[.loading, .idle], [.loading, .playing, .idle]] : [[.loading, .idle]]
    #expect(
      allowed.contains(played), "states \(played), the system player \(system.names)",
      sourceLocation: sourceLocation)
  }
}

/// A system player whose answer to `play()` is scripted; everything else is the system player's
/// own. It never plays, and its `timeControlStatus` is the one of the script.
final class ScriptedSystemPlayer: AVPlayer {
  enum Script {
    /// Stopped by the system within `play()`: it announces a change of the rate, and the rate and
    /// the status stay 0 and paused.
    case stoppedWithinPlay
    /// It reports `playing` within `play()`, and `paused` in the next turn of the main queue.
    case reportsPlayingThenIsPaused
  }

  private let script: Script
  private let count = TestLocked(0)
  private let scriptedStatus = TestLocked(AVPlayer.TimeControlStatus.paused)

  init(_ script: Script) {
    self.script = script
    super.init()
  }

  /// How many times it was asked to play.
  var plays: Int { count.withLock { $0 } }

  override var timeControlStatus: AVPlayer.TimeControlStatus { scriptedStatus.withLock { $0 } }

  // `play()` may be called on any thread (`NS_SWIFT_NONISOLATED`), so the state is locked. The
  // minimal player calls it on the main queue, which the script relies on.
  override func play() {
    dispatchPrecondition(condition: .onQueue(.main))
    count.withLock { $0 += 1 }
    switch script {
    case .stoppedWithinPlay:
      willChangeValue(for: \.rate)
      didChangeValue(for: \.rate)
    case .reportsPlayingThenIsPaused:
      // The notification runs the observers now; what they queue on the main queue runs before
      // the pause.
      report(.playing)
      DispatchQueue.main.async { [self] in
        report(.paused)
      }
    }
  }

  private nonisolated func report(_ newStatus: AVPlayer.TimeControlStatus) {
    willChangeValue(for: \.timeControlStatus)
    scriptedStatus.withLock { $0 = newStatus }
    didChangeValue(for: \.timeControlStatus)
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
    // The status is read from the player: for this `@objc` enum `change.newValue` is always nil.
    observation = player.observe(\.timeControlStatus, options: [.initial]) { @Sendable player, _ in
      let status = player.timeControlStatus
      statuses.withLock { $0.append(status) }
      changes.changed()
    }
  }

  /// Every status seen, the one at the start first. The system player also notifies when the
  /// status stays the same, so a status can repeat.
  var seen: [AVPlayer.TimeControlStatus] { statuses.withLock { $0 } }

  /// `seen` without a status that repeats the one before it.
  var transitions: [AVPlayer.TimeControlStatus] {
    seen.reduce(into: []) { transitions, status in
      if transitions.last != status {
        transitions.append(status)
      }
    }
  }

  /// `seen` by name, for the message of a failed expectation.
  var names: [String] {
    seen.map { status in
      switch status {
      case .paused: "paused"
      case .waitingToPlayAtSpecifiedRate: "waiting"
      case .playing: "playing"
      @unknown default: "unknown \(status.rawValue)"
      }
    }
  }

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
