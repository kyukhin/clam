import Foundation

/// What a fake source holds, as a value: books in order, and for each book its tracks in order.
/// A test makes any catalog it needs, a book without a track included; the app target hands the
/// fake source `standard`. Spec E-02, "The fake source".
///
/// Every identifier is made of ASCII lower-case letters, digits and `-`, and is not empty. No two
/// books share an identifier, no two tracks of one book share one, and every track has a title
/// (MS-19). A catalog that breaks this is a mistake of the code that makes it and stops the
/// process.
public struct FakeCatalog: Hashable, Sendable {
  /// The books, in the order `FakeSource.collections()` lists them (MS-14).
  public let books: [Book]

  public init(books: [Book]) {
    if let problem = Self.problem(in: books) {
      preconditionFailure("Not a fake catalog: \(problem)")
    }
    self.books = books
  }

  /// A book: a collection of the fake source.
  public struct Book: Hashable, Sendable {
    /// What the key and the ref of the book are made of (ID-3); `fake://<id>` is its locator.
    public let id: String
    /// The title, passed on unchanged (MS-5).
    public let title: String
    /// The tracks, in the order `FakeSource.tracks(in:)` lists them (MS-17).
    public let tracks: [Track]

    public init(id: String, title: String, tracks: [Track]) {
      self.id = id
      self.title = title
      self.tracks = tracks
    }
  }

  /// A track of a book.
  public struct Track: Hashable, Sendable {
    /// What the key and the ref of the track are made of, with the identifier of its book (ID-3).
    public let id: String
    /// The title, not empty (MS-19).
    public let title: String
    /// The file name the storage would tell, or nil.
    public let fileName: String?
    /// The MIME type the storage would tell, or nil.
    public let mimeType: String?
    /// The bytes of the track.
    public let content: Content

    public init(id: String, title: String, fileName: String?, mimeType: String?, content: Content) {
      self.id = id
      self.title = title
      self.fileName = fileName
      self.mimeType = mimeType
      self.content = content
    }
  }

  /// The bytes of a track: the first `frames` frames of the test sound, played `repeats` times
  /// one after the other. Every frame of the test sound decodes without the one before it, so any
  /// such content is an MP3 file. Spec E-02, "The test sound" and "The fake source".
  public struct Content: Hashable, Sendable {
    /// The bytes of a frame of the test sound.
    public static let frameSize = 192
    /// The frames of the test sound.
    public static let frameCount = 1_250
    /// The playing time of a frame: 1,152 samples at 48 kHz.
    public static let frameDuration = Duration.milliseconds(24)

    /// How many frames from the start of the test sound, 1 to `frameCount`.
    public let frames: Int
    /// How many times the frames are played, 1 or more.
    public let repeats: Int

    /// A content that breaks the ranges of `frames` and `repeats`, or whose size does not fit in
    /// an `Int64`, is a mistake of the code that makes it and stops the process.
    public init(frames: Int, repeats: Int = 1) {
      if let problem = Self.problem(frames: frames, repeats: repeats) {
        preconditionFailure("Not a fake content: \(problem)")
      }
      self.frames = frames
      self.repeats = repeats
    }

    /// The bytes of one repetition: the first `period` bytes of the test sound.
    var period: Int64 { Int64(frames) * Int64(Self.frameSize) }

    /// The size of the track in bytes.
    public var byteSize: Int64 { period * Int64(repeats) }

    /// The playing time of the track.
    public var duration: Duration { Self.frameDuration * frames * repeats }

    /// Why `frames` and `repeats` make no content, or nil when they make one.
    static func problem(frames: Int, repeats: Int) -> String? {
      guard (1...frameCount).contains(frames) else {
        return "\(frames) frames, which is not 1 to \(frameCount)"
      }
      guard repeats >= 1 else {
        return "\(repeats) repeats, which is less than 1"
      }
      guard Int64(repeats) <= Int64.max / (Int64(frames) * Int64(frameSize)) else {
        return "\(repeats) repeats of \(frames) frames, whose size does not fit in an Int64"
      }
      return nil
    }
  }
}

