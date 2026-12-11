import AVFoundation
import Foundation
import SourceAPI

/// The minimal player: it plays one track of any source from a given time, through the stream
/// adapter, and stops. Spec E-02, "The first part of the player"; ticket T9. E-08 designs the real
/// player and may replace all of it except the adapter; the car probe of E-09 makes a second one
/// next to the one of the sound check, so nothing of it is shared but the system's audio session.
///
/// - `play(_:of:from:bookTitle:)` opens the track, makes its `StreamAsset` and an item of it,
///   and leads to `loading` at once. When the item is ready to play, a start time other than 0 is
///   a seek of the system player, without precise timing (ADR-0003, V3); then the audio session
///   gets the category `playback`, with no mode and no option, so the sound plays in silent mode,
///   and the system player plays. The state is `playing` when the system player reports that it
///   plays (`timeControlStatus`), not when it was asked to.
/// - A new play replaces what plays, and `stop()` leads to `idle`. Either way the item that played
///   is taken out of the system player, its adapter is closed, so no read of it starts any more
///   (`StreamAdapter.close()`), and nothing more of it reaches the states.
/// - A pause that the player did not ask for leads to `idle`: the system player pauses by itself
///   at an interruption and when the headphones are pulled out, at a stall, and at the end of the
///   track. The play then ends as at a stop, so the system player cannot go on by itself when the
///   interruption is over. The player does not listen to the audio session to resume anything;
///   resuming is E-08.
/// - A `SourceError` of `open`, or of a read through the adapter, leads to `failed` with that
///   error; the adapter's `unplayable`, and a failure of the item that is no error of the source,
///   lead to `failed` with `unplayable`. The first failure of a play counts: the play ends with it,
///   and what its asset reports later goes nowhere. The states are typed and hold no text
///   (ADR-0002, rule 5).
///
/// The output volume of the system player is set when the player is made and never changes.
///
/// The now-playing part (`NowPlayingPart`, spec E-09) is off unless the player is made with it:
/// then the system's Now Playing shows what the player plays, and the remote commands play, pause
/// and toggle play and pause drive it.
///
/// The player lives on the main actor, as `AVPlayer` does. What the system player and the adapter
/// report comes to it on the main queue, and is taken only while the play it belongs to is the
/// current one.
@MainActor
public final class MinimalPlayer {
  /// What the player does. Spec E-02, "The first part of the player".
  public enum State: Hashable, Sendable {
    /// Nothing plays: before the first play, after `stop()`, at the end of the track and after a
    /// pause the player did not ask for.
    case idle
    /// From `play(_:of:from:bookTitle:)` until the system player plays.
    case loading
    /// The system player plays the track.
    case playing
    /// The play ended with this failure.
    case failed(StreamFailure)
  }

  /// What the player does now.
  public private(set) var state: State = .idle
  /// The output volume of the system player, 0 to 1.
  public let volume: Float
  /// The system player under the player. Internal, so that a test can pause it from outside as
  /// the system does at an interruption (spec E-02, C13).
  let player: AVPlayer
  /// The current play, from `play(_:of:from:bookTitle:)` until it ends; nil while idle or
  /// failed.
  private(set) var session: Session?
  /// The now-playing part, nil while it is off.
  private(set) var nowPlaying: NowPlayingPart?
  /// The continuations of the streams of `states()`, by an id of their own.
  private var subscribers: [Int: AsyncStream<State>.Continuation] = [:]
  private var lastSubscriberID = 0

  /// A player whose output volume is `volume`, from 0 (silent) to 1. A value below 0 is 0, a value
  /// above 1 is 1, and a value that is not a number is 0. With `publishesNowPlaying` the player has
  /// the now-playing part; a process has at most one player with it (`NowPlayingPart`).
  public convenience init(volume: Float, publishesNowPlaying: Bool = false) {
    self.init(volume: volume, player: AVPlayer(), publishesNowPlaying: publishesNowPlaying)
  }

  /// A player over `player`, a system player of its own that nothing else uses. Internal, so that
  /// a test can give a system player that the system stops in the moment it is asked to play
  /// (spec E-02, C13).
  init(volume: Float, player: AVPlayer, publishesNowPlaying: Bool = false) {
    self.volume = volume.isNaN ? 0 : min(max(volume, 0), 1)
    self.player = player
    player.volume = self.volume
    // Apple, `AVAssetResourceLoader.setDelegate(_:queue:)`: with a delegate that loads media data
    // for playback, the player's `automaticallyWaitsToMinimizeStalling` should be false. A stall
    // then pauses the system player by itself, which is a pause the player did not ask for.
    player.automaticallyWaitsToMinimizeStalling = false
    // The end of the item pauses the system player (the default, stated here because the player
    // relies on it): the player takes that pause, as any it did not ask for, to idle.
    player.actionAtItemEnd = .pause
    if publishesNowPlaying {
      nowPlaying = NowPlayingPart(player: self)
    }
  }

