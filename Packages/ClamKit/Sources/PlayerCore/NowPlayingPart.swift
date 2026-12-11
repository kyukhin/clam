import AVFoundation
import Foundation
import MediaPlayer
import SourceAPI

/// The now-playing part of a `MinimalPlayer`: what the system's Now Playing shows of the player,
/// and the remote commands it answers. Spec E-09, "The now-playing part of `PlayerCore`"; ticket
/// T2. E-08 replaces it with the real player. It is off by default: a player has it only when the
/// app target asks for it, and only the car's player does, so the sound check of E-02 publishes
/// nothing and enables no command.
///
/// - While the player plays, `MPNowPlayingInfoCenter.default().nowPlayingInfo` holds the title of
///   the chapter, the title of the book as the album title, the duration, the elapsed time and the
///   rate 1. No artwork.
/// - The commands play, pause and toggle play and pause of `MPRemoteCommandCenter.shared()` are
///   enabled and have the part's handlers. Every other command of the center is disabled.
/// - Pause stops the player and keeps the chapter with the elapsed time where it stopped and the
///   rate 0. Play plays the last chapter again from its start, also after the chapter went off;
///   before any chapter was asked for it does nothing. Toggle pauses while the player plays, and
///   plays otherwise.
/// - At the end of the chapter, at a failure, at a pause the player did not ask for and at
///   `stop()`, the info becomes nil.
/// - A new play while the player plays keeps the chapter that played, at the time where it was
///   and the rate 0, until the new chapter plays or ends. So the rate is 1 only while the player
///   plays.
///
/// When the part goes away, with its player, it takes the info off, removes its handlers, and
/// gives every command the state it had before the part was made.
///
/// The info center and the command center are one per process: a process has at most one part.
@MainActor
final class NowPlayingPart {
  /// The commands the part answers.
  enum Command: CaseIterable, Sendable {
    case play
    case pause
    case togglePlayPause
  }

  /// A chapter that was asked to play: the play command plays it again.
  struct Chapter {
    let track: MediaTrack
    let source: any MediaSource
    let bookTitle: String?
  }

  /// The player the part belongs to. It owns the part.
  private weak var player: MinimalPlayer?
  /// The last chapter asked to play, nil before the first one.
  private(set) var lastChapter: Chapter?
  /// What the part published last, nil while nothing is published.
  private var info: [String: Any]?
  /// Every command of the center with its state before the part was made.
  private let commandsBefore: [(command: MPRemoteCommand, isEnabled: Bool)]
  /// The handlers the part added, with the command each was added to.
  private var handlers: [(command: MPRemoteCommand, target: Any)] = []

  init(player: MinimalPlayer) {
    self.player = player
    let center = MPRemoteCommandCenter.shared()
    commandsBefore = Self.commands(of: center).map { ($0, $0.isEnabled) }
    for command in Self.commands(of: center) {
      command.isEnabled = false
    }
    for kind in Command.allCases {
      let command = Self.command(kind, of: center)
      command.isEnabled = true
      let target = command.addTarget { @Sendable [weak self] _ in
        Self.onMainActor { self?.handle(kind) ?? .commandFailed }
      }
      handlers.append((command, target))
    }
  }

  /// Takes the info off, removes the handlers and gives every command its state from before the
  /// part was made. The player calls it when it goes away.
  func detach() {
    for handler in handlers {
      handler.command.removeTarget(handler.target)
    }
    handlers = []
    for (command, isEnabled) in commandsBefore {
      command.isEnabled = isEnabled
    }
    publish(nil)
  }

  // MARK: - The commands

  /// What a command does. The handlers of the center call it, and so do the tests.
  func handle(_ command: Command) -> MPRemoteCommandHandlerStatus {
    guard let player else {
      return .commandFailed
    }
    switch command {
    case .play:
      guard let lastChapter else {
        return .noActionableNowPlayingItem
      }
      player.play(lastChapter.track, of: lastChapter.source, bookTitle: lastChapter.bookTitle)
      return .success
    case .pause:
      player.pauseForNowPlaying()
      return .success
    case .togglePlayPause:
      return handle(player.state == .playing ? .pause : .play)
    }
  }

  // MARK: - What the player tells

  /// The player is asked to play `chapter`. `elapsed` is the time of the chapter that plays now,
  /// if one does: it stays on Now Playing with the rate 0 until the new chapter plays or ends.
  func willPlay(_ chapter: Chapter, replacingAt elapsed: Double?) {
    lastChapter = chapter
    if let elapsed {
      stopped(at: elapsed)
    }
  }

  /// The player plays the last chapter, at `elapsed` seconds of it, which lasts `duration`
  /// seconds when that is known.
  func playing(at elapsed: Double, duration: Double?) {
    guard let lastChapter else {
      return
    }
    var info: [String: Any] = [
      MPMediaItemPropertyTitle: lastChapter.track.title,
      MPNowPlayingInfoPropertyElapsedPlaybackTime: elapsed,
      MPNowPlayingInfoPropertyPlaybackRate: 1.0,
    ]
    if let bookTitle = lastChapter.bookTitle {
      info[MPMediaItemPropertyAlbumTitle] = bookTitle
    }
    if let duration {
      info[MPMediaItemPropertyPlaybackDuration] = duration
    }
    publish(info)
  }

  /// The chapter stopped at `elapsed` seconds, by the pause command or by a new play: it stays on
  /// Now Playing with that time and the rate 0.
  func stopped(at elapsed: Double) {
    guard var info else {
      return
    }
    info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = elapsed
    info[MPNowPlayingInfoPropertyPlaybackRate] = 0.0
    publish(info)
  }

  /// The chapter ended, failed, was paused by something the player did not ask for, or was
  /// stopped: it goes off Now Playing.
  func wentOff() {
    publish(nil)
  }

  private func publish(_ info: [String: Any]?) {
    self.info = info
    MPNowPlayingInfoCenter.default().nowPlayingInfo = info
  }

  // MARK: - The center

  /// Every command of the center.
  static func commands(of center: MPRemoteCommandCenter) -> [MPRemoteCommand] {
    [
      center.pauseCommand, center.playCommand, center.stopCommand, center.togglePlayPauseCommand,
      center.enableLanguageOptionCommand, center.disableLanguageOptionCommand,
      center.changePlaybackRateCommand, center.changeRepeatModeCommand,
      center.changeShuffleModeCommand, center.nextTrackCommand, center.previousTrackCommand,
      center.skipForwardCommand, center.skipBackwardCommand, center.seekForwardCommand,
      center.seekBackwardCommand, center.changePlaybackPositionCommand, center.ratingCommand,
      center.likeCommand, center.dislikeCommand, center.bookmarkCommand,
    ]
  }

  private static func command(_ kind: Command, of center: MPRemoteCommandCenter) -> MPRemoteCommand
  {
    switch kind {
    case .play: center.playCommand
    case .pause: center.pauseCommand
    case .togglePlayPause: center.togglePlayPauseCommand
    }
  }

  /// Runs `body` on the main actor. The system calls the handlers on the main thread; if one came
  /// on another thread, its command runs on the main queue later and the handler reports success.
  private nonisolated static func onMainActor(
    _ body: @escaping @MainActor @Sendable () -> MPRemoteCommandHandlerStatus
  ) -> MPRemoteCommandHandlerStatus {
    if Thread.isMainThread {
      return MainActor.assumeIsolated { body() }
    }
    DispatchQueue.main.async {
      _ = MainActor.assumeIsolated { body() }
    }
    return .success
  }
}
