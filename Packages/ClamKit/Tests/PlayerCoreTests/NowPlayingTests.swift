import AVFoundation
import Foundation
import MediaPlayer
import SourceAPI
import SourceFake
import Testing

@testable import PlayerCore

/// The now-playing part of the minimal player on the simulator: what the system's Now Playing
/// holds, read back from `MPNowPlayingInfoCenter`, the state of every command of
/// `MPRemoteCommandCenter`, and the commands driven through the entry point their handlers call.
/// Spec E-09, "The now-playing part of `PlayerCore`", C7; ticket T2. The info center and the
/// command center are one per process, so these tests are in the suite of the player and run one
/// at a time, as its tests do; each leaves the info nil and every command as it found it.
extension MinimalPlayerTests {
  typealias Now = NowPlayingSupport

  // MARK: - The commands

  /// With the part on, play, pause and toggle are enabled and every other command of the center
  /// is disabled: all 20 commands that the SDK declares on `MPRemoteCommandCenter`.
  @Test func withThePartOnPlayPauseAndToggleAreEnabledAndEveryOtherCommandIsDisabled()
    async throws
  {
    try await Now.withPlayer { _ in
      let states = Now.enabledStates()
      #expect(states.count == 20)
      for (name, isEnabled) in states {
        #expect(isEnabled == Now.answered.contains(name), "the command \(name)")
      }
    }
  }

  /// A player with the part off, the default, publishes nothing while it plays and after a pause
  /// it did not ask for, and changes the state of no command.
  @Test func aPlayerWithThePartOffPublishesNothingAndChangesNoCommand() async throws {
    let before = Now.enabledStates()
    #expect(Now.info == nil)
    let source = Support.fakeSource()
    let track = try await Support.track(Support.soundCheck, of: source)
    let player = MinimalPlayer(volume: 0)
    let states = StateRecorder(player)
    #expect(player.nowPlaying == nil)
    #expect(Now.enabledStates() == before)

    player.play(track, of: source, bookTitle: "Sound check")
    try await states.next(until: .playing)

    #expect(Now.info == nil)
    #expect(Now.enabledStates() == before)
    player.player.pause()
    #expect(try await states.next() == .idle)
    #expect(Now.info == nil)
    #expect(Now.enabledStates() == before)
  }

