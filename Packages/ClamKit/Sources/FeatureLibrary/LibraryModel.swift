import Foundation
import LibraryCore
import Localization
import Observation
import SourceAPI

/// The model of the list window: the states of the two levels of spec E-07, "Behavior", the text
/// of the search, the state of REM and the book of the confirmation (spec E-07, "The screen").
///
/// It gets the `Library`, the stream of the listening facts and the report of a tap on a chapter
/// from the app target. It names no source and no kind of storage. It follows two streams: the
/// changes of the books and the facts. An answer of the library can come late and out of order:
/// each question has a serial, and an answer to a question that is not the last one changes
/// nothing. An example: the user opens book A, goes back and opens book B, and then the answer for
/// A comes.
///
/// The list builds a row when the row comes on the screen, so the model gives a row by its place.
@MainActor
@Observable
public final class LibraryModel {
  /// The states of the level "books".
  public enum BooksState: Hashable, Sendable {
    /// L1: the library reads its books.
    case loading
    /// L2: the library has a book, and the search field has no search.
    case listed
    /// L19: the library has no book.
    case none
    /// L4: the library cannot read its books.
    case failed(LibraryFailure)
    /// L5: the search field has a text, and a title has it.
    case found
    /// L6: no title has the text.
    case notFound
  }

  /// The states of the level "chapters".
  public enum ChaptersState: Hashable, Sendable {
    /// L8: the library asks the source for the chapters.
    case loading
    /// L9 to L11: the book has a chapter.
    case listed
    /// L18: the source lists no audio for the book.
    case none
    /// L12: the source did not give the chapters.
    case failed(LibraryFailure)
  }

  /// The book whose chapters the list shows.
  public struct OpenBook: Hashable, Sendable {
    public let key: CollectionKey
    public let title: String
    /// The order of its chapters on the screen.
    public internal(set) var order: ChapterOrder

    /// True while SORT is on: by file name.
    public var isSortOn: Bool { order == .fileName }
  }

  // MARK: - What the window shows

  /// The book of the level "chapters", or nil on the level "books".
  public private(set) var openBook: OpenBook?
  /// The text of the search field, as the user typed it.
  public private(set) var searchText = ""
  /// True while REM is on.
  public private(set) var isRemoving = false
  /// The confirmation on the screen, or nil.
  public private(set) var confirmation: LibraryConfirmationText?
  /// The state of the level "chapters". It is meaningful while `openBook` is not nil.
  public private(set) var chaptersState: ChaptersState = .loading
  /// Where the list stands.
  public private(set) var place = ListPlace(row: 0, kind: .top, serial: 0)
  /// The place of the marked row of the books, or nil.
  public private(set) var markedBookRow: Int?
  /// The place of the marked row of the chapters, or nil.
  public private(set) var markedChapterRow: Int?

  /// The state of the level "books".
  public var booksState: BooksState {
    if let readFailure {
      return .failed(readFailure)
    }
    guard let books else {
      return .loading
    }
    if books.isEmpty {
      return .none
    }
    if Self.isNoSearch(searchText) {
      return .listed
    }
    return shelf.isEmpty ? .notFound : .found
  }

  /// The heading of the list window: `Books` or `Chapters`.
  public var heading: String {
    openBook == nil ? LibraryStrings.booksHeading : LibraryStrings.chaptersHeading
  }

  /// What the black box under the list is.
  public var box: LibraryBox {
    if let openBook {
      return .title(openBook.title)
    }
    return isRemoving
      ? .line(LibraryStrings.removePrompt) : .search(prompt: LibraryStrings.searchPrompt)
  }

  /// The message in the place of the rows, or nil when the place holds rows.
  public var message: LibraryMessage? {
    if openBook != nil {
      switch chaptersState {
      case .loading:
        return LibraryMessage(text: LibraryStrings.loadingChapters, isBusy: true, action: nil)
      case .listed:
        return nil
      case .none:
        return LibraryMessage(text: LibraryStrings.noChapter, isBusy: false, action: nil)
      case .failed(let failure):
        return Self.failure(LibraryStrings.chaptersFailed, failure)
      }
    }
    switch booksState {
    case .loading:
      return LibraryMessage(text: LibraryStrings.loadingBooks, isBusy: true, action: nil)
    case .listed, .found:
      return nil
    case .none:
      return LibraryMessage(text: LibraryStrings.noBook, isBusy: false, action: nil)
    case .failed(let failure):
      return Self.failure(LibraryStrings.booksFailed, failure)
    case .notFound:
      return LibraryMessage(text: LibraryStrings.noMatch(searchText), isBusy: false, action: nil)
    }
  }

  /// The count of the rows of the books.
  public var bookRowCount: Int { shelf.count }

