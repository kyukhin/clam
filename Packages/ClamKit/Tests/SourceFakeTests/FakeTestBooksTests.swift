import Foundation
import Testing

@testable import SourceFake

/// The standard catalog has the 14 books of spec E-07, "The test books", and ticket #177 lists
/// them. Spec E-07, C2.
@Suite struct FakeTestBooksTests {
  private static let books = FakeCatalog.standard.books

  /// The 12 new books in their order, each with its count of chapters.
  private static let newBooks: [(title: String, chapters: Int)] = [
    ("Jules Verne - Twenty Thousand Leagues Under the Sea", 80),
    ("Herman Melville - Moby-Dick; or, The Whale", 135),
    ("Robert Louis Stevenson - Treasure Island", 34),
    ("Jerome K. Jerome - Three Men in a Boat (To Say Nothing of the Dog)", 19),
    ("Jack London - The Sea-Wolf", 39),
    ("Mary Shelley - Frankenstein", 24),
    ("Bram Stoker - Dracula", 27),
    ("H. G. Wells - The Time Machine", 12),
    ("Daniel Defoe - Robinson Crusoe", 20),
    ("Joseph Conrad - The Mirror of the Sea", 15),
    ("Arthur Conan Doyle - The Hound of the Baskervilles", 15),
    ("Mark Twain - The Adventures of Tom Sawyer", 35),
  ]

  /// The first 11 chapters of the first new book, in the order of the source, with the duration
  /// that a row of frame L9 writes.
  private static let firstChapters: [(title: String, text: String)] = [
    ("Chapter 01. A Shifting Reef", "21:07"),
    ("Chapter 02. Pro and Con", "18:45"),
    ("Chapter 03. I Form My Resolution", "42:10"),
    ("Chapter 05. At a Venture", "24:31"),
    ("Chapter 04. Ned Land", "26:02"),
    ("Chapter 06. At Full Steam", "29:48"),
    ("Chapter 07. The Unknown Whale", "23:16"),
    ("Chapter 08. Mobilis in Mobili (second recording)", "38:54"),
    ("Chapter 10. The Man of the Seas", "31:40"),
    ("Chapter 09. Ned Land's Tempers", "19:55"),
    ("Chapter 11. All by Electricity", "27:12"),
  ]

  @Test func theStandardCatalogHasTheTwoBooksOfE02AndThen12Books() {
    #expect(Self.books.count == 14)
    #expect(Self.books.prefix(2).map(\.title) == ["Sound check", "Twelve hours"])
    #expect(Self.books.dropFirst(2).map(\.title) == Self.newBooks.map(\.title))
    #expect(Self.books.dropFirst(2).map(\.tracks.count) == Self.newBooks.map(\.chapters))
  }

  @Test func theTwoBooksOfE02DoNotChange() throws {
    let soundCheck = try #require(Self.books.first)
    #expect(soundCheck.id == "sound-check")
    #expect(soundCheck.tracks.map(\.id) == ["scale"])
    #expect(soundCheck.tracks.first?.content == FakeCatalog.Content(frames: 1_250))
    let twelveHours = Self.books[1]
    #expect(twelveHours.id == "twelve-hours")
    #expect(twelveHours.tracks.map(\.id) == ["twelve-hours"])
    #expect(twelveHours.tracks.first?.content.duration == .seconds(12 * 60 * 60))
  }

  @Test func theFirstElevenChaptersOfTheFirstNewBookAreThoseOfTheList() {
    let chapters = Self.books[2].tracks.prefix(Self.firstChapters.count)
    #expect(chapters.map(\.title) == Self.firstChapters.map(\.title))
    #expect(chapters.map { Self.written($0.content.duration) } == Self.firstChapters.map(\.text))
  }

  @Test func eachDurationOfTheListIsInTheSecondThatTheListGives() {
    let seconds = [1_267, 1_125, 2_530, 1_471, 1_562, 1_788, 1_396, 2_334, 1_900, 1_195, 1_632]
    let chapters = Self.books[2].tracks.prefix(seconds.count)
    for (chapter, second) in zip(chapters, seconds) {
      #expect(chapter.content.duration >= .seconds(second))
      #expect(chapter.content.duration < .seconds(second + 1))
    }
  }

