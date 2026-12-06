import Localization
import Observation
import PlayerCore
import SourceAPI

/// The model of the sound check, the stub of stage 1: one button and, under it, one line, in the
/// five states of the table "On the phone" of spec E-02. Ticket T10.
///
/// A tap in `idle` or `failed` leads to `loading`: the model asks the source for `collections()`,
/// takes the first collection, asks `tracks(in:)`, takes its first track and plays it from the
/// start with the player. Nothing here names a source: handed another source that lists its
/// collections, the model plays that source's first track. The state is `playing` while the
/// player plays, and `idle` when the player goes idle (the end of the sound, or a pause that
/// nobody asked for). It is `failed` when a call of the source or the player fails. A tap while
/// loading does nothing, and a tap while playing is "Stop".
///
/// A source that lists no collection, or whose first collection has no track, fails with
/// `notFound`: nothing was found to play. The model never traps on it (spec E-02, "History").
///
/// The model lives on the main actor, as its player does, and the view reads it.
@MainActor
@Observable
public final class SoundCheckModel {
  /// What the screen shows, as a typed state; the texts come from `Localization` (ADR-0002,
  /// rule 5).
  public enum State: Hashable, Sendable {
    /// Nothing plays and nothing failed.
    case idle
    /// From the tap to the first sound.
    case loading
    /// The sound plays.
    case playing
    /// The sound did not play, for this reason.
    case failed(StreamFailure)
  }

  /// What the screen shows now.
  public private(set) var state: State = .idle

  /// The text of the button: "Stop" while the sound plays, else "Play test sound".
  public var buttonTitle: String {
    state == .playing ? SoundCheckStrings.stop : SoundCheckStrings.play
  }

  /// Whether the button reacts to a tap: not while loading.
  public var isButtonEnabled: Bool {
    state != .loading
  }

  /// The line under the button, or nil where the table has none.
  public var line: String? {
    switch state {
    case .idle: nil
    case .loading: SoundCheckStrings.loading
    case .playing: SoundCheckStrings.playing
    case .failed(let failure): SoundCheckStrings.failed(Self.word(of: failure))
    }
  }

  @ObservationIgnored private let source: any MediaSource
  @ObservationIgnored private let player: MinimalPlayer
  /// The calls of the source of the tap that is under way, until the player has the track.
  @ObservationIgnored private var listing: Task<Void, Never>?
  /// Follows the states of the player.
  @ObservationIgnored private var following: Task<Void, Never>?
  /// Whether the player has the track of the last tap and has not been stopped since. Only then
  /// does the screen take the state of the player.
  @ObservationIgnored private var handedOver = false

  /// A model over `source` and `player`. The model follows `player` from now on and expects to be
  /// the only one that starts it.
  public init(source: any MediaSource, player: MinimalPlayer) {
    self.source = source
    self.player = player
    let states = player.states()
    following = Task { [weak self] in
      for await _ in states {
        guard let self else {
          return
        }
        self.follow()
      }
    }
  }

  isolated deinit {
    listing?.cancel()
    following?.cancel()
  }

  // MARK: - Commands

  /// The button was tapped.
  public func tap() {
    switch state {
    case .loading:
      return
    case .playing:
      stopSound()
    case .idle, .failed:
      begin()
    }
  }

  /// The scene went to the background: the sound stops, and on return the screen is idle. This
  /// holds also when the app has the audio background mode (spec E-02, "Decisions", 2026-11-29).
  public func leave() {
    stopSound()
  }

  /// Ends the tap that is under way, stops the player, and leads to `idle`.
  private func stopSound() {
    listing?.cancel()
    listing = nil
    handedOver = false
    player.stop()
    state = .idle
  }

  // MARK: - The tap

  /// Leads to `loading` and starts the calls of the source.
  private func begin() {
    state = .loading
    handedOver = false
    let source = self.source
    listing = Task { [weak self] in
      let track: MediaTrack?
      do throws(SourceError) {
        track = try await Self.firstTrack(of: source)
      } catch {
        self?.failed(.source(error))
        return
      }
      self?.play(track)
    }
  }

  /// The first track of the first collection of `source`, or nil when there is none.
  private nonisolated static func firstTrack(of source: any MediaSource) async throws(SourceError)
    -> MediaTrack?
  {
    guard let collection = try await source.collections().first else {
      return nil
    }
    return try await source.tracks(in: collection.ref).first
  }

  /// The calls of the source ended with `track`, or with no track. Runs in the task of the tap.
  private func play(_ track: MediaTrack?) {
    guard !Task.isCancelled else {
      return
    }
    guard let track else {
      failed(.source(.notFound))
      return
    }
    listing = nil
    player.play(track, of: source)
    handedOver = true
    follow()
  }

  /// A call of the source threw `failure`: the screen shows it, unless the tap was cancelled.
  /// Runs in the task of the tap.
  private func failed(_ failure: StreamFailure) {
    guard !Task.isCancelled else {
      return
    }
    listing = nil
    state = .failed(failure)
  }

  // MARK: - The player

  /// Takes the state of the player into the state of the screen, once the player has the track of
  /// the last tap. It reads the player and not the report that woke it: a report may be older
  /// than the stop or the tap that came after it.
  private func follow() {
    guard handedOver else {
      return
    }
    switch player.state {
    case .idle: state = .idle
    case .loading: state = .loading
    case .playing: state = .playing
    case .failed(let failure): state = .failed(failure)
    }
  }

  // MARK: - The word of a failure

  /// The word the line shows for `failure`: the name of the case of `SourceError` without its
  /// associated values, or `unplayable`. One word, which kyukhin tells if the line appears
  /// (spec E-02, C12).
  nonisolated static func word(of failure: StreamFailure) -> String {
    switch failure {
    case .unplayable: "unplayable"
    case .source(let error): word(of: error)
    }
  }

  nonisolated static func word(of error: SourceError) -> String {
    switch error {
    case .unsupportedLocator: "unsupportedLocator"
    case .notFound: "notFound"
    case .accessDenied: "accessDenied"
    case .authorizationRequired: "authorizationRequired"
    case .rejected: "rejected"
    case .rateLimited: "rateLimited"
    case .network: "network"
    case .contentChanged: "contentChanged"
    case .invalidRequest: "invalidRequest"
    case .cancelled: "cancelled"
    case .failed: "failed"
    }
  }
}
