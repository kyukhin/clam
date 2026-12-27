import CarPlay
import PlayerCore
import SourceAPI
import SourceFake
import Testing

@testable import CarPlayUI

/// The list "Books" of the car scene on the fake source, with a stand-in for the interface
/// controller: what is set at the connect, what the rows hold, and the texts of the empty states.
/// Spec E-09, C3. The gate of the fake source holds the loading state.
@MainActor
@Suite(.timeLimit(.minutes(2))) struct CarListTests {
  typealias Support = CarTestSupport

  private func screen(
    _ fake: FakeSource, on interface: RecordingInterface = RecordingInterface()
  ) -> CarScreen {
    CarScreen(interface: interface, source: fake, player: MinimalPlayer(volume: 0))
  }

  // MARK: - The root template

  /// At the connect the root is set once, before the source has answered: the list "Books" with
  /// no row and the text "Loading…".
  @Test func theRootIsSetOnceAtTheConnectBeforeTheSourceAnswers() async throws {
    let fake = Support.fakeSource()
    fake.closeGate(for: .collections)
    let interface = RecordingInterface()

    let screen = screen(fake, on: interface)

    #expect(interface.roots.count == 1)
    #expect(interface.calls.count == 1)
    let root = try #require(interface.roots.first as? CPListTemplate)
    #expect(root === screen.list)
    #expect(root.title == "Books")
    #expect(Support.rows(of: root).isEmpty)
    #expect(Support.emptyText(of: root) == ["Loading\u{2026}"])
    try await fake.waitUntilWaiting(1, for: .collections)
    #expect(Support.rows(of: root).isEmpty)
    #expect(Support.emptyText(of: root) == ["Loading\u{2026}"])
    fake.openGate(for: .collections)
    await screen.listing?.value
  }

  // MARK: - The books

  @Test func theListHoldsOneRowPerBookInTheOrderOfTheSource() async throws {
    let interface = RecordingInterface()
    let screen = screen(Support.fakeSource(), on: interface)

    await screen.listing?.value

    // The source has 14 books. A list template keeps at most `maximumItemCount` rows, a number
    // that the system gives, so the rows are the first books of the source up to that number.
    let titles = FakeCatalog.standard.books.map(\.title)
    #expect(titles.count == 14)
    #expect(titles.prefix(2) == ["Sound check", "Twelve hours"])
    #expect(
      Support.rows(of: screen.list) == Array(titles.prefix(CPListTemplate.maximumItemCount)))
    #expect(interface.calls.count == 1)
  }

  @Test func theRowsFollowTheOrderOfTheSourceNotTheOrderOfTheTitles() async throws {
    let screen = screen(Support.fakeSource(Support.threeBooks))

    await screen.listing?.value

    #expect(Support.rows(of: screen.list) == ["First", "Empty", "Third"])
  }

  @Test func aSourceWithoutABookSaysNoBooks() async throws {
    let interface = RecordingInterface()
    let screen = screen(Support.fakeSource(FakeCatalog(books: [])), on: interface)

    await screen.listing?.value

    #expect(Support.rows(of: screen.list).isEmpty)
    #expect(Support.emptyText(of: screen.list) == ["No books"])
    #expect(interface.calls.count == 1)
  }

  // MARK: - The failures

  @Test(arguments: [
    (SourceError.notFound, "notFound"),
    (.network, "network"),
    (.accessDenied, "accessDenied"),
    (.authorizationRequired, "authorizationRequired"),
    (.rejected(.password), "rejected"),
    (.rateLimited(retryAfter: .seconds(30)), "rateLimited"),
    (.failed(code: "disk"), "failed"),
  ])
  func aFailureOfTheSourceShowsTheNameOfTheError(error: SourceError, word: String) async throws {
    let fake = Support.fakeSource()
    fake.failNext(.collections, with: error)
    let screen = screen(fake)

    await screen.listing?.value

    #expect(Support.rows(of: screen.list).isEmpty)
    #expect(Support.emptyText(of: screen.list) == ["The books did not load: \(word)"])
  }

  /// A source that does not list its books throws `invalidRequest` (MS-14), and the list shows it
  /// as its failure.
  @Test func aSourceThatDoesNotListItsBooksShowsInvalidRequest() async throws {
    let screen = screen(Support.fakeSource(listsCollections: false))

    await screen.listing?.value

    #expect(Support.rows(of: screen.list).isEmpty)
    #expect(Support.emptyText(of: screen.list) == ["The books did not load: invalidRequest"])
  }

  // MARK: - The end of the scene

  /// The car goes away while the source has not answered: the list is not touched when the answer
  /// comes, and a call that the cancellation ended shows no failure.
  @Test func aSceneThatDisconnectedWhileLoadingStaysAsItWas() async throws {
    let fake = Support.fakeSource()
    fake.closeGate(for: .collections)
    let screen = screen(fake)
    try await fake.waitUntilWaiting(1, for: .collections)

    screen.disconnect()
    await screen.listing?.value

    #expect(Support.rows(of: screen.list).isEmpty)
    #expect(Support.emptyText(of: screen.list) == ["Loading\u{2026}"])
  }
}
