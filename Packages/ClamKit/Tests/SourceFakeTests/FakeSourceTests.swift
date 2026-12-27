import Foundation
import SourceAPI
import Testing

@testable import SourceFake

/// The calls of the contract on a `FakeSource`: the standard catalog, the order of a catalog, the
/// forms of keys, refs and revisions, the errors of each call and a call from a cancelled task.
/// Spec E-02, "The fake source", C5; `docs/architecture/CONTRACTS.md`, MS-4, MS-7, MS-10 to MS-20
/// and ID-1 to ID-6.
@Suite(.timeLimit(.minutes(1))) struct FakeSourceTests {
  // MARK: - The standard catalog

  @Test func theStandardCatalogListsSoundCheckFirst() async throws {
    let source = FakeSource(id: SourceID(rawValue: "fake"), catalog: .standard)

    let books = try await source.collections()

    #expect(books.count == 14)
    #expect(books.prefix(2).map(\.title) == ["Sound check", "Twelve hours"])
    #expect(books.prefix(2).map(\.key.rawValue) == ["fake:sound-check", "fake:twelve-hours"])
    #expect(books.prefix(2).map(\.trackCount) == [1, 1])
    let soundCheck = try await source.tracks(in: books[0].ref)
    #expect(soundCheck.count == 1)
    #expect(soundCheck.first?.title == "Rising scale")
    #expect(soundCheck.first?.fileName == "scale.mp3")
    #expect(soundCheck.first?.mimeType == "audio/mpeg")
    #expect(soundCheck.first?.byteSize == 240_000)
    #expect(soundCheck.first?.duration == .seconds(30))
    let twelveHours = try await source.tracks(in: books[1].ref)
    #expect(twelveHours.count == 1)
    #expect(twelveHours.first?.title == "Twelve hours in one file")
    #expect(twelveHours.first?.fileName == "twelve-hours.mp3")
    #expect(twelveHours.first?.mimeType == "audio/mpeg")
    #expect(twelveHours.first?.byteSize == 345_600_000)
    #expect(twelveHours.first?.duration == .seconds(12 * 60 * 60))
  }

  @Test func theSourceHasTheIDTheAppGivesItAndListsCollections() {
    let source = FakeSource(id: SourceID(rawValue: "fake"), catalog: .standard)
    #expect(source.id == SourceID(rawValue: "fake"))
    #expect(source.capabilities.listsCollections)
  }

  // MARK: - Order

  /// The chosen order m, z, a is neither the order of the titles (Alpha, Mike, Zulu: z, a, m) nor
  /// the order of the identifiers (a, m, z). The tracks of "m" likewise: c, a, b against the
  /// titles (Alpha, Beta, Gamma: b, c, a) and the identifiers (a, b, c).
  @Test func aCatalogOfThreeBooksIsListedInItsOwnOrder() async throws {
    let source = Self.source(
      FakeCatalog(books: [
        Self.book(
          "m", "Zulu",
          tracks: [Self.track("c", "Beta"), Self.track("a", "Gamma"), Self.track("b", "Alpha")]),
        Self.book("z", "Alpha", tracks: [Self.track("t", "Only")]),
        Self.book("a", "Mike", tracks: []),
      ]))

    let books = try await source.collections()

    #expect(books.map(\.title) == ["Zulu", "Alpha", "Mike"])
    #expect(books.map(\.key.rawValue) == ["fake:m", "fake:z", "fake:a"])
    #expect(books.map(\.trackCount) == [3, 1, 0])
    let tracks = try await source.tracks(in: books[0].ref)
    #expect(tracks.map(\.title) == ["Beta", "Gamma", "Alpha"])
    #expect(tracks.map(\.key.rawValue) == ["fake:m/c", "fake:m/a", "fake:m/b"])
  }

  @Test func anEmptyCatalogListsNoBooks() async throws {
    #expect(try await Self.source(FakeCatalog(books: [])).collections().isEmpty)
  }

  // MARK: - A book without a track, a short track

  @Test func aBookWithoutATrackHasAnEmptyListAndAShortTrackItsOwnSize() async throws {
    let source = Self.source(
      FakeCatalog(books: [
        Self.book("silent", "Silent", tracks: []),
        Self.book(
          "short", "Short",
          tracks: [Self.track("t", "Short track", content: FakeCatalog.Content(frames: 42))]),
      ]))
    let books = try await source.collections()

    #expect(try await source.tracks(in: books[0].ref).isEmpty)
    let tracks = try await source.tracks(in: books[1].ref)
    #expect(tracks.map(\.byteSize) == [8_064])
    #expect(tracks.map(\.duration) == [.milliseconds(1_008)])
    let stream = try await source.open(try #require(tracks.first).ref)
    #expect(stream.size == 8_064)
    let bytes = try await stream.read(at: 0, maxLength: 1_000_000)
    #expect(try bytes == TestSound.bytes().prefix(8_064))
  }

  // MARK: - Tracks

  @Test func aTrackCarriesWhatTheCatalogSaysOfIt() async throws {
    let source = Self.source(
      FakeCatalog(books: [
        Self.book(
          "b", "Book",
          tracks: [
            FakeCatalog.Track(
              id: "one", title: "Chapter one", fileName: "01 Chapter one.mp3",
              mimeType: "audio/mpeg", content: FakeCatalog.Content(frames: 10, repeats: 3)),
            FakeCatalog.Track(
              id: "two", title: "Chapter two", fileName: nil, mimeType: nil,
              content: FakeCatalog.Content(frames: 1)),
          ])
      ]))

    let tracks = try await source.tracks(in: CollectionRef(rawValue: "b"))

    #expect(
      tracks == [
        MediaTrack(
          key: TrackKey(rawValue: "fake:b/one"), ref: TrackRef(rawValue: "b/one"),
          revision: TrackRevision(rawValue: "10x3"), title: "Chapter one",
          fileName: "01 Chapter one.mp3", mimeType: "audio/mpeg", byteSize: 5_760,
          duration: .milliseconds(720)),
        MediaTrack(
          key: TrackKey(rawValue: "fake:b/two"), ref: TrackRef(rawValue: "b/two"),
          revision: TrackRevision(rawValue: "1x1"), title: "Chapter two", fileName: nil,
          mimeType: nil, byteSize: 192, duration: .milliseconds(24)),
      ])
  }

  @Test(arguments: ["nothing-here", "", "sound-check/scale", "Sound-Check", "fake:sound-check"])
  func theTracksOfABookThatIsNotThereAreNotFound(ref: String) async {
    let source = FakeSource(id: SourceID(rawValue: "fake"), catalog: .standard)
    await #expect(throws: SourceError.notFound) {
      try await source.tracks(in: CollectionRef(rawValue: ref))
    }
  }

  // MARK: - Locators and refs of books

  @Test func theLocatorOfABookResolvesToItEveryTime() async throws {
    let source = FakeSource(id: SourceID(rawValue: "fake"), catalog: .standard)

    let first = try await source.collection(at: "fake://twelve-hours")
    let second = try await source.collection(at: "fake://twelve-hours")

    #expect(first.key.rawValue == "fake:twelve-hours")
    #expect(first.title == "Twelve hours")
    #expect(first.trackCount == 1)
    #expect(second == first)
    #expect(try await source.collection(first.ref) == first)
  }

  @Test(arguments: [
    "", "fake://", "fake:", "fake:sound-check", "fake:/sound-check", "FAKE://sound-check",
    "fake://Sound-Check", "fake://sound-check/", "fake://sound-check/scale", " fake://sound-check",
    "fake://sound-check ", "fake://sound check", "https://t.me/sound_check", "sound-check",
    "fake://\u{301}sound-check",
  ])
  func aTextOfAnotherFormIsNoLocator(text: String) async {
    let source = FakeSource(id: SourceID(rawValue: "fake"), catalog: .standard)
    await #expect(throws: SourceError.unsupportedLocator) {
      try await source.collection(at: text)
    }
  }

  @Test func aLocatorOfABookThatIsNotThereIsNotFound() async {
    let source = FakeSource(id: SourceID(rawValue: "fake"), catalog: .standard)
    await #expect(throws: SourceError.notFound) {
      try await source.collection(at: "fake://nothing-here")
    }
  }

  @Test(arguments: ["nothing-here", "", "sound-check/scale", "fake:sound-check", "SOUND-CHECK"])
  func aRefOfABookThatIsNotThereIsNotFound(ref: String) async {
    let source = FakeSource(id: SourceID(rawValue: "fake"), catalog: .standard)
    await #expect(throws: SourceError.notFound) {
      try await source.collection(CollectionRef(rawValue: ref))
    }
  }

  // MARK: - Keys, refs and revisions

  @Test func keysAndRefsAreTheSameInASecondListingAndInASecondInstance() async throws {
    let first = FakeSource(id: SourceID(rawValue: "fake"), catalog: .standard)
    let second = FakeSource(id: SourceID(rawValue: "fake"), catalog: .standard)

    let books = try await first.collections()
    #expect(try await first.collections() == books)
    #expect(try await second.collections() == books)
    for book in books {
      #expect(try await second.collection(book.ref) == book)
      let tracks = try await first.tracks(in: book.ref)
      #expect(try await second.tracks(in: book.ref) == tracks)
      for track in tracks {
        let stream = try await second.open(track.ref)
        #expect(stream.size == track.byteSize)
        #expect(stream.revision == track.revision)
      }
    }
  }

  @Test func everyKeyStartsWithFakeAndNoTwoAreEqual() async throws {
    let source = Self.source(
      FakeCatalog(books: [
        Self.book("a", "A", tracks: [Self.track("a", "A"), Self.track("b", "B")]),
        Self.book("b", "B", tracks: [Self.track("a", "A")]),
        Self.book("a-b", "A B", tracks: []),
      ]))
    var keys: [String] = []
    for book in try await source.collections() {
      keys.append(book.key.rawValue)
      keys += try await source.tracks(in: book.ref).map(\.key.rawValue)
    }

    #expect(keys == ["fake:a", "fake:a/a", "fake:a/b", "fake:b", "fake:b/a", "fake:a-b"])
    #expect(Set(keys).count == keys.count)
  }

  /// A key is made of identifiers only: moving a book or a track to another place, or giving it
  /// another title, keeps its key (ID-3, ID-4).
  @Test func aKeyIsKeptWhenTheOrderAndTheTitlesChange() async throws {
    let before = Self.source(
      FakeCatalog(books: [
        Self.book("x", "Ex", tracks: [Self.track("p", "Pe"), Self.track("q", "Qu")]),
        Self.book("y", "Why", tracks: []),
      ]))
    let after = Self.source(
      FakeCatalog(books: [
        Self.book("y", "Another title", tracks: []),
        Self.book("x", "Ex, renamed", tracks: [Self.track("q", "Qu 2"), Self.track("p", "Pe 2")]),
      ]))

    let booksBefore = try await before.collections()
    let booksAfter = try await after.collections()
    #expect(booksBefore.map(\.key.rawValue) == ["fake:x", "fake:y"])
    #expect(booksAfter.map(\.key.rawValue) == ["fake:y", "fake:x"])
    let tracksBefore = try await before.tracks(in: CollectionRef(rawValue: "x"))
    let tracksAfter = try await after.tracks(in: CollectionRef(rawValue: "x"))
    #expect(tracksBefore.map(\.key.rawValue) == ["fake:x/p", "fake:x/q"])
    #expect(tracksAfter.map(\.key.rawValue) == ["fake:x/q", "fake:x/p"])
  }

  /// The revision follows the content and nothing else (ID-5).
  @Test func theRevisionChangesWithTheContentAndOnlyThen() async throws {
    let original = FakeCatalog.Track(
      id: "t", title: "Title", fileName: "t.mp3", mimeType: "audio/mpeg",
      content: FakeCatalog.Content(frames: 100, repeats: 2))
    let renamed = FakeCatalog.Track(
      id: "t", title: "Another title", fileName: "other.mp3", mimeType: "audio/mp4",
      content: FakeCatalog.Content(frames: 100, repeats: 2))
    let moreFrames = FakeCatalog.Track(
      id: "t", title: "Title", fileName: "t.mp3", mimeType: "audio/mpeg",
      content: FakeCatalog.Content(frames: 101, repeats: 2))
    let moreRepeats = FakeCatalog.Track(
      id: "t", title: "Title", fileName: "t.mp3", mimeType: "audio/mpeg",
      content: FakeCatalog.Content(frames: 100, repeats: 3))

    var revisions: [TrackRevision] = []
    for track in [original, renamed, moreFrames, moreRepeats] {
      let source = Self.source(FakeCatalog(books: [Self.book("b", "Book", tracks: [track])]))
      let listed = try await source.tracks(in: CollectionRef(rawValue: "b"))
      revisions.append(try #require(listed.first).revision)
    }

    #expect(revisions[1] == revisions[0])
    #expect(revisions[2] != revisions[0])
    #expect(revisions[3] != revisions[0])
    #expect(revisions[3] != revisions[2])
  }

  // MARK: - Open

  @Test func openReportsTheSizeTheRevisionAndTheMIMETypeOfTheListing() async throws {
    let source = FakeSource(id: SourceID(rawValue: "fake"), catalog: .standard)
    let track = try #require(
      try await source.tracks(in: CollectionRef(rawValue: "twelve-hours")).first)

    let stream = try await source.open(track.ref)

    #expect(stream.size == 345_600_000)
    #expect(stream.revision == track.revision)
    #expect(stream.mimeType == "audio/mpeg")
  }

  @Test(arguments: [
    "sound-check/nothing-here", "nothing-here/scale", "sound-check", "", "/", "sound-check/",
    "/scale", "sound-check/scale/extra", "fake:sound-check/scale", "twelve-hours/scale",
  ])
  func openingATrackThatIsNotThereIsNotFound(ref: String) async {
    let source = FakeSource(id: SourceID(rawValue: "fake"), catalog: .standard)
    await #expect(throws: SourceError.notFound) {
      try await source.open(TrackRef(rawValue: ref))
    }
  }

  // MARK: - State and authorization

  @Test func everyCallerOfStatesGetsReadyAtOnce() async {
    let source = FakeSource(id: SourceID(rawValue: "fake"), catalog: .standard)
    var first = source.states().makeAsyncIterator()
    var second = source.states().makeAsyncIterator()

    #expect(await first.next() == .ready)
    #expect(await second.next() == .ready)
  }

  @Test func anAnswerIsAlwaysToAFormThatIsNotCurrent() async {
    let source = FakeSource(id: SourceID(rawValue: "fake"), catalog: .standard)
    await #expect(throws: SourceError.invalidRequest) {
      try await source.submit([.phoneNumber: "+10000000000"], to: "phone")
    }
    await #expect(throws: SourceError.invalidRequest) {
      try await source.submit([:], to: "")
    }
  }

  @Test func signingOutChangesNothing() async throws {
    let source = FakeSource(id: SourceID(rawValue: "fake"), catalog: .standard)
    let before = try await source.collections()

    try await source.signOut()

    var states = source.states().makeAsyncIterator()
    #expect(await states.next() == .ready)
    #expect(try await source.collections() == before)
  }

  // MARK: - Cancellation

  /// Every call made from a cancelled task throws `cancelled` before it does anything, also when it
  /// would have thrown another error or returned a value (MS-4).
  @Test(arguments: Call.allCases)
  func aCallFromACancelledTaskThrowsCancelled(call: Call) async throws {
    let source = FakeSource(id: SourceID(rawValue: "fake"), catalog: .standard)
    let stream = try await source.open(TrackRef(rawValue: "sound-check/scale"))

    let error = await Task { () async -> SourceError? in
      withUnsafeCurrentTask { $0?.cancel() }
      do throws(SourceError) {
        try await call.make(on: source, stream: stream)
        return nil
      } catch {
        return error
      }
    }.value

    #expect(error == .cancelled)
  }

  /// The calls that throw, each with arguments that would otherwise succeed or throw another error.
  enum Call: CaseIterable, Sendable {
    case submit, signOut, locator, wrongLocator, ref, collections, tracks, open, read, badRead

    func make(on source: FakeSource, stream: any MediaStream) async throws(SourceError) {
      switch self {
      case .submit: try await source.submit([.password: "x"], to: "form")
      case .signOut: try await source.signOut()
      case .locator: _ = try await source.collection(at: "fake://sound-check")
      case .wrongLocator: _ = try await source.collection(at: "https://example.com")
      case .ref: _ = try await source.collection(CollectionRef(rawValue: "sound-check"))
      case .collections: _ = try await source.collections()
      case .tracks: _ = try await source.tracks(in: CollectionRef(rawValue: "sound-check"))
      case .open: _ = try await source.open(TrackRef(rawValue: "sound-check/scale"))
      case .read: _ = try await stream.read(at: 0, maxLength: 16)
      case .badRead: _ = try await stream.read(at: -1, maxLength: 0)
      }
    }
  }

  // MARK: - Helpers

  static func source(_ catalog: FakeCatalog) -> FakeSource {
    FakeSource(id: SourceID(rawValue: "fake"), catalog: catalog)
  }

  static func book(_ id: String, _ title: String, tracks: [FakeCatalog.Track]) -> FakeCatalog.Book {
    FakeCatalog.Book(id: id, title: title, tracks: tracks)
  }

  static func track(
    _ id: String, _ title: String, content: FakeCatalog.Content = FakeCatalog.Content(frames: 1)
  ) -> FakeCatalog.Track {
    FakeCatalog.Track(
      id: id, title: title, fileName: "\(id).mp3", mimeType: "audio/mpeg", content: content)
  }
}