  /// The row of a book by its place, or nil for a place with no row.
  public func bookRow(at index: Int) -> BookRow? {
    shelf.indices.contains(index) ? BookRow(shelf[index]) : nil
  }

  /// The count of the rows of the chapters.
  public var chapterRowCount: Int { openBook == nil ? 0 : chapterList.count }

  /// The row of a chapter by its place, or nil for a place with no row.
  public func chapterRow(at index: Int) -> ChapterRow? {
    guard let openBook, chapterList.indices.contains(index) else {
      return nil
    }
    let track = chapterList[index]
    return ChapterRow(
      track, number: index + 1, isInPlayer: Self.isInPlayer(track, of: openBook.key, facts))
  }

  // MARK: - What the model holds

  @ObservationIgnored private let library: Library
  @ObservationIgnored private let onChapter: @MainActor (Book, MediaTrack) -> Void
  /// Called after each answer of the library, taken or not, with the key of the book for an answer
  /// of chapters and nil for an answer of books. Only tests give it.
  @ObservationIgnored private let answered: (@MainActor (CollectionKey?) -> Void)?

  /// The books, or nil before the first read that did not fail.
  private var books: [Book]?
  /// The failure of the last read of the books, or nil.
  private var readFailure: LibraryFailure?
  private var facts = ListeningFacts.none
  /// The rows of the books, by the rules of the shelf.
  private var shelf: [Shelf.Row] = []
  /// The chapters on the screen, in their order.
  private var chapterList: [MediaTrack] = []

  /// The serial of the last read of the books.
  @ObservationIgnored private var readSerial = 0
  /// The serial of the last question for chapters.
  @ObservationIgnored private var askSerial = 0
  /// True until the first answer of chapters after a book opened.
  @ObservationIgnored private var placeOnAnswer = false
  /// The top row of the books that the view reported last, and the key of its book. The order of
  /// the books can change while the chapters are open, so BACK finds the row of that book again.
  @ObservationIgnored private var booksTopRow = 0
  @ObservationIgnored private var booksTopBook: CollectionKey?
  /// The chapters of each book that the library gave in this run, with the order they are in, so
  /// that the rows of a book come at once the next time it opens.
  @ObservationIgnored private var knownChapters: [CollectionKey: KnownChapters] = [:]
  /// The order that SORT chose for a book, before the stream of the books tells of it.
  @ObservationIgnored private var chosenOrders: [CollectionKey: ChapterOrder] = [:]
  /// How many times SORT changed the order of each book. An answer is in the order of its question
  /// only while this count has not changed since the question.
  @ObservationIgnored private var orderChanges: [CollectionKey: Int] = [:]
  /// The last change of an order of chapters that the library has to make. A question for
  /// chapters waits for it, so that its answer has the order of SORT.
  @ObservationIgnored private var orderWrites: Task<Void, Never>?
  @ObservationIgnored private var followingBooks: Task<Void, Never>?
  @ObservationIgnored private var followingFacts: Task<Void, Never>?

  // MARK: - Making

  /// A model over `library`. `facts` gives the listening facts; until E-08 it has one value,
  /// `ListeningFacts.none`. `onChapter` gets a tap on a chapter, with the book and the chapter.
  /// The model reads the books at once.
  public convenience init(
    library: Library, facts: AsyncStream<ListeningFacts>,
    onChapter: @escaping @MainActor (Book, MediaTrack) -> Void
  ) {
    self.init(library: library, facts: facts, onChapter: onChapter, answered: nil)
  }

  /// A model that calls `answered` after each answer of the library, so that a test knows that an
  /// answer has come.
  init(
    library: Library, facts: AsyncStream<ListeningFacts>,
    onChapter: @escaping @MainActor (Book, MediaTrack) -> Void,
    answered: (@MainActor (CollectionKey?) -> Void)?
  ) {
    self.library = library
    self.onChapter = onChapter
    self.answered = answered
    followingBooks = Task { [weak self, library] in
      let changes = await library.changes()
      for await books in changes {
        guard let self else {
          return
        }
        self.take(books)
      }
    }
    followingFacts = Task { [weak self] in
      for await facts in facts {
        guard let self else {
          return
        }
        self.facts = facts
        self.refreshShelf()
        self.refreshChapterMark()
      }
    }
    readBooks()
  }

  isolated deinit {
    followingBooks?.cancel()
    followingFacts?.cancel()
  }

  // MARK: - The level "books"

  /// The text of the search field changed. The list follows it and stands at its first row.
  /// While the state is Loading, None or Failed, a text changes nothing. While REM is on, or the
  /// confirmation is on the screen, the field takes no typing.
  public func search(_ text: String) {
    guard openBook == nil, !isRemoving, confirmation == nil, text != searchText else {
      return
    }
    let hadRows = [BooksState.listed, .found, .notFound].contains(booksState)
    searchText = text
    guard hadRows else {
      return
    }
    refreshShelf()
    booksTopRow = 0
    booksTopBook = shelf.first?.id
    move(to: 0, .top)
  }