  /// When the player with the part goes away while it plays, the info goes off and every command
  /// has its state from before the player was made.
  @Test func whenThePlayerIsGoneTheInfoIsOffAndTheCommandsAreAsBefore() async throws {
    let before = Now.enabledStates()
    let source = Support.fakeSource()
    let track = try await Support.track(Support.soundCheck, of: source)
    var player: MinimalPlayer? = MinimalPlayer(volume: 0, publishesNowPlaying: true)
    weak let gone = player
    let states = StateRecorder(try #require(player))
    player?.play(track, of: source, bookTitle: "Sound check")
    try await states.next(until: .playing)
    #expect(Now.info != nil)
    #expect(Now.enabledStates() != before)

    player = nil

    #expect(gone == nil)
    #expect(Now.info == nil)
    #expect(Now.enabledStates() == before)
  }

  // MARK: - While it plays

  /// Nothing is published while the chapter loads. While it plays, the info holds the title of the
  /// chapter, the title of the book as the album title, the duration, the elapsed time and the
  /// rate 1, and no other key: no artwork.
  @Test func whileItPlaysTheInfoHoldsTheChapterTheBookTheDurationTheTimeAndTheRate1()
    async throws
  {
    try await Now.withPlayer { player in
      let source = Support.fakeSource()
      let track = try await Support.track(Support.soundCheck, of: source)
      let states = StateRecorder(player)
      source.closeGate(for: .open)

      player.play(track, of: source, bookTitle: "Sound check")
      try await source.waitUntilWaiting(1, for: .open)

      #expect(Now.info == nil)
      source.openGate(for: .open)
      try await states.next(until: .playing)
      let info = try #require(Now.info)
      #expect(Set(info.keys) == Now.publishedKeys)
      #expect(info[MPMediaItemPropertyArtwork] == nil)
      #expect(Now.title == "Rising scale")
      #expect(Now.album == "Sound check")
      #expect(abs(try #require(Now.duration) - 30) < 0.5)
      #expect(try #require(Now.elapsed) < 1)
      #expect(Now.rate == 1)
    }
  }

  // MARK: - Pause and play

  /// Pause stops the player and frees its item; the chapter stays, with the elapsed time where it
  /// stopped and the rate 0.
  @Test func pauseStopsThePlayerAndKeepsTheChapterAtItsTimeWithTheRate0() async throws {
    try await Now.withPlayer { player in
      let source = Support.fakeSource()
      let track = try await Support.track(Support.soundCheck, of: source)
      let states = StateRecorder(player)
      player.play(track, of: source, bookTitle: "Sound check")
      try await states.next(until: .playing)
      try await Now.waitUntilPlayed(player, for: 0.5)
      let stoppedAt = player.player.currentTime().seconds

      let status = player.nowPlaying?.handle(.pause)

      #expect(status == .success)
      #expect(player.state == .idle)
      #expect(player.player.currentItem == nil)
      #expect(try await states.next() == .idle)
      #expect(Now.title == "Rising scale")
      #expect(Now.album == "Sound check")
      #expect(abs(try #require(Now.duration) - 30) < 0.5)
      let elapsed = try #require(Now.elapsed)
      #expect(elapsed >= 0.5)
      #expect(abs(elapsed - stoppedAt) < 0.1)
      #expect(Now.rate == 0)
    }
  }

  /// Play after a pause plays the chapter again from 0: a new read at byte 0, and the info at the
  /// time 0 and the rate 1. Until it plays, the paused chapter stays at the rate 0.
  @Test func playAfterAPausePlaysTheChapterAgainFromZero() async throws {
    try await Now.withPlayer { player in
      let source = Support.fakeSource()
      let track = try await Support.track(Support.soundCheck, of: source)
      let states = StateRecorder(player)
      player.play(track, of: source, bookTitle: "Sound check")
      try await states.next(until: .playing)
      try await Now.waitUntilPlayed(player, for: 0.5)
      _ = player.nowPlaying?.handle(.pause)
      try await states.next(until: .idle)
      let readsBefore = source.reads.count

      let status = player.nowPlaying?.handle(.play)

      #expect(status == .success)
      #expect(player.state == .loading)
      #expect(Now.rate == 0)
      try await states.next(until: .playing)
      #expect(player.player.currentTime().seconds < 1)
      #expect(source.reads.dropFirst(readsBefore).contains { $0.offset == 0 })
      #expect(Now.title == "Rising scale")
      #expect(Now.album == "Sound check")
      #expect(try #require(Now.elapsed) < 1)
      #expect(Now.rate == 1)
    }
  }

  /// Toggle pauses while the player plays, and plays the chapter again from 0 otherwise.
  @Test func toggleWhileItPlaysPausesAndOtherwisePlaysAgain() async throws {
    try await Now.withPlayer { player in
      let source = Support.fakeSource()
      let track = try await Support.track(Support.soundCheck, of: source)
      let states = StateRecorder(player)
      player.play(track, of: source, bookTitle: "Sound check")
      try await states.next(until: .playing)

      #expect(player.nowPlaying?.handle(.togglePlayPause) == .success)

      #expect(try await states.next() == .idle)
      #expect(Now.title == "Rising scale")
      #expect(Now.rate == 0)
      #expect(player.nowPlaying?.handle(.togglePlayPause) == .success)
      #expect(try await states.next(until: .playing) == [.loading, .playing])
      #expect(player.player.currentTime().seconds < 1)
      #expect(Now.rate == 1)
    }
  }

  /// Before any chapter was asked to play, play and toggle do nothing and say that there is
  /// nothing to play; pause changes nothing either.
  @Test func beforeAnyChapterPlayAndToggleDoNothing() async throws {
    try await Now.withPlayer { player in
      let states = StateRecorder(player)
      let first = try await states.next()
      #expect(first == .idle)

      #expect(player.nowPlaying?.handle(.play) == .noActionableNowPlayingItem)
      #expect(player.nowPlaying?.handle(.togglePlayPause) == .noActionableNowPlayingItem)
      #expect(player.nowPlaying?.handle(.pause) == .success)

      #expect(player.state == .idle)
      #expect(player.player.currentItem == nil)
      #expect(states.unread.isEmpty)
      #expect(Now.info == nil)
    }
  }

  // MARK: - Off Now Playing

  /// At the end of the chapter the info goes off; play then plays the last chapter again from 0.
  @Test func theEndOfTheChapterTakesItOffAndPlayPlaysItAgain() async throws {
    try await Now.withPlayer { player in
      let source = Support.fakeSource()
      let track = try await Support.track(Support.oneSecond, of: source)
      let states = StateRecorder(player)
      player.play(track, of: source, bookTitle: "Short")
      try await states.next(until: .playing)
      #expect(Now.title == "One second")

      try await states.next(until: .idle)

      #expect(Now.info == nil)
      let readsBefore = source.reads.count
      #expect(player.nowPlaying?.handle(.play) == .success)
      try await states.next(until: .playing)
      #expect(source.reads.dropFirst(readsBefore).contains { $0.offset == 0 })
      #expect(Now.title == "One second")
      #expect(Now.album == "Short")
      #expect(Now.rate == 1)
      try await states.next(until: .idle)
      #expect(Now.info == nil)
    }
  }

  /// A failure while the chapter plays takes it off.
  @Test func aFailureWhileItPlaysTakesTheChapterOff() async throws {
    try await Now.withPlayer { player in
      let source = Support.fakeSource()
      let track = try await Support.track(Support.soundCheck, of: source)
      let states = StateRecorder(player)
      player.play(track, of: source, bookTitle: "Sound check")
      try await states.next(until: .playing)
      #expect(Now.info != nil)
      let session = try #require(player.session)

      player.streamFailed(.source(.network), in: session)

      #expect(try await states.next() == .failed(.source(.network)))
      #expect(Now.info == nil)
    }
  }

  /// A failure of the play that the play command asked for takes the paused chapter off; play
  /// then plays the last chapter again.
  @Test func aFailureOfThePlayCommandTakesThePausedChapterOffAndPlayTriesAgain() async throws {
    try await Now.withPlayer { player in
      let source = Support.fakeSource()
      let track = try await Support.track(Support.soundCheck, of: source)
      let states = StateRecorder(player)
      player.play(track, of: source, bookTitle: "Sound check")
      try await states.next(until: .playing)
      _ = player.nowPlaying?.handle(.pause)
      try await states.next(until: .idle)
      #expect(Now.rate == 0)
      source.failNext(.open, with: .network)

      _ = player.nowPlaying?.handle(.play)

      #expect(
        try await states.next(until: .failed(.source(.network)))
          == [.loading, .failed(.source(.network))])
      #expect(Now.info == nil)
      _ = player.nowPlaying?.handle(.play)
      try await states.next(until: .playing)
      #expect(Now.title == "Rising scale")
      #expect(Now.rate == 1)
    }
  }

