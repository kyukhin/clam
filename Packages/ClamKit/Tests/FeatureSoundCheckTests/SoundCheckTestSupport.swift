import Foundation
import Observation
import PlayerCore
import SourceAPI
import SourceFake
import Synchronization

@testable import FeatureSoundCheck

/// What the tests of the sound check share. Every player they make has the volume 0, so a run
/// makes no sound (spec E-02, "Decisions", 2026-11-29), and every wait ends at an event or at a
/// time limit that only a failure reaches, never after a `sleep`.
enum SoundCheckTestSupport {
  /// The longest a test waits for one event. A failure reaches it, a run does not: the state is
  /// awaited as an event, and a runner of GitHub Actions has stood still for about 30 seconds.
  static let limit = Duration.seconds(60)

  static let soundCheck = TrackRef(rawValue: "sound-check/scale")
  /// 42 frames of the test sound once: 8,064 bytes, 1.008 seconds.
  static let oneSecondBytes: Int64 = 42 * 192

  /// A track of 42 frames, 1.008 seconds.
  static func shortTrack(id: String = "short") -> FakeCatalog.Track {
    FakeCatalog.Track(
      id: id, title: "Short", fileName: "\(id).mp3", mimeType: "audio/mpeg",
      content: FakeCatalog.Content(frames: 42))
  }

  /// A catalog whose first track is 42 frames (1 second): the end of the sound comes soon.
  static let shortCatalog = FakeCatalog(books: [
    FakeCatalog.Book(id: "short", title: "Short", tracks: [shortTrack()])
  ])

  /// Two books of two tracks each, so that "the first track of the first collection" is one of
  /// four tracks.
  static let fourTracks = FakeCatalog(books: [
    FakeCatalog.Book(
      id: "first", title: "First", tracks: [shortTrack(id: "one"), shortTrack(id: "two")]),
    FakeCatalog.Book(
      id: "second", title: "Second", tracks: [shortTrack(id: "three"), shortTrack(id: "four")]),
  ])

  static func fakeSource(
    _ catalog: FakeCatalog = .standard, listsCollections: Bool = true
  ) -> FakeSource {
    FakeSource(
      id: SourceID(rawValue: "fake"), catalog: catalog, listsCollections: listsCollections)
  }

  /// A model over `source` and a player of volume 0.
  @MainActor
  static func model(of source: any MediaSource) -> SoundCheckModel {
    SoundCheckModel(source: source, player: MinimalPlayer(volume: 0))
  }

  /// The bytes the reads of `track` returned, by the log of `source`.
  static func bytesReturned(for track: TrackRef, in source: FakeSource) -> Int64 {
    source.reads.filter { $0.track == track }.reduce(0) { sum, read in
      if case .returned(let count) = read.outcome {
        return sum + Int64(count)
      }
      return sum
    }
  }

  /// The state of `model` once `holds` is true of it, checked at its current value and at every
  /// change. Throws `TimedOut` when it does not come within `limit`.
  @MainActor
  @discardableResult
  static func state(
    of model: SoundCheckModel, within limit: Duration = SoundCheckTestSupport.limit,
    until holds: @escaping @Sendable (SoundCheckModel.State) -> Bool
  ) async throws -> SoundCheckModel.State {
    let waiter = Task { @MainActor () -> SoundCheckModel.State? in
      for await state in Observations({ model.state }) {
        if holds(state) {
          return state
        }
      }
      return nil
    }
    let timeout = Task {
      try? await Task.sleep(for: limit)
      waiter.cancel()
    }
    let state = await withTaskCancellationHandler {
      await waiter.value
    } onCancel: {
      waiter.cancel()
    }
    timeout.cancel()
    guard let state else {
      throw TimedOut(what: "a state of the screen, which was \(model.state)", waited: limit)
    }
    return state
  }

  /// The state of `model` once it is `wanted`.
  @MainActor
  @discardableResult
  static func wait(
    for wanted: SoundCheckModel.State, in model: SoundCheckModel,
    within limit: Duration = SoundCheckTestSupport.limit
  ) async throws -> SoundCheckModel.State {
    try await state(of: model, within: limit) { $0 == wanted }
  }
}

/// The test did not see what it waited for within its time limit.
struct TimedOut: Error, CustomStringConvertible {
  let what: String
  let waited: Duration

  var description: String {
    "Timed out waiting for \(what) after \(waited.formatted(.units(allowed: [.seconds])))"
  }
}

/// A source that hands every call to a `FakeSource`, so its log, its gate and its failures see
/// them, and counts the calls that the sound check makes, so that a test knows how often it asked.
final class CountingSource: MediaSource {
  let base: FakeSource
  private let counts = Mutex<[FakeSource.Call: Int]>([:])

  init(base: FakeSource) {
    self.base = base
  }

  var id: SourceID { base.id }
  var capabilities: SourceCapabilities { base.capabilities }

  /// How many calls of `kind` the source got, those that wait at a gate included.
  func count(of kind: FakeSource.Call) -> Int {
    counts.withLock { $0[kind] ?? 0 }
  }

  private func counted(_ kind: FakeSource.Call) {
    counts.withLock { $0[kind, default: 0] += 1 }
  }

  func states() -> AsyncStream<SourceState> { base.states() }

  func submit(_ answers: [AuthFieldKind: String], to form: AuthForm.ID) async throws(SourceError) {
    counted(.submit)
    try await base.submit(answers, to: form)
  }

  func signOut() async throws(SourceError) {
    counted(.signOut)
    try await base.signOut()
  }

  func collection(at locator: String) async throws(SourceError) -> MediaCollection {
    counted(.collectionAtLocator)
    return try await base.collection(at: locator)
  }

  func collection(_ ref: CollectionRef) async throws(SourceError) -> MediaCollection {
    counted(.collection)
    return try await base.collection(ref)
  }

  func collections() async throws(SourceError) -> [MediaCollection] {
    counted(.collections)
    return try await base.collections()
  }

  func tracks(in collection: CollectionRef) async throws(SourceError) -> [MediaTrack] {
    counted(.tracks)
    return try await base.tracks(in: collection)
  }

  func open(_ track: TrackRef) async throws(SourceError) -> any MediaStream {
    counted(.open)
    return try await base.open(track)
  }
}
