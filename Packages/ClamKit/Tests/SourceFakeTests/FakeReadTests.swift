import Foundation
import SourceAPI
import Testing

@testable import SourceFake

/// The reads of a `FakeSource`: computed from the test sound, the byte at offset `o` of a track of
/// `n` frames being byte `o mod (n × 192)` of it, never more than asked or than the cap, and the
/// ranges outside the file refused. Spec E-02, "The fake source", C5; `CONTRACTS.md`, MS-1,
/// MS-21 to MS-23.
@Suite struct FakeReadTests {
  static let twelveHours = TrackRef(rawValue: "twelve-hours/twelve-hours")
  static let soundCheck = TrackRef(rawValue: "sound-check/scale")

  // MARK: - The 12-hour track

  @Test func theTwelveHourTrackIs345600000Bytes() async throws {
    let stream = try await Self.standard().open(Self.twelveHours)
    #expect(stream.size == 345_600_000)
  }

  @Test func aReadAtTheFirstByteOfTheTwelveHourTrackIsTheStartOfTheTestSound() async throws {
    let stream = try await Self.standard().open(Self.twelveHours)
    let bytes = try await stream.read(at: 0, maxLength: 4_096)
    #expect(bytes == Self.expected(at: 0, count: 4_096, period: 240_000))
    #expect(try bytes == TestSound.bytes().prefix(4_096))
  }

  /// A range from 100 bytes before the end of the 720th repetition to 100 bytes after it.
  @Test func aReadAcrossTheJointOfTwoRepetitionsWrapsToTheStartOfTheTestSound() async throws {
    let stream = try await Self.standard().open(Self.twelveHours)
    let joint: Int64 = 720 * 240_000

    let bytes = try await stream.read(at: joint - 100, maxLength: 200)

    let sound = try TestSound.bytes()
    #expect(bytes.count == 200)
    #expect(bytes == sound.suffix(100) + sound.prefix(100))
    #expect(bytes == Self.expected(at: joint - 100, count: 200, period: 240_000))
  }

  @Test func aReadAtTheLastByteOfTheTwelveHourTrackIsTheLastByteOfTheTestSound() async throws {
    let stream = try await Self.standard().open(Self.twelveHours)

    let last = try await stream.read(at: 345_600_000 - 1, maxLength: 16)
    let tail = try await stream.read(at: 345_600_000 - 300, maxLength: 1_000)

    let sound = try TestSound.bytes()
    #expect(last == sound.suffix(1))
    #expect(tail == sound.suffix(300))
  }

  @Test func aReadAtTheSizeIsEmpty() async throws {
    let source = Self.standard()
    for ref in [Self.twelveHours, Self.soundCheck] {
      let stream = try await source.open(ref)
      #expect(try await stream.read(at: stream.size, maxLength: 1).isEmpty)
      #expect(try await stream.read(at: stream.size, maxLength: 1_000_000).isEmpty)
    }
  }

  /// Offsets spread over the whole 12-hour track, the joints and the middles of repetitions
  /// included.
  @Test(arguments: [
    Int64(1), 191, 192, 239_999, 240_000, 240_001, 1_000_000, 123_456_789, 172_799_999,
    345_359_999, 345_360_000, 345_599_000,
  ])
  func aReadAtAnyOffsetIsTheTestSoundAtThatOffsetModulo240000(offset: Int64) async throws {
    let stream = try await Self.standard().open(Self.twelveHours)
    let bytes = try await stream.read(at: offset, maxLength: 500)
    let count = Int(min(500, 345_600_000 - offset))
    #expect(bytes == Self.expected(at: offset, count: count, period: 240_000))
  }

  // MARK: - Lengths

  @Test func aReadReturnsWhatIsAskedWhenTheFileHasIt() async throws {
    let stream = try await Self.standard().open(Self.soundCheck)
    for length in [1, 2, 191, 192, 193, 65_536] {
      let bytes = try await stream.read(at: 1_000, maxLength: length)
      #expect(bytes == Self.expected(at: 1_000, count: length, period: 240_000))
    }
  }

  @Test func aReadNeverPassesTheEndOfTheFile() async throws {
    let stream = try await Self.standard().open(Self.soundCheck)
    let bytes = try await stream.read(at: 239_990, maxLength: 100)
    #expect(try bytes == TestSound.bytes().suffix(10))
  }

  /// MS-21 lets a source return fewer bytes than asked; the fake returns at most 1 MiB, so a read
  /// of the 12-hour track allocates no more than that.
  @Test func aReadOfMoreThanTheCapReturnsTheCap() async throws {
    let stream = try await Self.standard().open(Self.twelveHours)

    let bytes = try await stream.read(at: 239_000, maxLength: Int.max)

    #expect(FakeSource.maximumReadLength == 1_048_576)
    #expect(bytes.count == FakeSource.maximumReadLength)
    #expect(bytes == Self.expected(at: 239_000, count: bytes.count, period: 240_000))
  }

