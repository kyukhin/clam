import CarPlay
import Localization
import PlayerCore
import SourceAPI

/// The car scene, the stub of stage 1: the list "Books" and the tap that plays the first chapter
/// of a book. Spec E-09, "On the car screen" and "The car scene"; ticket T1. CarPlay draws every
/// template in Apple's look: nothing here sets an image, a color or a style.
///
/// - At the start the root template is set at once: the list titled "Books" with no row and the
///   text "Loading…". When `collections()` of the source answers, the list gets one row for each
///   book, in the order of the source; with no book it says "No books", and on a failure it says
///   "The books did not load: " and the name of the error. The empty-view text of the list
///   template holds the three texts, so no row is made for a text.
/// - A tap on a row takes the first track of the book from `tracks(in:)` and asks the player to
///   play it from the start. The completion of the row is called when the player plays or fails,
///   so CarPlay shows its loading mark until then. When the sound starts the screen pushes the
///   system's Now Playing template once; when `tracks(in:)` or the player fails, or the book has
///   no track, it presents an alert with the name of the failure and the one action "OK", and it
///   pushes nothing. A tap while a row is loading calls its own completion at once and does
///   nothing else. A play that ends before any sound, without a failure (a pause the player did
///   not ask for), shows nothing.
/// - `disconnect()` ends what is under way. The screen then touches neither the interface nor the
///   player any more, but it does not stop a sound that plays.
///
/// The screen lives on the main actor, as the templates do. It holds the source and the player
/// that it is handed and no global. The player is the car's own and has nothing to do with the
/// player of the sound check.
@MainActor
public final class CarScreen {
  private let interface: any CarInterface
  private let source: any MediaSource
  private let player: MinimalPlayer
  /// The root template.
  let list: CPListTemplate
  /// The listing of the books, from the start of the screen until the list shows its answer.
  private(set) var listing: Task<Void, Never>?
  /// The tap that is under way, until its completion is called.
  private(set) var selection: Task<Void, Never>?
  private var isDisconnected = false

  /// A screen on `interface` for the books of `source`, played by `player`. Sets the root
  /// template, then asks the source for the books.
  public init(interface: any CarInterface, source: any MediaSource, player: MinimalPlayer) {
    self.interface = interface
    self.source = source
    self.player = player
    list = CPListTemplate(title: CarStrings.booksTitle, sections: [])
    list.emptyViewTitleVariants = [CarStrings.loading]
    interface.setRoot(list)
    listing = Task { [weak self] in
      await self?.listBooks()
    }
  }

  /// The car or the cable went away: what is under way ends, and nothing more is shown.
  public func disconnect() {
    isDisconnected = true
    listing?.cancel()
    selection?.cancel()
  }

  // MARK: - The list

  /// Asks the source for the books and shows the answer.
  private func listBooks() async {
    let books: [MediaCollection]
    do throws(SourceError) {
      books = try await source.collections()
    } catch {
      showEmptyView(CarStrings.booksFailed(CarWords.word(of: error)))
      return
    }
    guard !books.isEmpty else {
      showEmptyView(CarStrings.noBooks)
      return
    }
    guard !isDisconnected else {
      return
    }
    let items = books.map { row(for: $0) }
    list.updateSections([CPListSection(items: items)])
  }

  /// The text of the list while it has no row, unless the screen is gone.
  private func showEmptyView(_ text: String) {
    guard !isDisconnected else {
      return
    }
    list.emptyViewTitleVariants = [text]
  }

  private func row(for book: MediaCollection) -> CPListItem {
    let item = CPListItem(text: book.title, detailText: nil)
    item.handler = { [weak self] _, completion in
      guard let self else {
        completion()
        return
      }
      self.select(book, completion: completion)
    }
    return item
  }

  // MARK: - The tap

  /// A row was tapped. `completion` is called when the player plays or fails, or at once when a
  /// row is loading already.
  private func select(_ book: MediaCollection, completion: @escaping () -> Void) {
    guard selection == nil else {
      completion()
      return
    }
    selection = Task { [weak self] in
      await self?.play(book)
      self?.selection = nil
      completion()
    }
  }

  /// Plays the first track of `book`, and shows what comes of it: Now Playing when the sound
  /// starts, the alert when something fails. Returns when the player plays, fails or ends.
  private func play(_ book: MediaCollection) async {
    let tracks: [MediaTrack]
    do throws(SourceError) {
      tracks = try await source.tracks(in: book.ref)
    } catch {
      failed(CarWords.word(of: error))
      return
    }
    guard !Task.isCancelled else {
      return
    }
    guard let track = tracks.first else {
      failed(CarWords.word(of: .notFound))
      return
    }
    // The titles of the chapter and of the book go to Now Playing (spec E-09, T2).
    player.play(track, of: source, bookTitle: book.title)
    // `play` leads the player to `loading` at once, so the stream starts there.
    for await state in player.states() {
      switch state {
      case .idle:
        return
      case .loading:
        continue
      case .playing:
        if !isDisconnected {
          interface.push(CPNowPlayingTemplate.shared)
        }
        return
      case .failed(let failure):
        failed(CarWords.word(of: failure))
        return
      }
    }
  }

  /// Presents the alert of a play that failed, with `word` after the colon.
  private func failed(_ word: String) {
    guard !isDisconnected, !Task.isCancelled else {
      return
    }
    let ok = CPAlertAction(title: CarStrings.ok, style: .default) { [weak interface] _ in
      interface?.dismissAlert()
    }
    let alert = CPAlertTemplate(titleVariants: [CarStrings.playFailed(word)], actions: [ok])
    interface.present(alert: alert)
  }
}
