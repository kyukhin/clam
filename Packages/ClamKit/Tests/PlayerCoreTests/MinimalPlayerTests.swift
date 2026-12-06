import AVFoundation
import Foundation
import SourceAPI
import SourceFake
import Testing

@testable import PlayerCore

/// The minimal player plays through the stream adapter on the simulator: its states, the start
/// time, the failures, a new play, `stop()`, the volume and the audio session. Spec E-02, "The
/// first part of the player", C9. Every player has the volume 0, and every wait ends at an event or
/// at a time limit. The tests run one at a time: they share the audio session of the process.
@MainActor
@Suite(.serialized, .timeLimit(.minutes(1))) struct MinimalPlayerTests {
  typealias Support = PlayerTestSupport

  // MARK: - The states

  /// A track of 1.008 seconds: loading at once, playing, and idle at its end, which frees the item.
  @Test func aTrackOfOneSecondGoesLoadingPlayingIdleInThisOrder() async throws {
    let source = Support.fakeSource()
    let track = try await Support.track(Support.oneSecond, of: source)
    let player = MinimalPlayer(volume: 0)
    let states = StateRecorder(player)
    #expect(try await states.next() == .idle)

    player.play(track, of: source)

    #expect(player.state == .loading)
    #expect(try await states.next() == .loading)
    #expect(try await states.next() == .playing)
    #expect(try await states.next() == .idle)
    #expect(player.player.currentItem == nil)
    #expect(player.session == nil)
    #expect(states.unread.isEmpty)
  }

  /// While the open waits at the fake's gate the state is loading, and the system player plays
  /// nothing.
  @Test func whileTheOpenWaitsTheStateIsLoading() async throws {
    let source = Support.fakeSource()
    let track = try await Support.track(Support.soundCheck, of: source)
    let player = MinimalPlayer(volume: 0)
    let states = StateRecorder(player)
    source.closeGate(for: .open)

    player.play(track, of: source)
    try await source.waitUntilWaiting(1, for: .open)

    #expect(player.state == .loading)
    #expect(player.player.currentItem == nil)
    #expect(player.player.timeControlStatus != .playing)
    source.openGate(for: .open)
    #expect(try await states.next(until: .playing) == [.idle, .loading, .playing])
    player.stop()
  }

  /// While the reads wait at the fake's gate the item is in the system player and the state is
  /// loading; it is playing when the system player plays, and not before.
  @Test func theStateIsPlayingWhenTheSystemPlayerPlaysAndNotBefore() async throws {
    let source = Support.fakeSource()
    let track = try await Support.track(Support.soundCheck, of: source)
    let player = MinimalPlayer(volume: 0)
    let states = StateRecorder(player)
    source.closeGate(for: .read)

    player.play(track, of: source)
    try await source.waitUntilWaiting(1, for: .read)

    #expect(player.state == .loading)
    #expect(player.player.currentItem != nil)
    #expect(player.player.timeControlStatus != .playing)
    source.openGate(for: .read)
    #expect(try await states.next(until: .playing) == [.idle, .loading, .playing])
    #expect(player.player.timeControlStatus == .playing)
    player.stop()
  }

  // MARK: - The start time

  /// The 12-hour track from 11:00:00: playing within 5 seconds, at 11:00:00, with less than a
  /// quarter of the file read, and read at the byte of 11:00:00 rather than up to it. The system
  /// player may report that it plays before that read comes, so the test waits for the read.
  @Test func theTwelveHourTrackStartedAt11HoursPlaysWithin5SecondsAndReadsLessThanAQuarter()
    async throws
  {
    let fake = Support.fakeSource()
    let source = TrackedSource(base: fake)
    let track = try await Support.track(Support.twelveHours, of: source)
    let player = MinimalPlayer(volume: 0)
    let states = StateRecorder(player)
    let clock = ContinuousClock()
    Heartbeat.shared.start()
    let started = clock.now

    player.play(track, of: source, from: .seconds(11 * 3_600))
    try await states.next(until: .playing, within: .seconds(5))

    // Less the time the whole test process stood still, as the wait counts it (`WaitDeadline`).
    #expect(clock.now - started - Heartbeat.shared.stood(since: started) <= .seconds(5))
    #expect(abs(player.player.currentTime().seconds - 39_600) < 2)
    #expect(Support.bytesReturned(for: Support.twelveHours, in: fake) < Support.twelveHoursSize / 4)
    // 11 of 12 hours of a constant bitrate: byte 316,800,000.
    let tracking = source.tracking
    try await tracking.changes.wait(for: "a read at the byte of 11:00:00") {
      tracking.attempts.contains { abs($0.offset - 316_800_000) < 1_000_000 }
    }
    player.stop()
  }

  /// A start time less than 0 is the start of the track.
  @Test func aStartBeforeZeroPlaysFromTheStart() async throws {
    let source = Support.fakeSource()
    let track = try await Support.track(Support.soundCheck, of: source)
    let player = MinimalPlayer(volume: 0)
    let states = StateRecorder(player)

    player.play(track, of: source, from: .seconds(-5))
    try await states.next(until: .playing)

    #expect(player.player.currentTime().seconds < 2)
    player.stop()
  }

  /// A start time after the end of the track: the system player is at the end, and the player
  /// goes to idle and frees the item.
  @Test func aStartAfterTheEndLeadsToIdle() async throws {
    let source = Support.fakeSource()
    let track = try await Support.track(Support.oneSecond, of: source)
    let player = MinimalPlayer(volume: 0)
    let states = StateRecorder(player)
    #expect(try await states.next() == .idle)

    player.play(track, of: source, from: .seconds(5))

    let seen = try await states.next(until: .idle)
    #expect(seen.first == .loading)
    #expect(!seen.contains { if case .failed = $0 { true } else { false } })
    #expect(player.player.currentItem == nil)
  }

  // MARK: - Failures

  /// A failure set on the fake for `open`: failed with that error, and nothing is read.
  @Test(arguments: [
    SourceError.notFound, .network, .accessDenied, .authorizationRequired, .failed(code: "disk"),
  ])
  func aFailureOfOpenGivesFailedWithThatError(_ error: SourceError) async throws {
    let source = Support.fakeSource()
    let track = try await Support.track(Support.soundCheck, of: source)
    let player = MinimalPlayer(volume: 0)
    let states = StateRecorder(player)
    source.failNext(.open, with: error)

    player.play(track, of: source)

    let seen = try await states.next(until: .failed(.source(error)))
    #expect(seen == [.idle, .loading, .failed(.source(error))])
    #expect(player.state == .failed(.source(error)))
    #expect(player.player.currentItem == nil)
    #expect(source.reads.isEmpty)
  }

  /// A failure set on the fake for reads: failed with that error, the item is freed and its
  /// stream released, so no read follows.
  @Test(arguments: [
    SourceError.network, .contentChanged, .accessDenied, .rateLimited(retryAfter: .seconds(3)),
    .failed(code: "disk"),
  ])
  func aFailureOfAReadGivesFailedWithThatError(_ error: SourceError) async throws {
    let fake = Support.fakeSource()
    let source = TrackedSource(base: fake)
    let track = try await Support.track(Support.soundCheck, of: source)
    let player = MinimalPlayer(volume: 0)
    let states = StateRecorder(player)
    fake.failNext(.read, with: error)

    player.play(track, of: source)

    let seen = try await states.next(until: .failed(.source(error)))
    #expect(seen == [.idle, .loading, .failed(.source(error))])
    #expect(player.player.currentItem == nil)
    try await source.waitUntilReleased(of: Support.soundCheck)
    let reads = Support.reads(of: Support.soundCheck, in: fake)
    #expect(reads.first?.outcome == .failed(error))
    #expect(Support.reads(of: Support.soundCheck, in: fake).count == reads.count)
  }

  /// A track whose type the system does not know: failed with "unplayable", and nothing is read.
  @Test func aTrackOfATypeTheSystemDoesNotKnowGivesUnplayable() async throws {
    let source = Support.fakeSource()
    let track = try await Support.track(Support.unknownType, of: source)
    let player = MinimalPlayer(volume: 0)
    let states = StateRecorder(player)

    player.play(track, of: source)

    let seen = try await states.next(until: .failed(.unplayable))
    #expect(seen == [.idle, .loading, .failed(.unplayable)])
    #expect(player.player.currentItem == nil)
    #expect(source.reads.isEmpty)
  }

  /// An MP3 track whose bytes are no sound: the item fails, which is no error of the source, and
  /// the state is failed with "unplayable".
  @Test func aTrackWhoseBytesAreNoSoundGivesUnplayable() async throws {
    let fake = Support.fakeSource()
    let source = TrackedSource(base: fake, zeroedReads: [Support.soundCheck])
    let track = try await Support.track(Support.soundCheck, of: source)
    let player = MinimalPlayer(volume: 0)
    let states = StateRecorder(player)

    player.play(track, of: source)

    let seen = try await states.next(until: .failed(.unplayable))
    #expect(seen == [.idle, .loading, .failed(.unplayable)])
    #expect(player.player.currentItem == nil)
  }

  /// Every read of the track fails, first with `network`, then with `accessDenied`: the first
  /// failure is the state, and no other follows it.
  @Test func theFirstFailureOfTheReadsIsTheState() async throws {
    let source = TrackedSource(
      base: Support.fakeSource(),
      failingReads: [Support.soundCheck: [.network, .accessDenied]])
    let track = try await Support.track(Support.soundCheck, of: source)
    let player = MinimalPlayer(volume: 0)
    let states = StateRecorder(player)

    player.play(track, of: source)

    let seen = try await states.next(until: .failed(.source(.network)))
    #expect(seen == [.idle, .loading, .failed(.source(.network))])
    try await source.waitUntilReleased(of: Support.soundCheck)
    #expect(states.unread.isEmpty)
    #expect(player.state == .failed(.source(.network)))
  }

  /// The adapter reports two failures of one play: the first ends the play, the second goes
  /// nowhere.
  @Test func aSecondFailureOfThePlayChangesNothing() async throws {
    let source = Support.fakeSource()
    let track = try await Support.track(Support.soundCheck, of: source)
    let player = MinimalPlayer(volume: 0)
    let states = StateRecorder(player)
    source.closeGate(for: .read)
    player.play(track, of: source)
    try await source.waitUntilWaiting(1, for: .read)
    let session = try #require(player.session)

    player.streamFailed(.source(.network), in: session)
    player.streamFailed(.unplayable, in: session)

    #expect(player.state == .failed(.source(.network)))
    player.stop()
    source.openGate(for: .read)
    #expect(
      try await states.next(until: .idle) == [.idle])
    #expect(
      try await states.next(until: .idle) == [.loading, .failed(.source(.network)), .idle])
  }

  /// A failure that the asset of an earlier play reports after a new play does not touch the new
  /// one.
  @Test func aFailureOfAnEarlierPlayDoesNotReachTheNextOne() async throws {
    let source = Support.fakeSource()
    let first = try await Support.track(Support.soundCheck, of: source)
    let second = try await Support.track(Support.oneSecond, of: source)
    let player = MinimalPlayer(volume: 0)
    let states = StateRecorder(player)
    source.closeGate(for: .read)
    player.play(first, of: source)
    try await source.waitUntilWaiting(1, for: .read)
    let earlier = try #require(player.session)

    player.play(second, of: source)
    player.streamFailed(.source(.network), in: earlier)

    #expect(player.state == .loading)
    source.openGate(for: .read)
    #expect(try await states.next(until: .playing) == [.idle, .loading, .playing])
    #expect(try await states.next() == .idle)
  }

  // MARK: - A new play and stop

  /// A new play while a track plays and reads ahead: the read in flight ends at once, the first
  /// item is freed and its stream released, no read of it follows, and the states follow the
  /// second track.
  @Test func aNewPlayReplacesWhatPlays() async throws {
    let fake = Support.fakeSource()
    let source = TrackedSource(base: fake, heldReads: [Support.twelveHours: Support.heldFrom])
    let first = try await Support.track(Support.twelveHours, of: source)
    let second = try await Support.track(Support.soundCheck, of: source)
    let player = MinimalPlayer(volume: 0)
    let states = StateRecorder(player)
    player.play(first, of: source)
    try await states.next(until: .playing)
    try await source.tracking.waitUntilHeld()

    player.play(second, of: source)

    let after = ReadsMark(source)
    #expect(player.state == .loading)
    #expect(player.player.currentItem == nil)
    #expect(source.tracking.heldCount == 0)
    try await source.waitUntilReleased(of: Support.twelveHours)
    #expect(try await states.next(until: .playing) == [.loading, .playing])
    #expect(player.player.currentItem != nil)
    #expect(!Support.reads(of: Support.soundCheck, in: fake).isEmpty)
    #expect(after.readsOfCancelledTasksOnly(of: Support.twelveHours))
    #expect(source.releaseCount(of: Support.soundCheck) == 0)
    player.stop()
  }

  /// A new play while the first request of another track gets no answer: AVFoundation is not left
  /// waiting for it, and the second track plays.
  @Test func aNewPlayWhileTheFirstBytesOfAnotherTrackDoNotComePlaysTheNewTrack() async throws {
    let source = TrackedSource(
      base: Support.fakeSource(), heldReads: [Support.twelveHours: 0])
    let first = try await Support.track(Support.twelveHours, of: source)
    let second = try await Support.track(Support.soundCheck, of: source)
    let player = MinimalPlayer(volume: 0)
    let states = StateRecorder(player)
    player.play(first, of: source)
    try await source.tracking.waitUntilHeld()

    player.play(second, of: source)

    #expect(source.tracking.heldCount == 0)
    #expect(try await states.next(until: .playing) == [.idle, .loading, .playing])
    try await source.waitUntilReleased(of: Support.twelveHours)
    player.stop()
  }

  /// A new play while the open of another waits: the waiting open is cancelled, nothing of it is
  /// read, and only the second track plays.
  @Test func aNewPlayWhileLoadingReplacesTheLoad() async throws {
    let source = Support.fakeSource()
    let first = try await Support.track(Support.twelveHours, of: source)
    let second = try await Support.track(Support.oneSecond, of: source)
    let player = MinimalPlayer(volume: 0)
    let states = StateRecorder(player)
    source.closeGate(for: .open)
    player.play(first, of: source)
    try await source.waitUntilWaiting(1, for: .open)

    player.play(second, of: source)
    try await source.waitUntilWaiting(1, for: .open)
    source.openGate(for: .open)

    #expect(try await states.next(until: .idle) == [.idle])
    #expect(try await states.next(until: .idle) == [.loading, .playing, .idle])
    #expect(Support.reads(of: Support.twelveHours, in: source).isEmpty)
    #expect(!Support.reads(of: Support.oneSecond, in: source).isEmpty)
  }

  /// `stop()` while a track plays and reads ahead: idle at once, the read in flight ended, the
  /// item freed, the stream released, and no read after it.
  @Test func stopLeadsToIdleAndNoReadFollows() async throws {
    let fake = Support.fakeSource()
    let source = TrackedSource(base: fake, heldReads: [Support.twelveHours: Support.heldFrom])
    let track = try await Support.track(Support.twelveHours, of: source)
    let player = MinimalPlayer(volume: 0)
    let states = StateRecorder(player)
    player.play(track, of: source)
    try await states.next(until: .playing)
    try await source.tracking.waitUntilHeld()

    player.stop()

    let after = ReadsMark(source)
    #expect(player.state == .idle)
    #expect(player.player.currentItem == nil)
    #expect(source.tracking.heldCount == 0)
    try await source.waitUntilReleased(of: Support.twelveHours)
    #expect(after.readsOfCancelledTasksOnly(of: Support.twelveHours))
    #expect(fake.reads.allSatisfy { $0.outcome != .running })
    #expect(try await states.next() == .idle)
    #expect(states.unread.isEmpty)
  }

  /// `stop()` while the open waits: idle, and the cancelled open neither fails the player nor
  /// touches the next play.
  @Test func stopWhileLoadingLeadsToIdleAndLeavesTheNextPlayAlone() async throws {
    let source = Support.fakeSource()
    let first = try await Support.track(Support.soundCheck, of: source)
    let second = try await Support.track(Support.oneSecond, of: source)
    let player = MinimalPlayer(volume: 0)
    let states = StateRecorder(player)
    source.closeGate(for: .open)
    player.play(first, of: source)
    try await source.waitUntilWaiting(1, for: .open)

    player.stop()
    source.openGate(for: .open)
    player.play(second, of: source)

    #expect(try await states.next(until: .idle) == [.idle])
    #expect(try await states.next(until: .idle) == [.loading, .idle])
    #expect(try await states.next(until: .idle) == [.loading, .playing, .idle])
    #expect(Support.reads(of: Support.soundCheck, in: source).isEmpty)
  }

  /// `stop()` with nothing to stop: the state stays idle and nothing is yielded.
  @Test func stopWhileIdleChangesNothing() async throws {
    let player = MinimalPlayer(volume: 0)
    let states = StateRecorder(player)
    #expect(try await states.next() == .idle)

    player.stop()
    player.stop()

    #expect(player.state == .idle)
    #expect(player.player.currentItem == nil)
    #expect(states.unread.isEmpty)
  }

  /// No single instance: two players play at the same time, and stopping one leaves the other
  /// playing (spec E-09, "Decisions", 2026-12-02).
  @Test func twoPlayersPlayAtTheSameTimeAndStopApart() async throws {
    let source = Support.fakeSource()
    let track = try await Support.track(Support.soundCheck, of: source)
    let one = MinimalPlayer(volume: 0)
    let other = MinimalPlayer(volume: 0)
    let oneStates = StateRecorder(one)
    let otherStates = StateRecorder(other)

    one.play(track, of: source)
    other.play(track, of: source)
    try await oneStates.next(until: .playing)
    try await otherStates.next(until: .playing)
    one.stop()

    #expect(one.state == .idle)
    #expect(one.player.currentItem == nil)
    #expect(other.state == .playing)
    #expect(other.player.currentItem != nil)
    #expect(other.player.timeControlStatus == .playing)
    other.stop()
  }

  // MARK: - The volume and the audio session

  /// The volume given at creation is the volume of the system player, also while it plays.
  @Test func theVolumeOfTheSystemPlayerIsTheOneGivenAtCreation() async throws {
    let source = Support.fakeSource()
    let track = try await Support.track(Support.soundCheck, of: source)
    let player = MinimalPlayer(volume: 0)
    let states = StateRecorder(player)
    #expect(player.volume == 0)
    #expect(player.player.volume == 0)

    player.play(track, of: source)
    try await states.next(until: .playing)

    #expect(player.player.volume == 0)
    player.stop()
    #expect(MinimalPlayer(volume: 0.25).player.volume == 0.25)
  }

  /// A volume outside 0 to 1 is cut to it, and one that is no number is 0. No player here plays.
  @Test(
    arguments: [(-1, 0), (1.5, 1), (.nan, 0), (.infinity, 1), (1, 1), (0, 0)] as [(Float, Float)])
  func aVolumeOutsideZeroToOneIsCutToIt(_ given: Float, _ expected: Float) {
    let player = MinimalPlayer(volume: given)

    #expect(player.volume == expected)
    #expect(player.player.volume == expected)
  }

  /// While it plays, the category of the audio session is `playback`, with the default mode and
  /// no option, whatever the category was before.
  @Test(arguments: [
    AudioSessionSetting(category: .ambient, mode: .default, options: []),
    AudioSessionSetting(category: .playback, mode: .spokenAudio, options: [.mixWithOthers]),
  ])
  func theCategoryOfTheAudioSessionIsPlaybackWhileItPlays(_ before: AudioSessionSetting)
    async throws
  {
    let session = AVAudioSession.sharedInstance()
    try session.setCategory(before.category, mode: before.mode, options: before.options)
    let source = Support.fakeSource()
    let track = try await Support.track(Support.soundCheck, of: source)
    let player = MinimalPlayer(volume: 0)
    let states = StateRecorder(player)

    player.play(track, of: source)
    try await states.next(until: .playing)

    #expect(session.category == .playback)
    #expect(session.mode == .default)
    #expect(session.categoryOptions == [])
    player.stop()
  }

  // MARK: - The streams of the state

  /// A stream starts at the state of the moment it is made and sees every change after it. The
  /// track lasts 30 seconds and the test stops it, so its end cannot come before the late stream.
  @Test func aStreamStartsAtTheCurrentStateAndSeesEveryChange() async throws {
    let source = Support.fakeSource()
    let track = try await Support.track(Support.soundCheck, of: source)
    let player = MinimalPlayer(volume: 0)
    let early = StateRecorder(player)
    player.play(track, of: source)
    try await early.next(until: .playing)

    let late = StateRecorder(player)

    #expect(try await late.next() == .playing)
    player.stop()
    #expect(try await late.next() == .idle)
    // Each recorder reads its stream in a task of its own: the early one is waited for too.
    #expect(try await early.next(until: .idle) == [.idle])
    #expect(early.seen == [.idle, .loading, .playing, .idle])
    #expect(late.seen == [.playing, .idle])
  }

  /// The streams end when the player is gone.
  @Test func theStreamsEndWhenThePlayerIsGone() async throws {
    var player: MinimalPlayer? = MinimalPlayer(volume: 0)
    let states = try #require(player?.states())
    let ended = Task {
      var count = 0
      for await _ in states {
        count += 1
      }
      return count
    }

    player = nil

    #expect(await ended.value == 1)
  }
}

/// A setting of the audio session, as a test argument.
struct AudioSessionSetting: Sendable, CustomTestStringConvertible {
  let category: AVAudioSession.Category
  let mode: AVAudioSession.Mode
  let options: AVAudioSession.CategoryOptions

  var testDescription: String { "\(category.rawValue), \(mode.rawValue)" }
}