  isolated deinit {
    if let session {
      tearDown(session)
    }
    nowPlaying?.detach()
    for continuation in subscribers.values {
      continuation.finish()
    }
  }

  // MARK: - Commands

  /// Plays `track` of `source` from `start`, which is cut to 0 when it is less. Replaces what
  /// plays or loads now, and leads to `loading` at once. `bookTitle` is the title of the book of
  /// the track, for the now-playing part; the title of the chapter is the one of `track`.
  public func play(
    _ track: MediaTrack, of source: any MediaSource, from start: Duration = .zero,
    bookTitle: String? = nil
  ) {
    nowPlaying?.willPlay(
      NowPlayingPart.Chapter(track: track, source: source, bookTitle: bookTitle),
      replacingAt: state == .playing ? player.currentTime().seconds : nil)
    endSession()
    let session = Session(track: track, start: Self.time(of: start))
    self.session = session
    set(.loading)
    session.task = Task { [weak self] in
      let stream: any MediaStream
      do throws(SourceError) {
        stream = try await source.open(track.ref)
      } catch {
        self?.finish(session, with: .failed(.source(error)))
        return
      }
      self?.opened(stream, in: session)
    }
  }

  /// Stops what plays or loads, and leads to `idle`. The chapter goes off Now Playing.
  public func stop() {
    endSession()
    set(.idle)
    nowPlaying?.wentOff()
  }

  /// The pause command of the now-playing part: stops what plays or loads and leads to `idle`, as
  /// `stop()` does, but the chapter stays on Now Playing, at the time where it stopped if it
  /// played.
  func pauseForNowPlaying() {
    if state == .playing {
      nowPlaying?.stopped(at: player.currentTime().seconds)
    }
    endSession()
    set(.idle)
  }

  /// A new stream of the state: the current one at once, then every change, in order. It ends when
  /// the player is gone.
  public func states() -> AsyncStream<State> {
    let (stream, continuation) = AsyncStream.makeStream(of: State.self)
    lastSubscriberID += 1
    let id = lastSubscriberID
    subscribers[id] = continuation
    continuation.yield(state)
    continuation.onTermination = { [weak self] _ in
      Task { @MainActor in
        self?.subscribers[id] = nil
      }
    }
    return stream
  }

  // MARK: - The play

  /// The track is open: its asset and its item go into the system player, which reports from now
  /// on what happens to them.
  private func opened(_ stream: any MediaStream, in session: Session) {
    guard session === self.session else {
      return
    }
    let asset = StreamAsset(stream: stream, track: session.track) { [weak self] failure in
      DispatchQueue.main.async {
        MainActor.assumeIsolated {
          self?.streamFailed(failure, in: session)
        }
      }
    }
    let item = AVPlayerItem(asset: asset)
    session.asset = asset
    session.item = item
    session.phase = .preparing
    observe(item, in: session)
    player.replaceCurrentItem(with: item)
    update(session)
  }

  /// Follows the item and the system player of `session`: their states, and a failure of the item
  /// while it plays. Every report reaches the player on the main queue.
  private func observe(_ item: AVPlayerItem, in session: Session) {
    let changed: @Sendable () -> Void = { [weak self] in
      DispatchQueue.main.async {
        MainActor.assumeIsolated {
          self?.update(session)
        }
      }
    }
    // The rate too: a pause in the moment the system player is asked to play leaves its
    // `timeControlStatus` paused before and after, and only the rate tells of it.
    session.observations = [
      item.observe(\.status) { @Sendable _, _ in changed() },
      player.observe(\.timeControlStatus) { @Sendable _, _ in changed() },
      player.observe(\.rate) { @Sendable _, _ in changed() },
    ]
    // On the simulator neither bytes that are no sound in the middle of a track (they end it) nor
    // a failed range (it stalls the system player) post this; it is kept for a failure of the
    // decoder, which would otherwise end as the pause that comes with it.
    session.notifications = [
      NotificationCenter.default.addObserver(
        forName: AVPlayerItem.failedToPlayToEndTimeNotification, object: item, queue: .main
      ) { [weak self] _ in
        MainActor.assumeIsolated {
          self?.finish(session, with: .failed(.unplayable))
        }
      }
    ]
  }