  @Test func readingTheSoundCheckFromTheFirstByteToTheLastGivesTheTestSound() async throws {
    let stream = try await Self.standard().open(Self.soundCheck)
    var file = Data()
    while true {
      let bytes = try await stream.read(at: Int64(file.count), maxLength: 50_000)
      if bytes.isEmpty { break }
      file += bytes
    }
    #expect(try file == TestSound.bytes())
  }

  /// A track of 7 frames played 3 times: 4,032 bytes, the first 1,344 of the test sound three
  /// times over.
  @Test func aShortTrackRepeatsItsOwnFramesAndNotTheWholeSound() async throws {
    let source = FakeSourceTests.source(
      FakeCatalog(books: [
        FakeSourceTests.book(
          "b", "Book",
          tracks: [
            FakeSourceTests.track("t", "T", content: FakeCatalog.Content(frames: 7, repeats: 3))
          ])
      ]))
    let stream = try await source.open(TrackRef(rawValue: "b/t"))

    let bytes = try await stream.read(at: 0, maxLength: 10_000)

    let prefix = try TestSound.bytes().prefix(1_344)
    #expect(stream.size == 4_032)
    #expect(bytes == prefix + prefix + prefix)
    for offset: Int64 in [100, 1_444, 2_000, 3_000, 4_031] {
      let count = Int(min(1_000, 4_032 - offset))
      let part = try await stream.read(at: offset, maxLength: 1_000)
      #expect(part == Self.expected(at: offset, count: count, period: 1_344), "offset \(offset)")
    }
  }

  // MARK: - Ranges outside the file

  @Test(
    arguments: [
      (Int64(-1), 1), (Int64.min, 1), (240_001, 1), (Int64.max, 1), (0, 0), (0, -1),
      (240_000, 0), (100, Int.min),
    ] as [(Int64, Int)])
  func aRangeOutsideTheFileIsAnInvalidRequest(offset: Int64, maxLength: Int) async throws {
    let stream = try await Self.standard().open(Self.soundCheck)
    await #expect(throws: SourceError.invalidRequest) {
      try await stream.read(at: offset, maxLength: maxLength)
    }
  }

  // MARK: - The test sound is missing

  @Test func aReadWithoutTheTestSoundFailsAndOpenStillAnswers() async throws {
    let source = FakeSource(id: SourceID(rawValue: "fake"), catalog: .standard, sound: nil)
    let stream = try await source.open(Self.soundCheck)
    #expect(stream.size == 240_000)
    await #expect(throws: SourceError.failed(code: "test-sound-missing")) {
      try await stream.read(at: 0, maxLength: 16)
    }
  }

  @Test func aReadOfMoreFramesThanTheSoundHoldsFails() async throws {
    let source = FakeSource(
      id: SourceID(rawValue: "fake"), catalog: .standard, sound: Data(count: 239_999))
    let stream = try await source.open(Self.soundCheck)
    await #expect(throws: SourceError.failed(code: "test-sound-missing")) {
      try await stream.read(at: 0, maxLength: 16)
    }
  }

  /// The source reads from wherever its bytes begin, also from a slice of a larger buffer.
  @Test func aSoundThatIsASliceIsReadFromItsOwnStart() async throws {
    let sound = try TestSound.bytes()
    let padded = Data(repeating: 0xAA, count: 1_000) + sound
    let slice = padded[1_000...]
    let source = FakeSource(id: SourceID(rawValue: "fake"), catalog: .standard, sound: slice)
    let stream = try await source.open(Self.twelveHours)

    let bytes = try await stream.read(at: 239_900, maxLength: 200)

    #expect(bytes == sound.suffix(100) + sound.prefix(100))
  }

  // MARK: - At the same time

  /// Reads at chosen offsets, from many tasks at once, each give the bytes of its own range
  /// (MS-1, MS-23).
  @Test func readsAtTheSameTimeEachGiveTheirOwnBytes() async throws {
    let source = Self.standard()
    let stream = try await source.open(Self.twelveHours)
    let offsets: [Int64] = (0..<64).map { Int64($0) * 5_399_993 }

    let results = try await withThrowingTaskGroup(of: (Int64, Data).self) { group in
      for offset in offsets {
        group.addTask { (offset, try await stream.read(at: offset, maxLength: 3_000)) }
      }
      var results: [Int64: Data] = [:]
      for try await (offset, bytes) in group {
        results[offset] = bytes
      }
      return results
    }

    #expect(results.count == offsets.count)
    for offset in offsets {
      #expect(results[offset] == Self.expected(at: offset, count: 3_000, period: 240_000))
    }
  }

  // MARK: - Helpers

  static func standard() -> FakeSource {
    FakeSource(id: SourceID(rawValue: "fake"), catalog: .standard)
  }

  /// The bytes the spec names, byte by byte: byte `(offset + i) mod period` of the test sound.
  static func expected(at offset: Int64, count: Int, period: Int64) -> Data {
    guard let sound = try? [UInt8](TestSound.bytes()) else {
      return Data()
    }
    return Data((0..<Int64(count)).map { sound[Int((offset + $0) % period)] })
  }
}