  /// The numbers of the chapters of a book in the order of the source: 1 to n, but in the first
  /// new book 5 is before 4 and 10 is before 9.
  private static func numbers(ofBook book: Int) -> [Int] {
    var numbers = Array(1...books[book].tracks.count)
    if book == 2 {
      numbers.swapAt(3, 4)
      numbers.swapAt(8, 9)
    }
    return numbers
  }

  @Test(arguments: 2..<14)
  func theFileNameOfEachChapterIsItsNumberInTwoDigitsAtLeastAndAnMP3Type(book: Int) {
    let tracks = Self.books[book].tracks
    let expected = Self.numbers(ofBook: book).map { $0 < 10 ? "0\($0).mp3" : "\($0).mp3" }
    #expect(tracks.map(\.fileName) == expected)
    #expect(tracks.allSatisfy { $0.mimeType == "audio/mpeg" })
  }

  @Test func chapter5IsBeforeChapter4AndChapter10IsBeforeChapter9InTheFirstNewBook() {
    let names = Self.books[2].tracks.compactMap(\.fileName)
    #expect(
      names.prefix(11)
        == ["01.mp3", "02.mp3", "03.mp3", "05.mp3", "04.mp3", "06.mp3"]
        + ["07.mp3", "08.mp3", "10.mp3", "09.mp3", "11.mp3"])
    #expect(names.last == "80.mp3")
  }

  @Test(arguments: 2..<14)
  func eachChapterAfterTheListHasATitleOfItsNumberAndALengthOf10To45Minutes(book: Int) {
    let tracks = Self.books[book].tracks
    let first = book == 2 ? Self.firstChapters.count : 0
    for (place, track) in tracks.enumerated() where place >= first {
      // Only the first book has a chapter out of its place, and only inside the list.
      #expect(track.title == "Chapter \(place + 1)")
      #expect(track.content.duration >= .seconds(10 * 60))
      #expect(track.content.duration < .seconds(45 * 60 + 1))
    }
  }

  @Test(arguments: 2..<14)
  func twoChaptersNextToEachOtherDifferInLength(book: Int) {
    let tracks = Self.books[book].tracks
    for (earlier, later) in zip(tracks, tracks.dropFirst()) {
      #expect(earlier.content.duration != later.content.duration)
    }
    // Also next to each other in the order of the numbers, which the source breaks in book 1.
    let byNumber = zip(Self.numbers(ofBook: book), tracks).sorted { $0.0 < $1.0 }.map(\.1)
    for (earlier, later) in zip(byNumber, byNumber.dropFirst()) {
      #expect(earlier.content.duration != later.content.duration)
    }
  }

  @Test func eachTitleHasLettersOfBasicLatinOnly() {
    for book in Self.books {
      #expect(book.title.unicodeScalars.allSatisfy { (0x20...0x7E).contains($0.value) })
      for track in book.tracks {
        #expect(track.title.unicodeScalars.allSatisfy { (0x20...0x7E).contains($0.value) })
      }
    }
  }

  @Test(arguments: [600, 1_267, 2_700, 2_701, 43_200])
  func aContentOfWholeSecondsPlaysForThoseSecondsAndLessThanOneMore(seconds: Int) {
    let content = FakeCatalog.Content(playingSeconds: seconds)
    #expect(content.duration >= .seconds(seconds))
    #expect(content.duration < .seconds(seconds + 1))
  }

  private static func written(_ duration: Duration) -> String {
    let total = Int(duration.components.seconds)
    let hours = total / 3_600
    let minutes = total % 3_600 / 60
    let seconds = total % 60
    let pair = { (value: Int) in value < 10 ? "0\(value)" : "\(value)" }
    return hours > 0
      ? "\(hours):\(pair(minutes)):\(pair(seconds))" : "\(pair(minutes)):\(pair(seconds))"
  }
}
