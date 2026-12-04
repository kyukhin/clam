import Foundation
import SourceAPI

/// The cases about reading: MS-1, MS-20 to MS-24, ID-4 and ID-5.
///
/// A case that reads knows the size of the sample track from the fixture, by the length of its
/// content, and not from the stream: whether the stream reports that size is MS-20, the rule of
/// the case of `open`, and the cases of reading hold their own rules on a stream whose size is
/// wrong.
enum ReadingCases {
  /// MS-20: `open` of every listed track reports the revision of the listing, and the size of
  /// the file: of the sample, the length of its content; of another track, the size the listing
  /// gives, when it gives one.
  static func openReportsTheSizeAndTheRevision(_ fixture: ContractFixture)
    async throws(ContractViolation)
  {
    let source = await fixture.makeSource()
    let collection = try await FindingCases.resolve(fixture.collection.locator, on: source)
    let tracks = try await Sample.listTracks(of: collection, on: source)
    let sample = try Sample.find(fixture, in: tracks)
    for track in tracks {
      let stream = try await open(track, on: source)
      let size = track.key == sample.key ? Int64(fixture.sampleContent.count) : track.byteSize
      if let size, stream.size != size {
        throw ContractViolation(
          .ms20,
          "open(_:) of \(track.key.rawValue) reports the size \(stream.size), not the \(size)"
            + " bytes of the file")
      }
      guard stream.revision == track.revision else {
        throw ContractViolation(
          .ms20,
          "open(_:) of \(track.key.rawValue) reports the revision \(stream.revision.rawValue),"
            + " not \(track.revision.rawValue) of the listing")
      }
    }
  }

  /// MS-21: the sample read from its first byte to its last, each read starting where the one
  /// before ended, gives its content; the read at the size is empty. Done twice, on two streams:
  /// with a length that ends the last read short of what it asks, and with a length longer than
  /// the file. A read may return fewer bytes than asked.
  static func readingGivesTheFile(_ fixture: ContractFixture) async throws(ContractViolation) {
    let source = await fixture.makeSource()
    let sample = try await Sample.find(in: fixture, on: source)
    let content = fixture.sampleContent
    let lengths = [content.count / 3 + 1, content.count + 1]
    for (round, length) in lengths.enumerated() {
      let stream = try await open(sample, on: source)
      let what = "stream \(round + 1) of \(sample.key.rawValue), read by \(length) bytes"
      var offset: Int64 = 0
      while true {
        let data = try await Calls.value(.ms21, "read(at: \(offset), maxLength: \(length))") {
          () async throws(SourceError) in try await stream.read(at: offset, maxLength: length)
        }
        if offset == Int64(content.count) {
          guard data.isEmpty else {
            throw ContractViolation(
              .ms21, "\(what): the read at the size \(offset) returned \(data.count) bytes")
          }
          break
        }
        if let problem = Bytes.problem(data, at: offset, of: content) {
          throw ContractViolation(.ms21, "\(what): the read at \(offset) \(problem)")
        }
        guard data.count <= length else {
          throw ContractViolation(
            .ms21, "\(what): the read at \(offset) returned \(data.count) bytes, more than asked")
        }
        offset += Int64(data.count)
      }
    }
  }

  /// MS-1, MS-23: chosen ranges of the sample (the first byte on, the last byte, the middle, and
  /// ranges that overlap them), each twice, read on one stream in an order the case fixes. First
  /// all at the same time, each in a task of its own of a task group, then one after the other in
  /// the same order. Every read gives the bytes of the file at its offset. A read at the same time
  /// as others that throws breaks MS-1; wrong bytes, or a read one after the other that throws,
  /// break MS-23.
  static func readsInAnyOrderAtTheSameTime(_ fixture: ContractFixture)
    async throws(ContractViolation)
  {
    let source = await fixture.makeSource()
    let sample = try await Sample.find(in: fixture, on: source)
    let content = fixture.sampleContent
    let reads = chosenReads(ofSize: Int64(content.count))
    let stream = try await open(sample, on: source)

    let together = await withTaskGroup(of: (Int, Result<Data, SourceError>).self) { group in
      for (index, range) in reads.enumerated() {
        group.addTask {
          let result = await Calls.result { () async throws(SourceError) in
            try await stream.read(at: range.offset, maxLength: range.length)
          }
          return (index, result)
        }
      }
      var results: [(Int, Result<Data, SourceError>)] = []
      for await result in group {
        results.append(result)
      }
      return results.sorted { $0.0 < $1.0 }.map(\.1)
    }
    for (range, result) in zip(reads, together) {
      switch result {
      case .success(let data):
        if let problem = Bytes.problem(data, at: range.offset, of: content) {
          throw ContractViolation(
            .ms23,
            "at the same time as \(reads.count - 1) other reads, \(range) \(problem)")
        }
      case .failure(let error):
        throw ContractViolation(
          .ms1, "at the same time as \(reads.count - 1) other reads, \(range) threw \(error)")
      }
    }

    for range in reads {
      let data = try await Calls.value(.ms23, "one after the other, \(range)") {
        () async throws(SourceError) in
        try await stream.read(at: range.offset, maxLength: range.length)
      }
      if let problem = Bytes.problem(data, at: range.offset, of: content) {
        throw ContractViolation(.ms23, "one after the other, \(range) \(problem)")
      }
    }
  }