extension FakeCatalog {
  /// The catalog of the app, "Sound check" first: the sound check screen plays the first track of
  /// the first collection, and the car probe lists "Sound check" before "Twelve hours" (spec E-02,
  /// "The fake source"; spec E-09, C9 step 4). The 12 test books of spec E-07 come after these
  /// two, so the catalog has 14 books. Later epics add books by their own specs.
  public static let standard = FakeCatalog(
    books: [
      Book(
        id: "sound-check", title: "Sound check",
        tracks: [
          Track(
            id: "scale", title: "Rising scale", fileName: "scale.mp3", mimeType: "audio/mpeg",
            content: Content(frames: Content.frameCount))
        ]),
      Book(
        id: "twelve-hours", title: "Twelve hours",
        tracks: [
          Track(
            id: "twelve-hours", title: "Twelve hours in one file", fileName: "twelve-hours.mp3",
            mimeType: "audio/mpeg", content: Content(frames: Content.frameCount, repeats: 1_440))
        ]),
    ] + testBooks)

  /// The book with this identifier, or nil.
  func book(_ id: String) -> Book? {
    books.first { $0.id == id }
  }

  /// The track `trackID` of the book `bookID`, or nil.
  func track(_ trackID: String, in bookID: String) -> Track? {
    book(bookID)?.tracks.first { $0.id == trackID }
  }

  /// This catalog with `content` in the track `trackID` of the book `bookID`, everything else
  /// kept, or nil when there is no such track. For the controls of `FakeSource`.
  func replacingContent(of trackID: String, in bookID: String, with content: Content)
    -> FakeCatalog?
  {
    guard track(trackID, in: bookID) != nil else {
      return nil
    }
    return changingBook(bookID) { book in
      Book(
        id: book.id, title: book.title,
        tracks: book.tracks.map { track in
          guard track.id == trackID else {
            return track
          }
          return Track(
            id: track.id, title: track.title, fileName: track.fileName, mimeType: track.mimeType,
            content: content)
        })
    }
  }

  /// This catalog without the track `trackID` of the book `bookID`, or nil when there is no such
  /// track. For the controls of `FakeSource`.
  func removingTrack(_ trackID: String, from bookID: String) -> FakeCatalog? {
    guard track(trackID, in: bookID) != nil else {
      return nil
    }
    return changingBook(bookID) { book in
      Book(id: book.id, title: book.title, tracks: book.tracks.filter { $0.id != trackID })
    }
  }

  /// This catalog without the book `bookID`, or nil when there is no such book. For the controls
  /// of `FakeSource`.
  func removingBook(_ bookID: String) -> FakeCatalog? {
    guard book(bookID) != nil else {
      return nil
    }
    return FakeCatalog(books: books.filter { $0.id != bookID })
  }

  private func changingBook(_ bookID: String, _ change: (Book) -> Book) -> FakeCatalog {
    FakeCatalog(books: books.map { $0.id == bookID ? change($0) : $0 })
  }

  /// Why `books` make no catalog, or nil when they make one.
  static func problem(in books: [Book]) -> String? {
    var bookIDs = Set<String>()
    for book in books {
      guard isIdentifier(book.id) else {
        return "the book identifier \"\(book.id)\" is not lower-case letters, digits and -"
      }
      guard bookIDs.insert(book.id).inserted else {
        return "two books have the identifier \"\(book.id)\""
      }
      var trackIDs = Set<String>()
      for track in book.tracks {
        guard isIdentifier(track.id) else {
          return "the track identifier \"\(track.id)\" of the book \"\(book.id)\" is not"
            + " lower-case letters, digits and -"
        }
        guard trackIDs.insert(track.id).inserted else {
          return "two tracks of the book \"\(book.id)\" have the identifier \"\(track.id)\""
        }
        guard !track.title.isEmpty else {
          return "the track \"\(track.id)\" of the book \"\(book.id)\" has no title"
        }
      }
    }
    return nil
  }

  /// True when `text` is not empty and holds only ASCII lower-case letters, digits and `-`.
  static func isIdentifier(_ text: String) -> Bool {
    !text.isEmpty
      && text.utf8.allSatisfy { byte in
        (UInt8(ascii: "a")...UInt8(ascii: "z")).contains(byte)
          || (UInt8(ascii: "0")...UInt8(ascii: "9")).contains(byte) || byte == UInt8(ascii: "-")
      }
  }
}
