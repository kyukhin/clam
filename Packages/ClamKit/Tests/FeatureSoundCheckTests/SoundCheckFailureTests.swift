import PlayerCore
import SourceAPI
import SourceFake
import Testing

@testable import FeatureSoundCheck

/// What the sound check shows when it does not play: the failed state, and in the line the word of
/// the failure. Spec E-02, C10, and the "History" entry about a source with nothing to play. The
/// tests run one at a time: they share the audio session of the process.
@MainActor
@Suite(.serialized, .timeLimit(.minutes(2))) struct SoundCheckFailureTests {
  typealias Support = SoundCheckTestSupport

  /// An error of the source and the word the line says for it.
  struct Case: Sendable, CustomTestStringConvertible {
    let error: SourceError
    let word: String

    var testDescription: String { word }
  }

  nonisolated static let cases = [
    Case(error: .notFound, word: "notFound"),
    Case(error: .network, word: "network"),
    Case(error: .contentChanged, word: "contentChanged"),
    Case(error: .accessDenied, word: "accessDenied"),
    Case(error: .rateLimited(retryAfter: .seconds(3)), word: "rateLimited"),
    Case(error: .failed(code: "disk"), word: "failed"),
  ]

  private func line(_ word: String) -> String {
    "The test sound did not play: \(word)"
  }

  // MARK: - A failure of the source

  /// A failure set on the fake, for each call the tap makes, shows as failed with the word of the
  /// error and without its associated values. The error of a read reaches the screen through the
  /// player.
  @Test(arguments: [FakeSource.Call.collections, .tracks, .open, .read], cases)
  func aFailureOfTheSourceShowsAsFailedWithTheWordOfTheError(
    kind: FakeSource.Call, failure: Case
  ) async throws {
    let fake = Support.fakeSource()
    let model = Support.model(of: fake)
    fake.failNext(kind, with: failure.error)

    model.tap()
    let state = try await Support.wait(for: .failed(.source(failure.error)), in: model)

    #expect(state == .failed(.source(failure.error)))
    #expect(model.line == line(failure.word))
    #expect(model.buttonTitle == "Play test sound")
    #expect(model.isButtonEnabled)
  }

  /// A failure ends the tap, so the next tap tries again and plays when the failure is gone.
  @Test func aTapAfterAFailurePlaysWhenTheFailureIsGone() async throws {
    let fake = Support.fakeSource()
    let model = Support.model(of: fake)
    fake.failNext(.tracks, with: .network)
    model.tap()
    try await Support.wait(for: .failed(.source(.network)), in: model)

    model.tap()

    #expect(model.state == .loading)
    #expect(model.line == "Loading\u{2026}")
    try await Support.wait(for: .playing, in: model)
    #expect(model.line == "Playing")
    model.tap()
    #expect(model.state == .idle)
  }

  /// The second failure replaces the first in the line.
  @Test func aSecondFailureReplacesTheFirstOneInTheLine() async throws {
    let fake = Support.fakeSource()
    let model = Support.model(of: fake)
    fake.failNext(.collections, with: .network)
    model.tap()
    try await Support.wait(for: .failed(.source(.network)), in: model)
    fake.failNext(.collections, with: .accessDenied)

    model.tap()

    try await Support.wait(for: .failed(.source(.accessDenied)), in: model)
    #expect(model.line == line("accessDenied"))
  }

  /// A source that does not list its collections throws `invalidRequest` from `collections()`
  /// (MS-14), and the screen shows that as its failure; nothing is read.
  @Test func aSourceThatDoesNotListItsCollectionsShowsInvalidRequest() async throws {
    let fake = Support.fakeSource(listsCollections: false)
    let model = Support.model(of: fake)

    model.tap()
    let state = try await Support.wait(for: .failed(.source(.invalidRequest)), in: model)

    #expect(state == .failed(.source(.invalidRequest)))
    #expect(model.line == line("invalidRequest"))
    #expect(fake.reads.isEmpty)
  }

  /// A track that the system cannot play: the word is `unplayable`, and no sound is made.
  @Test func aTrackTheSystemDoesNotKnowShowsUnplayable() async throws {
    let unknown = FakeCatalog(books: [
      FakeCatalog.Book(
        id: "unknown", title: "Unknown",
        tracks: [
          FakeCatalog.Track(
            id: "track", title: "Track", fileName: "chapter-01.xyzq",
            mimeType: "audio/x-clam-unknown", content: FakeCatalog.Content(frames: 42))
        ])
    ])
    let model = Support.model(of: Support.fakeSource(unknown))

    model.tap()
    let state = try await Support.wait(for: .failed(.unplayable), in: model)

    #expect(state == .failed(.unplayable))
    #expect(model.line == line("unplayable"))
  }

  // MARK: - Nothing to play

  /// A catalog without a book: the model does not trap, and the screen says `notFound`.
  @Test func aSourceThatListsNoCollectionShowsNotFound() async throws {
    let fake = Support.fakeSource(FakeCatalog(books: []))
    let model = Support.model(of: fake)

    model.tap()
    let state = try await Support.wait(for: .failed(.source(.notFound)), in: model)

    #expect(state == .failed(.source(.notFound)))
    #expect(model.line == line("notFound"))
    #expect(model.buttonTitle == "Play test sound")
    #expect(model.isButtonEnabled)
    #expect(fake.reads.isEmpty)
  }

  /// A first book without a track: the model does not look at the second book, and the screen says
  /// `notFound`.
  @Test func aFirstCollectionWithoutATrackShowsNotFound() async throws {
    let catalog = FakeCatalog(books: [
      FakeCatalog.Book(id: "empty", title: "Empty", tracks: []),
      FakeCatalog.Book(id: "short", title: "Short", tracks: [Support.shortTrack()]),
    ])
    let fake = Support.fakeSource(catalog)
    let model = Support.model(of: fake)

    model.tap()
    let state = try await Support.wait(for: .failed(.source(.notFound)), in: model)

    #expect(state == .failed(.source(.notFound)))
    #expect(model.line == line("notFound"))
    #expect(fake.reads.isEmpty)
  }

  // MARK: - Leaving a failure

  @Test func leavingAfterAFailureLeadsToIdleAndNoLine() async throws {
    let fake = Support.fakeSource()
    let model = Support.model(of: fake)
    fake.failNext(.collections, with: .network)
    model.tap()
    try await Support.wait(for: .failed(.source(.network)), in: model)

    model.leave()

    #expect(model.state == .idle)
    #expect(model.line == nil)
  }

  // MARK: - The word of a failure

  @Test func everyErrorOfTheContractHasItsOwnWordWithoutItsAssociatedValues() {
    let words: [(SourceError, String)] = [
      (.unsupportedLocator, "unsupportedLocator"),
      (.notFound, "notFound"),
      (.accessDenied, "accessDenied"),
      (.authorizationRequired, "authorizationRequired"),
      (.rejected(.password), "rejected"),
      (.rejected(.oneTimeCode), "rejected"),
      (.rateLimited(retryAfter: nil), "rateLimited"),
      (.rateLimited(retryAfter: .seconds(30)), "rateLimited"),
      (.network, "network"),
      (.contentChanged, "contentChanged"),
      (.invalidRequest, "invalidRequest"),
      (.cancelled, "cancelled"),
      (.failed(code: "disk"), "failed"),
      (.failed(code: "other"), "failed"),
    ]
    for (error, word) in words {
      #expect(SoundCheckModel.word(of: error) == word, "\(error)")
      #expect(SoundCheckModel.word(of: StreamFailure.source(error)) == word, "\(error)")
    }
  }

  @Test func theWordOfAnUnplayableTrackIsUnplayable() {
    #expect(SoundCheckModel.word(of: StreamFailure.unplayable) == "unplayable")
  }
}