  /// Takes what the item and the system player show now, for the current play.
  func update(_ session: Session) {
    guard session === self.session, let item = session.item else {
      return
    }
    if item.status == .failed {
      finish(session, with: .failed(.unplayable))
      return
    }
    switch session.phase {
    case .opening, .seeking:
      return
    case .preparing:
      guard item.status == .readyToPlay else {
        return
      }
      guard session.start > .zero else {
        start(session)
        return
      }
      session.phase = .seeking
      player.seek(to: session.start) { [weak self] _ in
        DispatchQueue.main.async {
          MainActor.assumeIsolated {
            self?.seekEnded(in: session)
          }
        }
      }
    case .starting:
      switch player.timeControlStatus {
      case .playing:
        session.phase = .playing
        // Published first, so that whoever reacts to `playing` finds the chapter on Now Playing.
        nowPlaying?.playing(at: player.currentTime().seconds, duration: duration(of: session))
        set(.playing)
      case .paused where player.rate == 0:
        // Asked to play, the system player stopped before it played: a pause the player did not
        // ask for.
        finish(session, with: .idle)
      default:
        return
      }
    case .playing:
      if player.timeControlStatus == .paused {
        finish(session, with: .idle)
      }
    }
  }

  /// The seek to the start time ended, finished or not: the system player plays from where it is.
  private func seekEnded(in session: Session) {
    guard session === self.session, session.phase == .seeking else {
      return
    }
    start(session)
  }

  /// Sets the category of the audio session and asks the system player to play.
  private func start(_ session: Session) {
    session.phase = .starting
    // A category that cannot be set leaves the sound to the silent switch; the states have no
    // case for it (spec E-02), so the play goes on.
    try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [])
    player.play()
  }

  /// The adapter reports a failure of the stream of `session`: the first one ends the play.
  func streamFailed(_ failure: StreamFailure, in session: Session) {
    finish(session, with: .failed(failure))
  }

  /// Ends `session`, if it is the current play, with `state`.
  private func finish(_ session: Session, with state: State) {
    guard session === self.session else {
      return
    }
    tearDown(session)
    self.session = nil
    set(state)
    nowPlaying?.wentOff()
  }

  /// Ends the current play, if there is one, without a change of the state.
  private func endSession() {
    if let session {
      tearDown(session)
      self.session = nil
    }
  }

  /// Stops everything of `session`: the open, the reports, the item in the system player and the
  /// reads of its stream.
  private func tearDown(_ session: Session) {
    session.task?.cancel()
    session.task = nil
    for observation in session.observations {
      observation.invalidate()
    }
    session.observations = []
    for notification in session.notifications {
      NotificationCenter.default.removeObserver(notification)
    }
    session.notifications = []
    if session.item != nil {
      // Paused first, so that the next item does not start before its seek.
      player.pause()
      player.replaceCurrentItem(with: nil)
    }
    // AVFoundation lets go of the item's requests a moment later; the adapter stops at once.
    session.asset?.adapter.close()
    session.item = nil
    session.asset = nil
  }

  private func set(_ state: State) {
    guard state != self.state else {
      return
    }
    self.state = state
    for continuation in subscribers.values {
      continuation.yield(state)
    }
  }

  /// The length of the track of `session` in seconds: the duration of its item when the system
  /// knows it, else the one the source gave, else nil.
  private func duration(of session: Session) -> Double? {
    if let item = session.item, item.duration.isNumeric, item.duration.seconds > 0 {
      return item.duration.seconds
    }
    guard let duration = session.track.duration else {
      return nil
    }
    let (seconds, attoseconds) = duration.components
    return Double(seconds) + Double(attoseconds) / 1e18
  }

  /// `duration` as a time of the system player, 0 when it is less than 0.
  nonisolated static func time(of duration: Duration) -> CMTime {
    guard duration > .zero else {
      return .zero
    }
    let (seconds, attoseconds) = duration.components
    return CMTime(
      seconds: Double(seconds) + Double(attoseconds) / 1e18, preferredTimescale: 1_000_000)
  }
}

/// One play of a `MinimalPlayer`: what it opened and made, and how far it got.
@MainActor
final class Session {
  /// How far a play got.
  enum Phase {
    /// The track is being opened.
    case opening
    /// The item is in the system player and not ready to play yet.
    case preparing
    /// The system player seeks to the start time.
    case seeking
    /// The system player was asked to play and does not play yet.
    case starting
    /// The system player plays.
    case playing
  }

  let track: MediaTrack
  /// The time to start from.
  let start: CMTime
  var phase = Phase.opening
  /// Opens the track.
  var task: Task<Void, Never>?
  var asset: StreamAsset?
  var item: AVPlayerItem?
  var observations: [NSKeyValueObservation] = []
  var notifications: [any NSObjectProtocol] = []

  init(track: MediaTrack, start: CMTime) {
    self.track = track
    self.start = start
  }
}
