import ContractSuite
import Foundation
import SourceAPI
import Testing

@testable import SourceFake

/// The contract suite on a `FakeSource`, the optional cases included (spec E-02, C4;
/// `docs/architecture/CONTRACTS.md`, "The contract suite"). One parameterized test runs the list
/// for the fake's fixture, so a failed case shows by its name (ADR-0003, L2).
@Suite struct FakeContractTests {
  @Test(arguments: MediaSourceContract.cases(for: FakeContractTests.fixture))
  func theFakeSourcePasses(_ contractCase: ContractCase) async throws {
    try await contractCase.run(on: Self.fixture)
  }

  /// The fake source gives every part of a fixture, so it runs every case (C4).
  @Test func theListForTheFakesFixtureIsTheWholeList() {
    #expect(
      MediaSourceContract.cases(for: Self.fixture).map(\.name)
        == MediaSourceContract.cases.map(\.name))
    #expect(!MediaSourceContract.cases.isEmpty)
  }

  /// The fixture says of the catalog what the catalog holds: the sizes, and the bytes of the
  /// sample, which `FakeReadTests` proves the source serves.
  @Test func theFixtureSaysWhatTheCatalogHolds() throws {
    let book = try #require(Self.catalog.books.first)
    #expect(Self.fixture.collection.title == book.title)
    #expect(
      Self.fixture.collection.tracks
        == book.tracks.map {
          ExpectedTrack(title: $0.title, fileName: $0.fileName, byteSize: $0.content.byteSize)
        })
    let sound = try TestSound.bytes()
    let sample = book.tracks[Self.fixture.sampleTrackIndex].content
    let period = Int(sample.period)
    #expect(sample.repeats == 2)
    #expect(Int64(Self.fixture.sampleContent.count) == sample.byteSize)
    #expect(Self.fixture.sampleContent.prefix(period) == sound.prefix(period))
    #expect(Self.fixture.sampleContent.suffix(period) == sound.prefix(period))
  }

  // MARK: - The fixture

  /// A test catalog, not the standard one: a book of a few short tracks, listed in an order that
  /// is neither the order of their titles nor of their identifiers, one of them without a file
  /// name; and a book without a track.
  static let catalog = FakeCatalog(books: [
    FakeCatalog.Book(
      id: "contract", title: "Contract book",
      tracks: [
        FakeCatalog.Track(
          id: "one", title: "Chapter one", fileName: "01-one.mp3", mimeType: "audio/mpeg",
          content: FakeCatalog.Content(frames: 3)),
        FakeCatalog.Track(
          id: "two", title: "Chapter two", fileName: "02-two.mp3", mimeType: "audio/mpeg",
          content: FakeCatalog.Content(frames: 5, repeats: 2)),
        FakeCatalog.Track(
          id: "three", title: "Chapter three", fileName: nil, mimeType: nil,
          content: FakeCatalog.Content(frames: 1)),
      ]),
    FakeCatalog.Book(id: "silent", title: "Silent book", tracks: []),
  ])

  /// The whole content of "Chapter two": the first 5 frames of the test sound, twice. Empty when
  /// the bundle lacks the test sound, which `TestSoundTests` reports.
  static let sampleContent: Data = {
    let frames = (try? TestSound.bytes())?.prefix(5 * FakeCatalog.Content.frameSize) ?? Data()
    return frames + frames
  }()

  static let fixture = ContractFixture(
    makeSource: { FakeSource(id: SourceID(rawValue: "fake"), catalog: catalog) },
    storageKind: "fake",
    collection: ExpectedCollection(
      locator: "fake://contract", title: "Contract book",
      tracks: [
        ExpectedTrack(title: "Chapter one", fileName: "01-one.mp3", byteSize: 576),
        ExpectedTrack(title: "Chapter two", fileName: "02-two.mp3", byteSize: 1_920),
        ExpectedTrack(title: "Chapter three", fileName: nil, byteSize: 192),
      ]),
    sampleTrackIndex: 1,
    sampleContent: sampleContent,
    notALocator: "https://example.com/contract",
    missingLocator: "fake://missing",
    missingCollection: CollectionRef(rawValue: "missing"),
    missingTrack: TrackRef(rawValue: "contract/missing"),
    emptyCollectionLocator: "fake://silent")
}