  /// A tap on REM sets it on, and a second tap sets it off.
  public func tapRemove() {
    guard openBook == nil, confirmation == nil else {
      return
    }
    isRemoving.toggle()
  }

  /// A tap on a book: its chapters, or the confirmation while REM is on.
  public func tapBook(_ key: CollectionKey) {
    guard openBook == nil, confirmation == nil, let row = shelf.first(where: { $0.id == key })
    else {
      return
    }
    if isRemoving {
      confirmation = Self.confirmation(for: row.book)
    } else {
      open(row.book)
    }
  }

  /// The action "Remove" of VoiceOver on a book row: the confirmation, with no tap on REM.
  public func askToRemove(_ key: CollectionKey) {
    guard openBook == nil, confirmation == nil, let row = shelf.first(where: { $0.id == key })
    else {
      return
    }
    confirmation = Self.confirmation(for: row.book)
  }

  /// "Remove": the book leaves the library, and its row goes. REM is off.
  public func confirmRemoval() {
    guard let confirmation else {
      return
    }
    self.confirmation = nil
    isRemoving = false
    let library = library
    Task {
      await library.remove(confirmation.book)
    }
  }

  /// "Cancel": nothing changes, and REM is off.
  public func cancelRemoval() {
    guard confirmation != nil else {
      return
    }
    confirmation = nil
    isRemoving = false
  }

  /// The view reports the top row of the books, so that BACK returns to the same place.
  public func listScrolled(toRow row: Int) {
    guard openBook == nil else {
      return
    }
    booksTopRow = max(0, row)
    booksTopBook = shelf.indices.contains(row) ? shelf[row].id : nil
  }

  /// "Try again": the library reads again, or asks the source again for the chapters.
  public func tryAgain() {
    if let openBook {
      guard case .failed = chaptersState else {
        return
      }
      chaptersState = .loading
      askChapters(of: openBook.key)
      return
    }
    guard confirmation == nil, readFailure != nil else {
      return
    }
    readFailure = nil
    readBooks()
  }

  // MARK: - The level "chapters"

  /// BACK: the books again, the same rows at the same place, with the text of the search: the book
  /// that was the top row is the top row again, at its row now. An answer for the chapters that
  /// comes after it changes nothing.
  public func back() {
    guard openBook != nil else {
      return
    }
    openBook = nil
    chapterList = []
    markedChapterRow = nil
    askSerial += 1
    // When that book is gone, the saved row stays inside the rows that are left: the last row,
    // or row 0 for a list with no row, as at the start.
    let row =
      booksTopBook.flatMap { key in shelf.firstIndex { $0.id == key } }
      ?? min(booksTopRow, max(0, shelf.count - 1))
    move(to: row, .top)
  }

  /// SORT: the other order of the chapters. The library keeps it for the book.
  public func toggleSort() {
    guard var book = openBook else {
      return
    }
    let order: ChapterOrder = book.order == .source ? .fileName : .source
    book.order = order
    openBook = book
    chosenOrders[book.key] = order
    orderChanges[book.key, default: 0] += 1
    let library = library
    let earlier = orderWrites
    let key = book.key
    orderWrites = Task {
      await earlier?.value
      await library.setChapterOrder(order, for: key)
    }
    switch chaptersState {
    case .loading, .listed:
      askChapters(of: key)
    case .none, .failed:
      break
    }
  }

  /// A tap on a chapter goes to the app target, with the book and the chapter.
  public func tapChapter(_ key: TrackKey) {
    guard let openBook, let track = chapterList.first(where: { $0.key == key }),
      let book = books?.first(where: { $0.id == openBook.key })
    else {
      return
    }
    onChapter(book, track)
  }

  // MARK: - The books

  private func readBooks() {
    readSerial += 1
    let serial = readSerial
    let library = library
    Task { [weak self] in
      let result: Result<[Book], LibraryFailure>
      do throws(LibraryFailure) {
        result = .success(try await library.books())
      } catch {
        result = .failure(error)
      }
      self?.answerRead(result, serial: serial)
    }
  }

  private func answerRead(_ result: Result<[Book], LibraryFailure>, serial: Int) {
    defer { answered?(nil) }
    guard serial == readSerial else {
      return
    }
    switch result {
    case .success(let books):
      if self.books == nil {
        take(books)
      }
    case .failure(let failure):
      if books == nil {
        readFailure = failure
      }
    }
  }

  private func take(_ books: [Book]) {
    self.books = books
    readFailure = nil
    refreshShelf()
  }

