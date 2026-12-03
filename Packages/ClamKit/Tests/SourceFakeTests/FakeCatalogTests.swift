import Foundation
import Testing

@testable import SourceFake

/// A catalog and a content are values that say what a fake track is, and refuse what makes none.
/// Spec E-02, "The fake source", C5.
@Suite struct FakeCatalogTests {
  @Test(
    arguments: [
      (1_250, 1, 240_000, 30_000),
      (1_250, 1_440, 345_600_000, 43_200_000),
      (42, 1, 8_064, 1_008),
      (1, 1, 192, 24),
      (3, 5, 2_880, 360),
    ] as [(Int, Int, Int64, Int64)])
  func aContentHasTheSizeAndThePlayingTimeOfItsFrames(
    frames: Int, repeats: Int, bytes: Int64, milliseconds: Int64
  ) {
    let content = FakeCatalog.Content(frames: frames, repeats: repeats)
    #expect(content.byteSize == bytes)
    #expect(content.duration == .milliseconds(milliseconds))
  }

  @Test func aContentIsPlayedOnceUnlessItSaysOtherwise() {
    #expect(FakeCatalog.Content(frames: 7).repeats == 1)
  }

  @Test(arguments: [
    (1, 1), (1_250, 1), (1_250, 1_440), (1, Int(Int64.max / 192)),
  ])
  func aContentWithinTheRangesHasNoProblem(frames: Int, repeats: Int) {
    #expect(FakeCatalog.Content.problem(frames: frames, repeats: repeats) == nil)
  }

  @Test(arguments: [
    (0, 1), (-1, 1), (1_251, 1), (1, 0), (1, -3), (1, Int(Int64.max / 192) + 1),
    (1_250, Int(Int64.max / 240_000) + 1),
  ])
  func aContentOutsideTheRangesHasAProblem(frames: Int, repeats: Int) {
    #expect(FakeCatalog.Content.problem(frames: frames, repeats: repeats) != nil)
  }

  @Test func aCatalogOfBooksWithGoodIdentifiersHasNoProblem() {
    let books = [
      book("a-1", tracks: [track("x"), track("y-2")]),
      book("b", tracks: [track("x")]),
      book("empty", tracks: []),
    ]
    #expect(FakeCatalog.problem(in: books) == nil)
    #expect(FakeCatalog.problem(in: []) == nil)
  }

  @Test(arguments: ["", "Sound", "a b", "a/b", "a:b", "a_b", "é", "a.b"])
  func aBookIdentifierOutsideTheAlphabetIsAProblem(id: String) {
    #expect(FakeCatalog.problem(in: [book(id, tracks: [])]) != nil)
  }

  @Test(arguments: ["", "Scale", "a b", "a/b", "a:b"])
  func aTrackIdentifierOutsideTheAlphabetIsAProblem(id: String) {
    #expect(FakeCatalog.problem(in: [book("b", tracks: [track(id)])]) != nil)
  }

  @Test func twoBooksWithOneIdentifierAreAProblem() {
    let problem = FakeCatalog.problem(in: [book("b", tracks: []), book("b", tracks: [])])
    #expect(problem?.contains("two books") == true)
  }

  @Test func twoTracksOfOneBookWithOneIdentifierAreAProblem() {
    let problem = FakeCatalog.problem(in: [book("b", tracks: [track("t"), track("t")])])
    #expect(problem?.contains("two tracks") == true)
  }

  @Test func oneTrackIdentifierInTwoBooksIsNoProblem() {
    #expect(
      FakeCatalog.problem(in: [book("a", tracks: [track("t")]), book("b", tracks: [track("t")])])
        == nil)
  }

  @Test func aTrackWithoutATitleIsAProblem() {
    let untitled = FakeCatalog.Track(
      id: "t", title: "", fileName: "t.mp3", mimeType: "audio/mpeg",
      content: FakeCatalog.Content(frames: 1))
    #expect(FakeCatalog.problem(in: [book("b", tracks: [untitled])])?.contains("no title") == true)
  }

  @Test func theStandardCatalogIsAValidCatalog() {
    #expect(FakeCatalog.problem(in: FakeCatalog.standard.books) == nil)
  }

  private func book(_ id: String, tracks: [FakeCatalog.Track]) -> FakeCatalog.Book {
    FakeCatalog.Book(id: id, title: "Book \(id)", tracks: tracks)
  }

  private func track(_ id: String) -> FakeCatalog.Track {
    FakeCatalog.Track(
      id: id, title: "Track \(id)", fileName: "\(id).mp3", mimeType: "audio/mpeg",
      content: FakeCatalog.Content(frames: 1))
  }
}
