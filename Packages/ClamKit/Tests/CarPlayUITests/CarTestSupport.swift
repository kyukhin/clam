import CarPlay
import PlayerCore
import SourceAPI
import SourceFake

@testable import CarPlayUI

/// What the tests of the car scene share. Every player they make has the volume 0, so a run makes
/// no sound (spec E-09, C4), and every wait ends at an event, at the gate of the fake source or at
/// the time limit of the test, never after a `sleep`.
enum CarTestSupport {
  /// A track of 42 frames, 1.008 seconds.
  static func shortTrack(id: String = "short") -> FakeCatalog.Track {
    FakeCatalog.Track(
      id: id, title: "Short", fileName: "\(id).mp3", mimeType: "audio/mpeg",
      content: FakeCatalog.Content(frames: 42))
  }

  /// Three books, the second one without a track, so that a test can tell the order of the rows
  /// and a book that has nothing to play.
  static let threeBooks = FakeCatalog(books: [
    FakeCatalog.Book(
      id: "first", title: "First", tracks: [shortTrack(id: "one"), shortTrack(id: "two")]),
    FakeCatalog.Book(id: "empty", title: "Empty", tracks: []),
    FakeCatalog.Book(id: "third", title: "Third", tracks: [shortTrack(id: "three")]),
  ])

  static func fakeSource(
    _ catalog: FakeCatalog = .standard, listsCollections: Bool = true
  ) -> FakeSource {
    FakeSource(
      id: SourceID(rawValue: "fake"), catalog: catalog, listsCollections: listsCollections)
  }

  /// The titles of the rows of `list`, in order.
  @MainActor
  static func rows(of list: CPListTemplate) -> [String] {
    list.sections.flatMap { $0.items }.compactMap { ($0 as? CPListItem)?.text }
  }

  /// The row of `list` with this title.
  @MainActor
  static func row(_ title: String, in list: CPListTemplate) -> CPListItem? {
    list.sections.flatMap { $0.items }.compactMap { $0 as? CPListItem }.first { $0.text == title }
  }

  /// What the list shows while it has no row.
  @MainActor
  static func emptyText(of list: CPListTemplate) -> [String] {
    list.emptyViewTitleVariants
  }
}

/// An interface controller that does nothing but write down what it was asked, in order.
@MainActor
final class RecordingInterface: CarInterface {
  enum Call {
    case setRoot(CPTemplate)
    case push(CPTemplate)
    case present(CPAlertTemplate)
    case dismissAlert
  }

  private(set) var calls: [Call] = []
  /// The state of the player at each push, as `probe` read it when the push came.
  private(set) var stateAtPush: [MinimalPlayer.State] = []
  /// Reads the state of the player of the test.
  var probe: (@MainActor () -> MinimalPlayer.State)?

  func setRoot(_ template: CPTemplate) { calls.append(.setRoot(template)) }

  func push(_ template: CPTemplate) {
    calls.append(.push(template))
    if let probe {
      stateAtPush.append(probe())
    }
  }

  func present(alert: CPAlertTemplate) { calls.append(.present(alert)) }

  func dismissAlert() { calls.append(.dismissAlert) }

  var roots: [CPTemplate] {
    calls.compactMap { if case .setRoot(let template) = $0 { template } else { nil } }
  }

  var pushes: [CPTemplate] {
    calls.compactMap { if case .push(let template) = $0 { template } else { nil } }
  }

  var alerts: [CPAlertTemplate] {
    calls.compactMap { if case .present(let alert) = $0 { alert } else { nil } }
  }

  var dismissals: Int {
    calls.filter { if case .dismissAlert = $0 { true } else { false } }.count
  }
}

/// A tap on a row of the list: it calls the handler of the row and keeps whether the completion
/// block came back.
@MainActor
final class Tap {
  private(set) var isComplete = false
  private var waiters: [CheckedContinuation<Void, Never>] = []

  /// Taps `item`. The handler runs before this returns.
  static func on(_ item: CPListItem) -> Tap {
    let tap = Tap()
    item.handler?(item) {
      tap.finish()
    }
    return tap
  }

  /// Returns when the completion block has been called, at once if it was.
  func completed() async {
    if isComplete {
      return
    }
    await withCheckedContinuation { waiters.append($0) }
  }

  private func finish() {
    isComplete = true
    let waiting = waiters
    waiters = []
    for waiter in waiting {
      waiter.resume()
    }
  }
}