  /// A pause that the player did not ask for, as at an interruption, takes the chapter off; play
  /// then plays it again from 0.
  @Test func aPauseThePlayerDidNotAskForTakesTheChapterOffAndPlayPlaysItAgain() async throws {
    try await Now.withPlayer { player in
      let source = Support.fakeSource()
      let track = try await Support.track(Support.soundCheck, of: source)
      let states = StateRecorder(player)
      player.play(track, of: source, bookTitle: "Sound check")
      try await states.next(until: .playing)
      #expect(Now.info != nil)

      player.player.pause()

      #expect(try await states.next() == .idle)
      #expect(Now.info == nil)
      #expect(player.nowPlaying?.handle(.play) == .success)
      try await states.next(until: .playing)
      #expect(player.player.currentTime().seconds < 1)
      #expect(Now.title == "Rising scale")
      #expect(Now.rate == 1)
    }
  }

  /// `stop()` takes the chapter off, both while it plays and after a pause.
  @Test func stopTakesTheChapterOff() async throws {
    try await Now.withPlayer { player in
      let source = Support.fakeSource()
      let track = try await Support.track(Support.soundCheck, of: source)
      let states = StateRecorder(player)
      player.play(track, of: source, bookTitle: "Sound check")
      try await states.next(until: .playing)

      player.stop()

      #expect(Now.info == nil)
      player.play(track, of: source, bookTitle: "Sound check")
      try await states.next(until: .playing)
      _ = player.nowPlaying?.handle(.pause)
      #expect(Now.rate == 0)
      player.stop()
      #expect(Now.info == nil)
    }
  }

  // MARK: - A new play

  /// A new play while a chapter plays keeps that chapter at its time and the rate 0 while the new
  /// one loads, and the new one replaces it when it plays.
  @Test func aNewPlayKeepsTheChapterThatPlayedAtTheRate0UntilTheNewOnePlays() async throws {
    try await Now.withPlayer { player in
      let source = Support.fakeSource()
      let first = try await Support.track(Support.soundCheck, of: source)
      let second = try await Support.track(Support.twelveHours, of: source)
      let states = StateRecorder(player)
      player.play(first, of: source, bookTitle: "Sound check")
      try await states.next(until: .playing)
      try await Now.waitUntilPlayed(player, for: 0.5)
      source.closeGate(for: .read)

      player.play(second, of: source, bookTitle: "Twelve hours")
      try await source.waitUntilWaiting(1, for: .read)

      #expect(player.state == .loading)
      #expect(Now.title == "Rising scale")
      #expect(try #require(Now.elapsed) >= 0.5)
      #expect(Now.rate == 0)
      source.openGate(for: .read)
      try await states.next(until: .playing)
      #expect(Now.title == "Twelve hours in one file")
      #expect(Now.album == "Twelve hours")
      #expect(abs(try #require(Now.duration) - 43_200) < 60)
      #expect(try #require(Now.elapsed) < 1)
      #expect(Now.rate == 1)
    }
  }
}