  /// The reads of `readsInAnyOrderAtTheSameTime` for a file of `size` bytes: each range inside
  /// the file, each twice, in an order fixed by a seed, so a failure can be repeated.
  static func chosenReads(ofSize size: Int64) -> [ChosenRead] {
    guard size > 0 else {
      return []
    }
    let quarter = max(1, size / 4)
    let ranges: [(Int64, Int64)] = [
      (0, quarter),
      (size - 1, 1),
      (size / 2, quarter),
      (quarter / 2, quarter),
      (size / 2 - quarter / 2, quarter),
      (size - quarter, quarter),
    ]
    let inside = ranges.compactMap { offset, length -> ChosenRead? in
      guard offset >= 0, offset < size else {
        return nil
      }
      return ChosenRead(offset: offset, length: Int(min(length, size - offset)))
    }
    var generator = FixedOrder(seed: 0x00C1_A3_5EED)
    return (inside + inside).shuffled(using: &generator)
  }

  /// MS-22: a read at a negative offset, at an offset past the size, and with a length below 1
  /// throws `invalidRequest`; the read at the size is empty (MS-21).
  static func aRangeOutsideTheFile(_ fixture: ContractFixture) async throws(ContractViolation) {
    let source = await fixture.makeSource()
    let sample = try await Sample.find(in: fixture, on: source)
    let size = Int64(fixture.sampleContent.count)
    let stream = try await open(sample, on: source)
    let outside: [(Int64, Int)] = [
      (-1, 1), (.min, 1), (size + 1, 1), (.max, 1), (0, 0), (0, -1), (size, 0), (0, .min),
    ]
    for (offset, length) in outside {
      try await Calls.error(.invalidRequest, .ms22, "read(at: \(offset), maxLength: \(length))") {
        () async throws(SourceError) in try await stream.read(at: offset, maxLength: length)
      }
    }
    let atTheSize = try await Calls.value(.ms21, "read(at: \(size), maxLength: 1) at the size") {
      () async throws(SourceError) in try await stream.read(at: size, maxLength: 1)
    }
    guard atTheSize.isEmpty else {
      throw ContractViolation(
        .ms21, "read(at: \(size), maxLength: 1) at the size returned \(atTheSize.count) bytes")
    }
  }

