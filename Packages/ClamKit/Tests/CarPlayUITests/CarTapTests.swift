import CarPlay
import MediaPlayer
import PlayerCore
import SourceAPI
import SourceFake
import Testing

@testable import CarPlayUI

/// A tap on a row of the car scene on the fake source, with the real minimal player at volume 0
/// and a stand-in for the interface controller: what plays, when Now Playing is pushed, the
/// alert, the completion of the row, and the titles that go to Now Playing. Spec E-09, C4 and C7.
/// The gate of the fake source holds the loading states, and the tests run one at a time: they
/// share the audio session, the system's Now Playing and its command center of the process.
@MainActor
@Suite(.serialized, .timeLimit(.minutes(2))) struct CarTapTests {
  typealias Support = CarTestSupport

  /// A screen over `fake` with its own player of volume 0, its stand-in and its loaded list. The
  /// player has the now-playing part only when the test asks for it.
  @MainActor private struct Scene {
    let fake: FakeSource
    let interface = RecordingInterface()
    let player: MinimalPlayer
    let screen: CarScreen

    init(_ fake: FakeSource, publishesNowPlaying: Bool = false) async {
      self.fake = fake
      player = MinimalPlayer(volume: 0, publishesNowPlaying: publishesNowPlaying)
      screen = CarScreen(interface: interface, source: fake, player: player)
      let player = self.player
      interface.probe = { player.state }
      await screen.listing?.value
    }

    func row(_ title: String) throws -> CPListItem {
      try #require(Support.row(title, in: screen.list))
    }

    /// Taps the row and waits for its completion.
    func tap(_ title: String) async throws {
      await Tap.on(try row(title)).completed()
    }

    func finish() {
      screen.disconnect()
      player.stop()
    }
  }

  private func alertTitle(_ alert: CPAlertTemplate) -> String? {
    alert.titleVariants.first
  }

  // MARK: - Playing

  /// The first track of the book plays, from its start, with the player of the scene; Now
  /// Playing is pushed once, and only when the sound has started.
  @Test func aTapPlaysTheFirstTrackAndPushesNowPlayingOnceWhenItPlays() async throws {
    let scene = await Scene(Support.fakeSource(Support.threeBooks))

    try await scene.tap("First")

    #expect(scene.player.state == .playing)
    #expect(scene.interface.pushes.count == 1)
    #expect(scene.interface.pushes.first === CPNowPlayingTemplate.shared)
    #expect(scene.interface.stateAtPush == [.playing])
    #expect(scene.interface.alerts.isEmpty)
    #expect(scene.interface.roots.count == 1)
    let reads = scene.fake.reads
    #expect(Set(reads.map(\.track)) == [TrackRef(rawValue: "first/one")])
    #expect(reads.contains { $0.offset == 0 })
    scene.finish()
  }

  @Test func theStandardCatalogPlaysTheSoundCheckAndThenTheTwelveHours() async throws {
    let scene = await Scene(Support.fakeSource())

    try await scene.tap("Sound check")
    #expect(Set(scene.fake.reads.map(\.track)) == [TrackRef(rawValue: "sound-check/scale")])
    try await scene.tap("Twelve hours")

    #expect(scene.player.state == .playing)
    #expect(scene.interface.pushes.count == 2)
    #expect(
      scene.fake.reads.contains { $0.track == TrackRef(rawValue: "twelve-hours/twelve-hours") })
    scene.finish()
  }

  /// The tap hands the title of the chapter and the title of the book to the player: with the
  /// now-playing part on, the system's Now Playing holds "Rising scale" and "Sound check" while it
  /// plays (spec E-09, C7; ticket T2, AC3). The stop at the end takes them off.
  @Test func aTapHandsTheTitlesOfTheChapterAndOfTheBookToNowPlaying() async throws {
    let center = MPNowPlayingInfoCenter.default()
    #expect(center.nowPlayingInfo == nil)
    let scene = await Scene(Support.fakeSource(), publishesNowPlaying: true)

    try await scene.tap("Sound check")

    #expect(scene.player.state == .playing)
    let info = try #require(center.nowPlayingInfo)
    #expect(info[MPMediaItemPropertyTitle] as? String == "Rising scale")
    #expect(info[MPMediaItemPropertyAlbumTitle] as? String == "Sound check")
    scene.finish()
    #expect(center.nowPlayingInfo == nil)
  }

  // MARK: - While a row loads

  /// The completion is not called, and nothing is pushed, while the track is not open.
  @Test(arguments: [FakeSource.Call.tracks, .open])
  func theCompletionAndTheNowPlayingWaitForTheSound(held kind: FakeSource.Call) async throws {
    let scene = await Scene(Support.fakeSource())
    scene.fake.closeGate(for: kind)

    let tap = Tap.on(try scene.row("Sound check"))
    try await scene.fake.waitUntilWaiting(1, for: kind)

    #expect(!tap.isComplete)
    #expect(scene.interface.pushes.isEmpty)
    #expect(scene.interface.alerts.isEmpty)
    scene.fake.openGate(for: kind)
    await tap.completed()
    #expect(scene.interface.pushes.count == 1)
    #expect(scene.interface.stateAtPush == [.playing])
    scene.finish()
  }

  /// A tap on another row while a row loads calls its own completion at once and does nothing
  /// else: no second read of the source, no second play, no push.
  @Test func aTapWhileARowLoadsCallsItsCompletionAndDoesNothing() async throws {
    let scene = await Scene(Support.fakeSource())
    scene.fake.closeGate(for: .tracks)
    let first = Tap.on(try scene.row("Sound check"))
    try await scene.fake.waitUntilWaiting(1, for: .tracks)

    let second = Tap.on(try scene.row("Twelve hours"))

    #expect(second.isComplete)
    #expect(!first.isComplete)
    #expect(scene.fake.waitingCallCount(for: .tracks) == 1)
    #expect(scene.interface.calls.count == 1)
    scene.fake.openGate(for: .tracks)
    await first.completed()
    #expect(scene.interface.pushes.count == 1)
    #expect(scene.fake.reads.allSatisfy { $0.track == TrackRef(rawValue: "sound-check/scale") })
    scene.finish()
  }

  /// A tap on the row that loads, a second time, is a tap while a row loads too.
  @Test func aSecondTapOnTheSameRowWhileItLoadsPlaysOnce() async throws {
    let scene = await Scene(Support.fakeSource())
    scene.fake.closeGate(for: .open)
    let first = Tap.on(try scene.row("Sound check"))
    try await scene.fake.waitUntilWaiting(1, for: .open)

    let second = Tap.on(try scene.row("Sound check"))

    #expect(second.isComplete)
    scene.fake.openGate(for: .open)
    await first.completed()
    #expect(scene.interface.pushes.count == 1)
    scene.finish()
  }

  // MARK: - The failures

  @Test(arguments: [
    (FakeSource.Call.tracks, SourceError.network, "network"),
    (.open, .accessDenied, "accessDenied"),
    (.tracks, .failed(code: "disk"), "failed"),
    (.read, .contentChanged, "contentChanged"),
  ])
  func aFailureOfTheSourceShowsTheAlertWithTheNameOfTheError(
    kind: FakeSource.Call, error: SourceError, word: String
  ) async throws {
    let scene = await Scene(Support.fakeSource())
    scene.fake.failNext(kind, with: error, times: kind == .read ? 1_000 : 1)

    try await scene.tap("Sound check")

    let alert = try #require(scene.interface.alerts.first)
    #expect(scene.interface.alerts.count == 1)
    #expect(alertTitle(alert) == "The book did not play: \(word)")
    #expect(alert.actions.count == 1)
    #expect(scene.interface.pushes.isEmpty)
    scene.finish()
  }

  @Test func aTrackTheSystemDoesNotKnowShowsTheAlertWithUnplayable() async throws {
    let unknown = FakeCatalog(books: [
      FakeCatalog.Book(
        id: "unknown", title: "Unknown",
        tracks: [
          FakeCatalog.Track(
            id: "track", title: "Track", fileName: "chapter-01.xyzq",
            mimeType: "audio/x-clam-unknown", content: FakeCatalog.Content(frames: 42))
        ])
    ])
    let scene = await Scene(Support.fakeSource(unknown))

    try await scene.tap("Unknown")

    let alert = try #require(scene.interface.alerts.first)
    #expect(alertTitle(alert) == "The book did not play: unplayable")
    #expect(scene.interface.pushes.isEmpty)
    scene.finish()
  }

  /// A book with no track plays nothing and gets the alert with `notFound`, and the source is not
  /// asked to open anything.
  @Test func aBookWithoutATrackShowsTheAlertWithNotFoundAndPlaysNothing() async throws {
    let scene = await Scene(Support.fakeSource(Support.threeBooks))

    try await scene.tap("Empty")

    let alert = try #require(scene.interface.alerts.first)
    #expect(alertTitle(alert) == "The book did not play: notFound")
    #expect(scene.interface.pushes.isEmpty)
    #expect(scene.player.state == .idle)
    #expect(scene.fake.reads.isEmpty)
    scene.finish()
  }

  /// The one action of the alert is "OK", and it dismisses the alert.
  @Test func theActionOfTheAlertSaysOKAndDismissesIt() async throws {
    let scene = await Scene(Support.fakeSource(Support.threeBooks))
    try await scene.tap("Empty")
    let alert = try #require(scene.interface.alerts.first)
    let action = try #require(alert.actions.first)
    #expect(action.title == "OK")
    #expect(scene.interface.dismissals == 0)

    action.handler(action)

    #expect(scene.interface.dismissals == 1)
    scene.finish()
  }

  /// After a failure the list stays and the next tap works: the guard of a loading row is let
  /// go.
  @Test func aTapAfterAFailureIsServedAgain() async throws {
    let scene = await Scene(Support.fakeSource())
    scene.fake.failNext(.tracks, with: .network)
    try await scene.tap("Sound check")
    #expect(scene.interface.alerts.count == 1)

    try await scene.tap("Sound check")

    #expect(scene.interface.alerts.count == 1)
    #expect(scene.interface.pushes.count == 1)
    #expect(scene.player.state == .playing)
    scene.finish()
  }

  // MARK: - The end of the scene

  /// The car goes away while a row loads: the completion still comes back, and nothing is pushed
  /// or presented.
  @Test func aDisconnectWhileARowLoadsEndsItWithoutNowPlayingOrAlert() async throws {
    let scene = await Scene(Support.fakeSource())
    scene.fake.closeGate(for: .tracks)
    let tap = Tap.on(try scene.row("Sound check"))
    try await scene.fake.waitUntilWaiting(1, for: .tracks)

    scene.screen.disconnect()
    await tap.completed()

    #expect(scene.interface.pushes.isEmpty)
    #expect(scene.interface.alerts.isEmpty)
    #expect(scene.player.state == .idle)
    scene.finish()
  }
}