/// What the tests of the now-playing part share: the info read back from the system, the state of
/// every command of the center, a player with the part on that is let go at the end, and a wait
/// for the time of the system player.
@MainActor
enum NowPlayingSupport {
  /// The keys the part publishes while it plays.
  static let publishedKeys: Set<String> = [
    MPMediaItemPropertyTitle, MPMediaItemPropertyAlbumTitle, MPMediaItemPropertyPlaybackDuration,
    MPNowPlayingInfoPropertyElapsedPlaybackTime, MPNowPlayingInfoPropertyPlaybackRate,
  ]

  /// The commands the part answers, by the names of their properties.
  static let answered: Set<String> = ["playCommand", "pauseCommand", "togglePlayPauseCommand"]

  /// Every command that the SDK declares on `MPRemoteCommandCenter`
  /// (`MediaPlayer/MPRemoteCommandCenter.h`), by the name of its property. The runtime lists more:
  /// those are no API and the tests do not touch them.
  static let publicCommands: [String] = [
    "pauseCommand", "playCommand", "stopCommand", "togglePlayPauseCommand",
    "enableLanguageOptionCommand", "disableLanguageOptionCommand", "changePlaybackRateCommand",
    "changeRepeatModeCommand", "changeShuffleModeCommand", "nextTrackCommand",
    "previousTrackCommand", "skipForwardCommand", "skipBackwardCommand", "seekForwardCommand",
    "seekBackwardCommand", "changePlaybackPositionCommand", "ratingCommand", "likeCommand",
    "dislikeCommand", "bookmarkCommand",
  ]

  static var info: [String: Any]? { MPNowPlayingInfoCenter.default().nowPlayingInfo }
  static var title: String? { info?[MPMediaItemPropertyTitle] as? String }
  static var album: String? { info?[MPMediaItemPropertyAlbumTitle] as? String }
  static var duration: Double? { info?[MPMediaItemPropertyPlaybackDuration] as? Double }
  static var elapsed: Double? { info?[MPNowPlayingInfoPropertyElapsedPlaybackTime] as? Double }
  static var rate: Double? { info?[MPNowPlayingInfoPropertyPlaybackRate] as? Double }

  /// Every command of `publicCommands` on the shared command center, by its name.
  static func commands() -> [String: MPRemoteCommand] {
    let center = MPRemoteCommandCenter.shared()
    var commands: [String: MPRemoteCommand] = [:]
    for name in publicCommands {
      commands[name] = center.value(forKey: name) as? MPRemoteCommand
    }
    return commands
  }

  /// Whether each command of the center is enabled now.
  static func enabledStates() -> [String: Bool] {
    commands().mapValues(\.isEnabled)
  }

  /// Runs `body` with a player of volume 0 whose part is on. Then it stops the player, lets it go,
  /// and checks that the player is gone, that the info is nil and that every command has its
  /// state from before.
  static func withPlayer(
    _ body: (MinimalPlayer) async throws -> Void,
    sourceLocation: SourceLocation = #_sourceLocation
  ) async throws {
    let before = enabledStates()
    #expect(info == nil, "the info before the test", sourceLocation: sourceLocation)
    var player: MinimalPlayer? = MinimalPlayer(volume: 0, publishesNowPlaying: true)
    weak let gone = player
    var failure: (any Error)?
    do {
      try await body(try #require(player))
    } catch {
      failure = error
    }
    player?.stop()
    player = nil
    #expect(gone == nil, "the player is let go", sourceLocation: sourceLocation)
    #expect(info == nil, "the info after the test", sourceLocation: sourceLocation)
    #expect(
      enabledStates() == before, "the commands after the test", sourceLocation: sourceLocation)
    if let failure {
      throw failure
    }
  }

  /// Returns when the system player of `player` has played `seconds` of its item; throws
  /// `TimedOut` after the time limit.
  static func waitUntilPlayed(_ player: MinimalPlayer, for seconds: Double) async throws {
    let time = TestLocked(0.0)
    let changes = Condition()
    let observer = player.player.addPeriodicTimeObserver(
      forInterval: CMTime(value: 1, timescale: 20), queue: .main
    ) { @Sendable now in
      time.withLock { $0 = now.seconds }
      changes.changed()
    }
    defer { player.player.removeTimeObserver(observer) }
    try await changes.wait(for: "\(seconds) seconds played") {
      time.withLock { $0 } >= seconds
    }
  }
}