  private func refreshShelf() {
    guard let books else {
      shelf = []
      markedBookRow = nil
      return
    }
    shelf = Shelf.rows(of: books, facts: facts, search: searchText)
    markedBookRow = shelf.firstIndex(where: \.isInPlayer)
  }

  // MARK: - The chapters

  private func open(_ book: Book) {
    let order = chosenOrders[book.id] ?? book.chapterOrder
    openBook = OpenBook(key: book.id, title: book.collection.title, order: order)
    placeOnAnswer = true
    move(to: 0, .top)
    if let known = knownChapters[book.id], known.order == order {
      show(known.list)
    } else {
      chapterList = []
      markedChapterRow = nil
      chaptersState = .loading
    }
    askChapters(of: book.id)
  }

  /// Asks the library for the chapters of the open book. The question waits for the changes of
  /// the order before it, so the answer is in `order`, the order of the book now, unless SORT
  /// changes the order before the library answers: the library sorts its answer by the order it
  /// has when it answers.
  private func askChapters(of key: CollectionKey) {
    guard let order = openBook?.order else {
      return
    }
    askSerial += 1
    let serial = askSerial
    let question = Question(
      serial: serial, order: order, orderChanges: orderChanges[key, default: 0])
    let library = library
    let writes = orderWrites
    Task { [weak self] in
      await writes?.value
      let result: Result<[MediaTrack], LibraryFailure>
      do throws(LibraryFailure) {
        result = .success(try await library.chapters(of: key))
      } catch {
        result = .failure(error)
      }
      self?.answerChapters(result, of: key, to: question)
    }
  }

  private func answerChapters(
    _ result: Result<[MediaTrack], LibraryFailure>, of key: CollectionKey, to question: Question
  ) {
    defer { answered?(key) }
    // The source gave the chapters, so the rows come at once the next time the book opens, also
    // after a late answer. The model keeps an answer only when no SORT came after its question:
    // only then is it in the order of the question. So an answer from before a SORT never
    // replaces the chapters of a later answer.
    if case .success(let list) = result,
      orderChanges[key, default: 0] == question.orderChanges
    {
      knownChapters[key] = KnownChapters(order: question.order, list: list)
    }
    // A late answer: the user asked another question since, so the screen does not change.
    guard question.serial == askSerial else {
      return
    }
    switch result {
    case .success(let list):
      show(list)
    case .failure(let failure):
      chapterList = []
      markedChapterRow = nil
      chaptersState = .failed(failure)
    }
  }

  /// Shows `list`, in its order. When the book in the player opens, the list stands so that the
  /// marked row is on the screen.
  private func show(_ list: [MediaTrack]) {
    chapterList = list
    chaptersState = list.isEmpty ? .none : .listed
    refreshChapterMark()
    if placeOnAnswer {
      placeOnAnswer = false
      if let markedChapterRow {
        move(to: markedChapterRow, .onScreen)
      }
    }
  }

  private func refreshChapterMark() {
    guard let openBook else {
      markedChapterRow = nil
      return
    }
    markedChapterRow = chapterList.firstIndex { Self.isInPlayer($0, of: openBook.key, facts) }
  }

  // MARK: - Helpers

  private func move(to row: Int, _ kind: ListPlace.Kind) {
    place = ListPlace(row: row, kind: kind, serial: place.serial + 1)
  }

  private static func isNoSearch(_ text: String) -> Bool {
    text.allSatisfy(\.isWhitespace)
  }

  private static func isInPlayer(
    _ track: MediaTrack, of book: CollectionKey, _ facts: ListeningFacts
  ) -> Bool {
    facts.inPlayer?.collection == book && facts.inPlayer?.track == track.key
  }

  private static func confirmation(for book: Book) -> LibraryConfirmationText {
    LibraryConfirmationText(
      book: book.id, title: LibraryStrings.confirmTitle,
      text: LibraryStrings.confirmText(book.collection.title), cancel: LibraryStrings.cancel,
      remove: LibraryStrings.remove)
  }

  private static func failure(_ text: String, _ failure: LibraryFailure) -> LibraryMessage {
    let reason: String
    switch failure {
    case .source(.network): reason = LibraryStrings.reasonNetwork
    case .source: reason = LibraryStrings.reasonOther
    }
    return LibraryMessage(text: "\(text) \(reason)", isBusy: false, action: LibraryStrings.tryAgain)
  }
}

/// The chapters of a book as the library gave them, in `order`.
private struct KnownChapters {
  let order: ChapterOrder
  let list: [MediaTrack]
}

/// A question for the chapters of a book: its serial, the order of the book and the count of the
/// changes of that order when it was asked.
private struct Question {
  let serial: Int
  let order: ChapterOrder
  let orderChanges: Int
}
