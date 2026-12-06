import SourceAPI
import SourceFake
import Testing

@testable import FeatureSoundCheck

/// The model of the sound check on the fake source, with its player at volume 0: a tap, the gate,
/// "Stop", the end of the sound and the exit from the screen. Spec E-02, C10. Every wait ends at
/// an event or at a time limit, and the tests run one at a time: they share the audio session of
/// the process.
@MainActor
@Suite(.serialized, .timeLimit(.minutes(2))) struct SoundCheckModelTests {
  typealias Support = SoundCheckTestSupport

  private let loadingLine = "Loading\u{2026}"

  // MARK: - The states of the table

  @Test func beforeATapTheScreenIsIdleWithTheButtonAndNoLine() {
    let model = Support.model(of: Support.fakeSource())

    #expect(model.state == .idle)
    #expect(model.buttonTitle == "Play test sound")
    #expect(model.isButtonEnabled)
    #expect(model.line == nil)
  }

  /// The first track of the first collection of the standard catalog plays, and nothing of the
  /// second book is read.
  @Test func aTapLeadsThroughLoadingToPlayingWithTheFirstTrackOfTheStandardCatalog() async throws {
    let fake = Support.fakeSource()
    let model = Support.model(of: fake)

    model.tap()

    #expect(model.state == .loading)
    #expect(model.buttonTitle == "Play test sound")
    #expect(!model.isButtonEnabled)
    #expect(model.line == loadingLine)
    try await Support.wait(for: .playing, in: model)
    #expect(model.buttonTitle == "Stop")
    #expect(model.isButtonEnabled)
    #expect(model.line == "Playing")
    let reads = fake.reads
    #expect(!reads.isEmpty)
    #expect(reads.allSatisfy { $0.track == Support.soundCheck })
    model.tap()
    #expect(model.state == .idle)
  }

  /// A catalog of two books of two tracks: only the first track of the first book is read.
  @Test func theTrackThatPlaysIsTheFirstOfTheFirstCollectionWhateverTheCatalogHolds() async throws {
    let fake = Support.fakeSource(Support.fourTracks)
    let model = Support.model(of: fake)

    model.tap()
    try await Support.state(of: model) { $0 != .loading }

    let tracks = Set(fake.reads.map(\.track))
    #expect(tracks == [TrackRef(rawValue: "first/one")])
    model.leave()
  }

  // MARK: - The gate

  /// While a call of the tap waits at the gate the state is loading, the button is disabled, and
  /// a second tap does nothing: when the gate opens one track plays, once.
  @Test(arguments: [
    FakeSource.Call.collections, .tracks, .open, .read,
  ])
  func whileACallIsHeldTheStateIsLoadingAndASecondTapDoesNothing(
    held kind: FakeSource.Call
  ) async throws {
    let fake = Support.fakeSource()
    let source = CountingSource(base: fake)
    let model = Support.model(of: source)
    fake.closeGate(for: kind)

    model.tap()
    try await fake.waitUntilWaiting(1, for: kind)

    #expect(model.state == .loading)
    #expect(!model.isButtonEnabled)
    #expect(model.buttonTitle == "Play test sound")
    #expect(model.line == loadingLine)
    model.tap()
    model.tap()
    #expect(model.state == .loading)
    #expect(fake.waitingCallCount(for: kind) == 1)

    fake.openGate(for: kind)
    try await Support.wait(for: .playing, in: model)
    #expect(source.count(of: .collections) == 1)
    #expect(source.count(of: .tracks) == 1)
    #expect(source.count(of: .open) == 1)
    #expect(fake.reads.allSatisfy { $0.track == Support.soundCheck })
    model.tap()
    #expect(model.state == .idle)
  }

  // MARK: - Stop and the end of the sound

  @Test func stopWhilePlayingLeadsToIdleWithTheButtonAndNoLine() async throws {
    let model = Support.model(of: Support.fakeSource())
    model.tap()
    try await Support.wait(for: .playing, in: model)
    #expect(model.buttonTitle == "Stop")

    model.tap()

    #expect(model.state == .idle)
    #expect(model.buttonTitle == "Play test sound")
    #expect(model.isButtonEnabled)
    #expect(model.line == nil)
  }

  /// What the player still reports about the sound that was stopped does not change the screen,
  /// and the next tap plays again.
  @Test func aTapAfterStopPlaysAgain() async throws {
    let fake = Support.fakeSource()
    let source = CountingSource(base: fake)
    let model = Support.model(of: source)
    model.tap()
    try await Support.wait(for: .playing, in: model)
    model.tap()
    #expect(model.state == .idle)

    model.tap()

    #expect(model.state == .loading)
    try await Support.wait(for: .playing, in: model)
    #expect(source.count(of: .open) == 2)
    model.tap()
    #expect(model.state == .idle)
  }

  /// A sound of 1 second: it plays to its end, whose idle the screen shows, the whole file read.
  /// The second round shows that the end leaves the button ready.
  @Test func theEndOfTheSoundLeadsToIdleWithTheButtonAndNoLine() async throws {
    let fake = Support.fakeSource(Support.shortCatalog)
    let model = Support.model(of: fake)
    let track = TrackRef(rawValue: "short/short")

    for round in 1...2 {
      model.tap()
      #expect(model.state == .loading, "Round \(round)")
      let ended = try await Support.wait(for: .idle, in: model)

      #expect(ended == .idle, "Round \(round)")
      #expect(model.buttonTitle == "Play test sound", "Round \(round)")
      #expect(model.isButtonEnabled, "Round \(round)")
      #expect(model.line == nil, "Round \(round)")
      let bytes = Support.bytesReturned(for: track, in: fake)
      #expect(bytes >= Support.oneSecondBytes * Int64(round), "Round \(round)")
    }
  }

  // MARK: - Leaving the screen

  @Test func leavingWhileTheSoundPlaysStopsItAndTheScreenIsIdle() async throws {
    let model = Support.model(of: Support.fakeSource())
    model.tap()
    try await Support.wait(for: .playing, in: model)

    model.leave()

    #expect(model.state == .idle)
    #expect(model.buttonTitle == "Play test sound")
    #expect(model.line == nil)
  }

  /// The tap is cancelled while its call waits at the gate: nothing is asked of the source after
  /// it, and the next tap plays once.
  @Test func leavingWhileTheCallsOfTheSourceWaitEndsThemAndTheScreenIsIdle() async throws {
    let fake = Support.fakeSource()
    let source = CountingSource(base: fake)
    let model = Support.model(of: source)
    fake.closeGate(for: .collections)
    model.tap()
    try await fake.waitUntilWaiting(1, for: .collections)

    model.leave()

    #expect(model.state == .idle)
    #expect(fake.waitingCallCount(for: .collections) == 0)
    fake.openGate(for: .collections)
    model.tap()
    try await Support.wait(for: .playing, in: model)
    #expect(source.count(of: .collections) == 2)
    #expect(source.count(of: .tracks) == 1)
    #expect(source.count(of: .open) == 1)
    model.tap()
  }

  /// The tap is stopped while the player waits for the bytes: the screen is idle, and the bytes
  /// that come later start no sound.
  @Test func leavingWhileThePlayerWaitsForItsBytesEndsThePlayAndTheScreenIsIdle() async throws {
    let fake = Support.fakeSource()
    let source = CountingSource(base: fake)
    let model = Support.model(of: source)
    fake.closeGate(for: .read)
    model.tap()
    try await fake.waitUntilWaiting(1, for: .read)

    model.leave()

    #expect(model.state == .idle)
    fake.openGate(for: .read)
    model.tap()
    try await Support.wait(for: .playing, in: model)
    #expect(source.count(of: .open) == 2)
    model.tap()
  }

  @Test func leavingWhileIdleChangesNothing() {
    let model = Support.model(of: Support.fakeSource())

    model.leave()

    #expect(model.state == .idle)
    #expect(model.line == nil)
  }
}
