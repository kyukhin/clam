import Foundation
import SourceAPI
import Testing

@testable import SourceFake

/// Changed and removed content of a `FakeSource`: a track with new content keeps its key and gets
/// a new revision, its old stream throws `contentChanged` and a new `open` serves the new bytes;
/// a removed track and a removed book are `notFound` and no longer listed. Spec E-02, "The fake
/// source", C6; `CONTRACTS.md`, MS-16, MS-20, MS-24, ID-4, ID-5.
@Suite(.timeLimit(.minutes(1))) struct FakeContentChangeTests {
  typealias Support = ControlTestSupport

  static let book = CollectionRef(rawValue: "b")
  static let first = TrackRef(rawValue: "b/one")
  static let second = TrackRef(rawValue: "b/two")

  /// A book "b" with two tracks of 10 frames twice and 5 frames once, and a book "c" with one.
  static func source() -> FakeSource {
    FakeSourceTests.source(
      FakeCatalog(books: [
        FakeSourceTests.book(
          "b", "Book",
          tracks: [
            FakeSourceTests.track(
              "one", "One", content: FakeCatalog.Content(frames: 10, repeats: 2)),
            FakeSourceTests.track("two", "Two", content: FakeCatalog.Content(frames: 5)),
          ]),
        FakeSourceTests.book("c", "Other", tracks: [FakeSourceTests.track("three", "Three")]),
      ]))
  }

  // MARK: - New content

  @Test func aTrackWithNewContentKeepsItsKeyAndGetsANewRevision() async throws {
    let source = Self.source()
    let before = try #require(try await source.tracks(in: Self.book).first)
    let oldStream = try await source.open(Self.first)
    #expect(try await oldStream.read(at: 0, maxLength: 100).count == 100)

    try source.changeContent(of: Self.first, to: FakeCatalog.Content(frames: 42))

    let after = try #require(try await source.tracks(in: Self.book).first)
    #expect(after.key == before.key)
    #expect(after.ref == before.ref)
    #expect(after.revision != before.revision)
    #expect(before.revision.rawValue == "10x2")
    #expect(after.revision.rawValue == "42x1")
    #expect(after.byteSize == 8_064)
    #expect(after.duration == .milliseconds(1_008))
    #expect(after.title == before.title)

    await #expect(throws: SourceError.contentChanged) {
      try await oldStream.read(at: 0, maxLength: 100)
    }
    await #expect(throws: SourceError.contentChanged) {
      try await oldStream.read(at: 3_000, maxLength: 1)
    }

    let newStream = try await source.open(Self.first)
    #expect(newStream.size == 8_064)
    #expect(newStream.revision == after.revision)
    let bytes = try await newStream.read(at: 0, maxLength: 100_000)
    #expect(try bytes == TestSound.bytes().prefix(8_064))
  }

  /// New content with another number of repeats only: the same frames, another file.
  @Test func moreRepeatsOfTheSameFramesAreNewContent() async throws {
    let source = Self.source()
    let oldStream = try await source.open(Self.second)

    try source.changeContent(of: Self.second, to: FakeCatalog.Content(frames: 5, repeats: 3))

    await #expect(throws: SourceError.contentChanged) {
      try await oldStream.read(at: 0, maxLength: 10)
    }
    let newStream = try await source.open(Self.second)
    #expect(newStream.size == 2_880)
    #expect(newStream.revision.rawValue == "5x3")
    let prefix = try TestSound.bytes().prefix(960)
    #expect(try await newStream.read(at: 0, maxLength: 10_000) == prefix + prefix + prefix)
  }

  /// The same content again is no change of the bytes: the revision stays, and so does the old
  /// stream (ID-5: the revision changes when the bytes change, and only then).
  @Test func theSameContentAgainKeepsTheRevisionAndTheStream() async throws {
    let source = Self.source()
    let stream = try await source.open(Self.second)

    try source.changeContent(of: Self.second, to: FakeCatalog.Content(frames: 5))

    #expect(try await source.tracks(in: Self.book).last?.revision == stream.revision)
    #expect(try await stream.read(at: 0, maxLength: 10_000) == TestSound.bytes().prefix(960))
  }

  @Test func aChangeOfOneTrackLeavesTheOtherTracksAlone() async throws {
    let source = Self.source()
    let other = try await source.open(Self.second)
    let before = try await source.tracks(in: Self.book)

    try source.changeContent(of: Self.first, to: FakeCatalog.Content(frames: 1))

    let after = try await source.tracks(in: Self.book)
    #expect(after.map(\.key) == before.map(\.key))
    #expect(after.last == before.last)
    #expect(try await other.read(at: 0, maxLength: 10_000) == TestSound.bytes().prefix(960))
  }

  /// A read that waits at the gate while the content changes throws `contentChanged` once the
  /// gate opens: no byte of another revision reaches the stream (MS-24).
  @Test func aReadThatWaitedWhileTheContentChangedThrowsContentChanged() async throws {
    let source = Self.source()
    let stream = try await source.open(Self.first)
    source.closeGate(for: .read)
    let task = Support.start { try await stream.read(at: 0, maxLength: 16) }
    try await source.waitUntilWaiting(1, for: .read)

    try source.changeContent(of: Self.first, to: FakeCatalog.Content(frames: 3))
    source.openGate(for: .read)

    #expect(
      await Support.result(of: task, openingOnCancel: .read, of: source)
        == .failure(.contentChanged))
  }

  /// Reads of the old stream run while the test changes the content from its own task: each read
  /// gives the bytes of the old revision or throws `contentChanged`, and the reads after the
  /// change throw it.
  @Test func readsWhileTheContentChangesGiveTheOldBytesOrContentChanged() async throws {
    let source = Self.source()
    let stream = try await source.open(Self.first)
    let sound = try TestSound.bytes()
    let expected = sound.prefix(1_920) + sound.prefix(1_920)

    let results = await withTaskGroup { group in
      for index in 0..<64 {
        group.addTask { () -> (Int64, Result<Data, SourceError>) in
          let offset = Int64(index * 50)
          do throws(SourceError) {
            return (offset, .success(try await stream.read(at: offset, maxLength: 200)))
          } catch {
            return (offset, .failure(error))
          }
        }
      }
      group.addTask {
        _ = try? source.changeContent(of: Self.first, to: FakeCatalog.Content(frames: 2))
        return (-1, .success(Data()))
      }
      return await group.reduce(into: []) { $0.append($1) }
    }

    for (offset, result) in results where offset >= 0 {
      switch result {
      case .success(let bytes):
        let start = expected.startIndex + Int(offset)
        #expect(bytes == expected[start..<start + 200], "offset \(offset)")
      case .failure(let error):
        #expect(error == .contentChanged, "offset \(offset)")
      }
    }
    await #expect(throws: SourceError.contentChanged) {
      try await stream.read(at: 0, maxLength: 1)
    }
  }

  // MARK: - Removal

  @Test func aRemovedTrackIsNotListedAndNotFound() async throws {
    let source = Self.source()
    let removedStream = try await source.open(Self.first)
    let keptStream = try await source.open(Self.second)

    try source.removeTrack(Self.first)

    #expect(try await source.tracks(in: Self.book).map(\.ref) == [Self.second])
    #expect(try await source.collection(Self.book).trackCount == 1)
    await #expect(throws: SourceError.notFound) { try await source.open(Self.first) }
    await #expect(throws: SourceError.contentChanged) {
      try await removedStream.read(at: 0, maxLength: 16)
    }
    #expect(try await keptStream.read(at: 0, maxLength: 16) == TestSound.bytes().prefix(16))
    #expect(try await source.open(Self.second).size == 960)
  }

  @Test func aRemovedBookIsNotListedAndNotFound() async throws {
    let source = Self.source()
    let removedStream = try await source.open(Self.second)
    let otherStream = try await source.open(TrackRef(rawValue: "c/three"))

    try source.removeCollection(Self.book)

    #expect(try await source.collections().map(\.key.rawValue) == ["fake:c"])
    await #expect(throws: SourceError.notFound) { try await source.collection(at: "fake://b") }
    await #expect(throws: SourceError.notFound) { try await source.collection(Self.book) }
    await #expect(throws: SourceError.notFound) { try await source.tracks(in: Self.book) }
    await #expect(throws: SourceError.notFound) { try await source.open(Self.first) }
    await #expect(throws: SourceError.notFound) { try await source.open(Self.second) }
    await #expect(throws: SourceError.contentChanged) {
      try await removedStream.read(at: 0, maxLength: 16)
    }
    #expect(try await otherStream.read(at: 0, maxLength: 16) == TestSound.bytes().prefix(16))
    #expect(try await source.collection(at: "fake://c").title == "Other")
  }

  @Test func theLastTrackOfABookCanBeRemovedAndTheBookStays() async throws {
    let source = Self.source()

    try source.removeTrack(TrackRef(rawValue: "c/three"))

    #expect(try await source.tracks(in: CollectionRef(rawValue: "c")).isEmpty)
    #expect(try await source.collection(CollectionRef(rawValue: "c")).trackCount == 0)
  }

  // MARK: - What is not there

  @Test(arguments: ["b/nothing", "nothing/one", "b", "", "b/one/extra", "c/one"])
  func aControlForATrackThatIsNotThereIsNotFound(ref: String) async throws {
    let source = Self.source()
    let before = try await source.tracks(in: Self.book)

    #expect(throws: SourceError.notFound) {
      try source.changeContent(of: TrackRef(rawValue: ref), to: FakeCatalog.Content(frames: 1))
    }
    #expect(throws: SourceError.notFound) { try source.removeTrack(TrackRef(rawValue: ref)) }

    #expect(try await source.tracks(in: Self.book) == before)
  }

  @Test(arguments: ["nothing", "", "b/one", "B"])
  func aControlForABookThatIsNotThereIsNotFound(ref: String) async throws {
    let source = Self.source()
    #expect(throws: SourceError.notFound) {
      try source.removeCollection(CollectionRef(rawValue: ref))
    }
    #expect(try await source.collections().count == 2)
  }

  @Test func aTrackOrABookRemovedTwiceIsNotFoundTheSecondTime() throws {
    let source = Self.source()
    try source.removeTrack(Self.first)
    #expect(throws: SourceError.notFound) { try source.removeTrack(Self.first) }
    try source.removeCollection(Self.book)
    #expect(throws: SourceError.notFound) { try source.removeCollection(Self.book) }
    #expect(throws: SourceError.notFound) {
      try source.changeContent(of: Self.second, to: FakeCatalog.Content(frames: 1))
    }
  }
}
