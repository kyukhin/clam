import Foundation

/// The 12 books that the standard catalog holds after "Sound check" and "Twelve hours". Spec E-07,
/// "The test books"; the titles, the counts and the chapters of the first book are in ticket #177.
///
/// Each title is the title of a book in the public domain, in letters of Basic Latin. Each
/// chapter has the title `Chapter` and its number, and the file name is its number in two digits
/// at least and `.mp3`. The content is frames of the test sound, so the repository holds no new
/// sound. Nothing is random: each run has the same books.
extension FakeCatalog {
  /// The books, in the order of the standard catalog.
  static let testBooks: [Book] = bookList.enumerated().map { index, entry in
    Book(
      id: entry.id, title: entry.title,
      tracks: index == 0 ? firstBookTracks : tracks(ofBook: index, chapters: entry.chapters))
  }

  private static let bookList: [(id: String, title: String, chapters: Int)] = [
    ("twenty-thousand-leagues", "Jules Verne - Twenty Thousand Leagues Under the Sea", 80),
    ("moby-dick", "Herman Melville - Moby-Dick; or, The Whale", 135),
    ("treasure-island", "Robert Louis Stevenson - Treasure Island", 34),
    (
      "three-men-in-a-boat",
      "Jerome K. Jerome - Three Men in a Boat (To Say Nothing of the Dog)", 19
    ),
    ("the-sea-wolf", "Jack London - The Sea-Wolf", 39),
    ("frankenstein", "Mary Shelley - Frankenstein", 24),
    ("dracula", "Bram Stoker - Dracula", 27),
    ("the-time-machine", "H. G. Wells - The Time Machine", 12),
    ("robinson-crusoe", "Daniel Defoe - Robinson Crusoe", 20),
    ("the-mirror-of-the-sea", "Joseph Conrad - The Mirror of the Sea", 15),
    ("the-hound-of-the-baskervilles", "Arthur Conan Doyle - The Hound of the Baskervilles", 15),
    ("tom-sawyer", "Mark Twain - The Adventures of Tom Sawyer", 35),
  ]

  /// The first 11 chapters of the first book, in the order of the source: chapter 5 is before
  /// chapter 4, and chapter 10 is before chapter 9. The durations are those of frame L9 of
  /// `library.html`, in seconds.
  private static let firstBookHead: [(number: Int, title: String, seconds: Int)] = [
    (1, "Chapter 01. A Shifting Reef", 21 * 60 + 7),
    (2, "Chapter 02. Pro and Con", 18 * 60 + 45),
    (3, "Chapter 03. I Form My Resolution", 42 * 60 + 10),
    (5, "Chapter 05. At a Venture", 24 * 60 + 31),
    (4, "Chapter 04. Ned Land", 26 * 60 + 2),
    (6, "Chapter 06. At Full Steam", 29 * 60 + 48),
    (7, "Chapter 07. The Unknown Whale", 23 * 60 + 16),
    (8, "Chapter 08. Mobilis in Mobili (second recording)", 38 * 60 + 54),
    (10, "Chapter 10. The Man of the Seas", 31 * 60 + 40),
    (9, "Chapter 09. Ned Land's Tempers", 19 * 60 + 55),
    (11, "Chapter 11. All by Electricity", 27 * 60 + 12),
  ]

  private static let firstBookTracks: [Track] =
    firstBookHead.map { chapter in
      track(number: chapter.number, title: chapter.title, seconds: chapter.seconds)
    }
    + (firstBookHead.count + 1...80).map { number in
      track(
        number: number, title: "Chapter \(number)", seconds: seconds(ofChapter: number, book: 0))
    }

  /// The chapters 1 to `chapters` of a book, in the order of their numbers.
  private static func tracks(ofBook book: Int, chapters: Int) -> [Track] {
    (1...chapters).map { number in
      track(
        number: number, title: "Chapter \(number)", seconds: seconds(ofChapter: number, book: book))
    }
  }

  private static func track(number: Int, title: String, seconds: Int) -> Track {
    let digits = number < 10 ? "0\(number)" : "\(number)"
    return Track(
      id: "chapter-\(digits)", title: title, fileName: "\(digits).mp3", mimeType: "audio/mpeg",
      content: Content(playingSeconds: seconds))
  }

  /// The length of a chapter with no length in the list: 10 to 45 minutes. Two chapters of one
  /// book, next to each other in the numbers, differ by 977 seconds modulo 2,101, which is not 0.
  private static func seconds(ofChapter number: Int, book: Int) -> Int {
    600 + (number * 977 + book * 389) % 2_101
  }
}

extension FakeCatalog.Content {
  /// A content that plays for the whole second count `seconds`, and not for a part of the next
  /// second: the playing time is `seconds` seconds or more, and less than `seconds + 1`. A
  /// frame is 24 ms. The content has the most frames in one repetition for which a whole number
  /// of repetitions plays for a time in this range.
  init(playingSeconds seconds: Int) {
    let millisecondsPerFrame = 24
    let lowest = (seconds * 1_000 + millisecondsPerFrame - 1) / millisecondsPerFrame
    let highest = ((seconds + 1) * 1_000 - 1) / millisecondsPerFrame
    for frames in stride(from: Self.frameCount, through: 1, by: -1) {
      let total = (lowest + frames - 1) / frames * frames
      if total <= highest {
        self.init(frames: frames, repeats: total / frames)
        return
      }
    }
    preconditionFailure("No content plays for \(seconds) seconds")
  }
}
