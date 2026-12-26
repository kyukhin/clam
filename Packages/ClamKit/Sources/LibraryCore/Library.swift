import Foundation
import SourceAPI

/// Why the library could not do what it was asked. E-11 adds the failure of the storage of the
/// phone. The module holds no text for the user (ADR-0002, rule 5): a screen turns the failure
/// into its own text.
public enum LibraryFailure: Error, Hashable, Sendable {
  /// A source threw this error (`CONTRACTS.md`, "Errors").
  case source(SourceError)
}

/// The books of the library and the chapters of each book. The app target gives it the sources,
/// as values of the contract. Until E-11 the books are in memory only (spec E-07, "Decisions",
/// 3), so each run reads them from the sources again. Spec E-07, "The library".
///
/// An actor lets a second call start while the first one waits for a source. So a read of the
/// books, and a listing of the chapters of one book, is done once for all the calls that come
/// while it runs: a later call waits for the listing that is in progress and asks no source.
/// The first call that finds the listing done keeps its result, and the others find it kept. A
/// failed listing keeps nothing, so the next call asks again.
public actor Library {
  /// The sources, in the order that the app target gave them.
  private let sources: [any MediaSource]
  /// The time when the books came into the library.
  private let clock: @Sendable () -> Date
  /// Called each time a call waits for a listing that another call started. Only tests give it.
  private let onJoin: (@Sendable () -> Void)?

  /// The books, or nil before the first read that did not fail.
  private var kept: [Book]?
  /// The read of the books in progress.
  private var reading: Task<Result<[Book], SourceError>, Never>?
  /// The chapters of a book, in the order of the source, after the source gave them.
  private var chapterLists: [CollectionKey: [MediaTrack]] = [:]
  /// The listings of chapters in progress, by the key of the book.
  private var chapterReads: [CollectionKey: Task<Result<[MediaTrack], SourceError>, Never>] = [:]
  /// The streams of `changes()`, by an id of their own.
  private var followers: [Int: AsyncStream<[Book]>.Continuation] = [:]
  private var lastFollowerID = 0

  /// A library over `sources`. `clock` gives the time when the books come; a test gives its own.
  public init(sources: [any MediaSource], clock: @escaping @Sendable () -> Date = { Date() }) {
    self.init(sources: sources, clock: clock, onJoin: nil)
  }

  /// A library that calls `onJoin` each time a call waits for a listing that another call
  /// started, so that a test knows that the second call has come.
  init(
    sources: [any MediaSource], clock: @escaping @Sendable () -> Date,
    onJoin: (@Sendable () -> Void)?
  ) {
    self.sources = sources
    self.clock = clock
    self.onJoin = onJoin
  }

  // MARK: - The books

  /// The books. The first read in a run takes each collection that each source lists
  /// (`collections()`, MS-14), in the order of the sources and in the order of each source. The
  /// books of that read all have the same time. A source that does not list its collections
  /// gives no book. A failed listing fails the read, and the next read asks the sources again.
  /// After a read that did not fail, no source is asked.
  public func books() async throws(LibraryFailure) -> [Book] {
    if let kept {
      return kept
    }
    let task: Task<Result<[Book], SourceError>, Never>
    if let reading {
      task = reading
      onJoin?()
    } else {
      let sources = sources
      let clock = clock
      task = Task { await Self.read(sources, at: clock) }
      reading = task
    }
    let result = await task.value
    if reading == task {
      reading = nil
      if case .success(let books) = result {
        kept = books
        announce()
      }
    }
    switch result {
    case .success(let books):
      return kept ?? books
    case .failure(let error):
      throw .source(error)
    }
  }

  /// Takes the book out of the library, with its chapters and its order. It changes nothing in
  /// the source and calls no method of a source (PRD M2). A key that the library does not hold
  /// changes nothing.
  public func remove(_ key: CollectionKey) async {
    guard var books = kept, let index = books.firstIndex(where: { $0.id == key }) else {
      return
    }
    books.remove(at: index)
    kept = books
    chapterLists[key] = nil
    chapterReads[key] = nil
    announce()
  }

  /// A new stream of the books after each change: the first read, a removal and a switch of an
  /// order. It gives the books at once when the library has them. Each caller gets a stream of
  /// its own.
  public func changes() -> AsyncStream<[Book]> {
    let (stream, continuation) = AsyncStream<[Book]>.makeStream()
    lastFollowerID += 1
    let id = lastFollowerID
    followers[id] = continuation
    continuation.onTermination = { [weak self] _ in
      Task { await self?.stopFollowing(id) }
    }
    if let kept {
      continuation.yield(kept)
    }
    return stream
  }

  // MARK: - The chapters

  /// The chapters of a book, in the order of that book. The first call for a book in a run asks
  /// its source (`tracks(in:)`). After the source gave them, the library keeps them and asks no
  /// more. A failed listing fails the call, and the next call asks again. A key that the library
  /// does not hold fails with `notFound`.
  public func chapters(of key: CollectionKey) async throws(LibraryFailure) -> [MediaTrack] {
    guard let book = book(key) else {
      throw .source(.notFound)
    }
    if let list = chapterLists[key] {
      return book.chapterOrder.arrange(list)
    }
    let task: Task<Result<[MediaTrack], SourceError>, Never>
    if let running = chapterReads[key] {
      task = running
      onJoin?()
    } else {
      guard let source = sources.first(where: { $0.id == book.source }) else {
        throw .source(.notFound)
      }
      let ref = book.collection.ref
      task = Task { await Self.listChapters(of: ref, in: source) }
      chapterReads[key] = task
    }
    let result = await task.value
    if chapterReads[key] == task {
      chapterReads[key] = nil
      if case .success(let list) = result {
        chapterLists[key] = list
      }
    }
    switch result {
    case .success(let list):
      return (self.book(key) ?? book).chapterOrder.arrange(list)
    case .failure(let error):
      throw .source(error)
    }
  }

  /// Sets the order of the chapters of a book. The library keeps it for that book, and the
  /// stream of `changes()` tells of it. A key that the library does not hold, or the order the
  /// book has, changes nothing.
  public func setChapterOrder(_ order: ChapterOrder, for key: CollectionKey) async {
    guard var books = kept, let index = books.firstIndex(where: { $0.id == key }),
      books[index].chapterOrder != order
    else {
      return
    }
    books[index].chapterOrder = order
    kept = books
    announce()
  }

  // MARK: - Helpers

  private func book(_ key: CollectionKey) -> Book? {
    kept?.first { $0.id == key }
  }

  /// Gives the books to each stream of `changes()`.
  private func announce() {
    guard let kept else {
      return
    }
    for follower in followers.values {
      follower.yield(kept)
    }
  }

  private func stopFollowing(_ id: Int) {
    followers[id] = nil
  }

  /// The collections of each source that lists them, as books that came at one time.
  private nonisolated static func read(
    _ sources: [any MediaSource], at clock: @Sendable () -> Date
  ) async -> Result<[Book], SourceError> {
    var listed: [(SourceID, MediaCollection)] = []
    for source in sources where source.capabilities.listsCollections {
      do throws(SourceError) {
        for collection in try await source.collections() {
          listed.append((source.id, collection))
        }
      } catch {
        return .failure(error)
      }
    }
    let now = clock()
    return .success(
      listed.map { Book(source: $0.0, collection: $0.1, chapterOrder: .source, addedAt: now) })
  }

  private nonisolated static func listChapters(
    of ref: CollectionRef, in source: any MediaSource
  ) async -> Result<[MediaTrack], SourceError> {
    do throws(SourceError) {
      return .success(try await source.tracks(in: ref))
    } catch {
      return .failure(error)
    }
  }
}