  /// MS-24, ID-4, ID-5: the hook of the fixture replaces the bytes of the sample. Its key stays,
  /// its revision changes and no other revision does; a stream opened before throws
  /// `contentChanged`; a new `open` reports another revision than the old stream (ID-5) and the
  /// new revision of the listing, the size of the new file (both MS-20), serves the new bytes
  /// (MS-24) and is empty at that size (MS-21). Before the replace, a second `open` of the sample
  /// reports the revision of the first (MS-20), so the change of revision is the replace's.
  static func theFileIsReplaced(_ fixture: ContractFixture) async throws(ContractViolation) {
    guard let replace = fixture.replaceSampleTrack else {
      return
    }
    let source = await fixture.makeSource()
    let collection = try await FindingCases.resolve(fixture.collection.locator, on: source)
    let before = try await Sample.listTracks(of: collection, on: source)
    let sample = try Sample.find(fixture, in: before)
    let old = try await open(sample, on: source)
    let content = fixture.sampleContent
    let first = try await Calls.value(.ms21, "read(at: 0) of the stream before the replace") {
      () async throws(SourceError) in try await old.read(at: 0, maxLength: content.count)
    }
    if let problem = Bytes.problem(first, at: 0, of: content) {
      throw ContractViolation(.ms21, "before the replace, read(at: 0) \(problem)")
    }
    let again = try await open(sample, on: source)
    guard again.revision == old.revision else {
      throw ContractViolation(
        .ms20,
        "a second open(_:) of \(sample.key.rawValue) reports the revision"
          + " \(again.revision.rawValue), the first \(old.revision.rawValue)")
    }

    let replaced = await replace(source)

    let after = try await Sample.listTracks(of: collection, on: source)
    let keys = Set(before.map(\.key))
    guard Set(after.map(\.key)) == keys,
      let now = after.first(where: { $0.key == sample.key })
    else {
      throw ContractViolation(
        .id4,
        "after the bytes of \(sample.key.rawValue) were replaced, the keys are"
          + " \(after.map(\.key.rawValue)), not \(before.map(\.key.rawValue))")
    }
    guard now.revision != sample.revision else {
      throw ContractViolation(
        .id5,
        "the revision of \(sample.key.rawValue) stays \(sample.revision.rawValue) after its bytes"
          + " were replaced")
    }
    for track in before where track.key != sample.key {
      let revision = after.first { $0.key == track.key }?.revision
      guard revision == track.revision else {
        throw ContractViolation(
          .id5,
          "the revision of \(track.key.rawValue) changes from \(track.revision.rawValue) to"
            + " \(revision?.rawValue ?? "none") when only \(sample.key.rawValue) was replaced")
      }
    }

    try await Calls.error(.contentChanged, .ms24, "read(at: 0) of the stream opened before") {
      () async throws(SourceError) in try await old.read(at: 0, maxLength: content.count)
    }

    let new = try await open(now, on: source)
    guard new.revision != old.revision else {
      throw ContractViolation(
        .id5,
        "open(_:) after the replace reports the revision \(new.revision.rawValue) of the stream"
          + " opened before")
    }
    guard new.revision == now.revision else {
      throw ContractViolation(
        .ms20,
        "open(_:) after the replace reports the revision \(new.revision.rawValue), not"
          + " \(now.revision.rawValue) of the listing")
    }
    let size = Int64(replaced.count)
    guard new.size == size else {
      throw ContractViolation(
        .ms20,
        "open(_:) after the replace reports the size \(new.size), not the \(size) bytes of the"
          + " new file")
    }
    var offset: Int64 = 0
    while offset < size {
      let length = replaced.count - Int(offset)
      let data = try await Calls.value(.ms24, "read(at: \(offset)) of the stream after the replace")
      { () async throws(SourceError) in try await new.read(at: offset, maxLength: length) }
      if let problem = Bytes.problem(data, at: offset, of: replaced) {
        throw ContractViolation(
          .ms24, "read(at: \(offset)) of a stream opened after the replace \(problem)")
      }
      offset += Int64(data.count)
    }
    let atTheSize = try await Calls.value(.ms21, "read(at: \(size)) after the replace, at the size")
    { () async throws(SourceError) in try await new.read(at: size, maxLength: 1) }
    guard atTheSize.isEmpty else {
      throw ContractViolation(
        .ms21,
        "read(at: \(size), maxLength: 1) of a stream opened after the replace, at the size of the"
          + " new file, returned \(atTheSize.count) bytes")
    }
  }

  /// The stream of `track`, which the source listed (MS-20).
  static func open(_ track: MediaTrack, on source: any MediaSource)
    async throws(ContractViolation) -> any MediaStream
  {
    let ref = track.ref
    return try await Calls.value(.ms20, "open(_:) of \(track.key.rawValue)") {
      () async throws(SourceError) in try await source.open(ref)
    }
  }
}

/// A read of `ReadingCases.readsInAnyOrderAtTheSameTime`: a range inside the file.
struct ChosenRead: Hashable, Sendable, CustomStringConvertible {
  let offset: Int64
  let length: Int

  var description: String { "read(at: \(offset), maxLength: \(length))" }
}

/// What a read returned, judged against the content of the file.
enum Bytes {
  /// Why `data`, returned by a read at `offset`, is not a part of `content` starting at that
  /// offset, or nil when it is: at least one byte, none past the end, each the byte of the file.
  /// Holds for a read whose range is inside the file; the read at the size is judged apart.
  static func problem(_ data: Data, at offset: Int64, of content: Data) -> String? {
    let size = Int64(content.count)
    guard !data.isEmpty else {
      return "returned no bytes, before the size \(size)"
    }
    guard offset + Int64(data.count) <= size else {
      return "returned \(data.count) bytes, past the size \(size)"
    }
    let start = content.startIndex + Int(offset)
    guard data.elementsEqual(content[start..<start + data.count]) else {
      return "returned \(data.count) bytes that are not the bytes of the file there"
    }
    return nil
  }
}

/// A generator of a fixed sequence (SplitMix64), so that an order the suite chooses is the same in
/// every run.
struct FixedOrder: RandomNumberGenerator {
  private var state: UInt64

  init(seed: UInt64) {
    state = seed
  }

  mutating func next() -> UInt64 {
    state &+= 0x9E37_79B9_7F4A_7C15
    var value = state
    value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
    value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
    return value ^ (value >> 31)
  }
}
