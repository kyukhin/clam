import Foundation
import SourceAPI

/// The cases about the state and about finding collections and tracks: MS-7, MS-12 to MS-14,
/// MS-16, MS-17, MS-19 and MS-20.
enum FindingCases {
  /// MS-7: every call of `states()` returns a new stream that yields the current state at once.
  /// The fixture makes a source that is `ready`, so that is the state. Two streams are asked for
  /// before either is read, and a third after both were read.
  static func everyCallerGetsTheCurrentState(_ fixture: ContractFixture)
    async throws(ContractViolation)
  {
    let source = await fixture.makeSource()
    let first = source.states()
    let second = source.states()
    try await expectReady(first, "the first stream of states()")
    try await expectReady(second, "the second stream of states(), asked for with the first")
    try await expectReady(source.states(), "a third stream of states(), asked for after two")
  }

  private static func expectReady(_ stream: AsyncStream<SourceState>, _ what: String)
    async throws(ContractViolation)
  {
    let limit = MediaSourceContract.atOnce
    guard let state = await Calls.firstState(of: stream, within: limit) else {
      throw ContractViolation(.ms7, "\(what) yielded no state within \(limit)")
    }
    guard state == .ready else {
      throw ContractViolation(.ms7, "\(what) yielded \(state) first, from a source that is ready")
    }
  }

  /// MS-12, MS-13, ID-1: the locator resolves to the expected collection, to the same key at
  /// every call, and `collection(_:)` gives the same collection for its ref, and again for the
  /// ref it returns.
  static func theLocatorResolves(_ fixture: ContractFixture) async throws(ContractViolation) {
    let source = await fixture.makeSource()
    let expected = fixture.collection
    let first = try await resolve(expected.locator, on: source)
    guard first.title == expected.title else {
      throw ContractViolation(
        .ms12,
        "\(expected.locator) resolves to the title \"\(first.title)\", not \"\(expected.title)\"")
    }
    let second = try await resolve(expected.locator, on: source)
    guard second.key == first.key else {
      throw ContractViolation(
        .id1,
        "\(expected.locator) resolves to the key \(first.key.rawValue) and then to"
          + " \(second.key.rawValue)")
    }
    var ref = first.ref
    for round in ["its ref", "the ref that collection(_:) returned"] {
      let found = try await Calls.value(.ms13, "collection(_:) with \(round)") {
        () async throws(SourceError) in try await source.collection(ref)
      }
      guard found.key == first.key, found.title == expected.title else {
        throw ContractViolation(
          .ms13,
          "collection(_:) with \(round) returns \(found.key.rawValue), \"\(found.title)\","
            + " not \(first.key.rawValue), \"\(expected.title)\"")
      }
      ref = found.ref
    }
  }

  /// MS-12: a text that is no locator is `unsupportedLocator`, and a locator with nothing behind
  /// it is `notFound`.
  static func locatorsWithNothingBehindThem(_ fixture: ContractFixture)
    async throws(ContractViolation)
  {
    let source = await fixture.makeSource()
    let text = fixture.notALocator
    try await Calls.error(.unsupportedLocator, .ms12, "collection(at:) with \"\(text)\"") {
      () async throws(SourceError) in try await source.collection(at: text)
    }
    let locator = fixture.missingLocator
    try await Calls.error(.notFound, .ms12, "collection(at:) with \(locator)") {
      () async throws(SourceError) in try await source.collection(at: locator)
    }
  }

  /// MS-14: a source that lists its collections lists the collection of the locator, each
  /// collection once; a source that does not throws `invalidRequest`.
  static func collectionsFollowTheCapability(_ fixture: ContractFixture)
    async throws(ContractViolation)
  {
    let source = await fixture.makeSource()
    guard source.capabilities.listsCollections else {
      try await Calls.error(.invalidRequest, .ms14, "collections() without the capability") {
        () async throws(SourceError) in try await source.collections()
      }
      return
    }
    let listed = try await Calls.value(.ms14, "collections() with the capability") {
      () async throws(SourceError) in try await source.collections()
    }
    var seen = Set<CollectionKey>()
    for collection in listed where !seen.insert(collection.key).inserted {
      throw ContractViolation(.ms14, "collections() lists \(collection.key.rawValue) twice")
    }
    let sample = try await resolve(fixture.collection.locator, on: source)
    guard seen.contains(sample.key) else {
      throw ContractViolation(
        .ms14,
        "collections() lists \(listed.map(\.key.rawValue)), without \(sample.key.rawValue) of"
          + " \(fixture.collection.locator)")
    }
  }

  /// MS-16, MS-17, MS-19: the tracks behind the locator are the expected ones, all of them, in
  /// the expected order, each with a title.
  static func theTracksAreTheExpectedOnes(_ fixture: ContractFixture)
    async throws(ContractViolation)
  {
    let source = await fixture.makeSource()
    let expected = fixture.collection.tracks
    let collection = try await resolve(fixture.collection.locator, on: source)
    let tracks = try await Calls.value(.ms16, "tracks(in:) of \(fixture.collection.locator)") {
      () async throws(SourceError) in try await source.tracks(in: collection.ref)
    }
    let listed = tracks.expected
    if let untitled = listed.firstIndex(where: { $0.title.isEmpty }) {
      throw ContractViolation(.ms19, "track \(untitled + 1) of \(listed.count) has no title")
    }
    if listed == expected {
      return
    }
    guard listed.count == expected.count else {
      throw ContractViolation(
        .ms16, "tracks(in:) lists \(listed.count) tracks, not \(expected.count): \(listed)")
    }
    if listed.sorted(by: Self.order) == expected.sorted(by: Self.order) {
      throw ContractViolation(
        .ms17, "tracks(in:) lists the expected tracks in another order: \(listed)")
    }
    let files = listed.map { [$0.fileName, $0.byteSize.map(String.init)] }
    let expectedFiles = expected.map { [$0.fileName, $0.byteSize.map(String.init)] }
    if files == expectedFiles {
      throw ContractViolation(
        .ms19, "tracks(in:) lists the expected files with other titles: \(listed)")
    }
    throw ContractViolation(
      .ms16, "tracks(in:) lists other tracks than the expected ones: \(listed)")
  }

  /// MS-16, MS-20: the tracks of a collection that is gone are `notFound`, and so is the opening
  /// of a track that is gone.
  static func aCollectionAndATrackThatAreGone(_ fixture: ContractFixture)
    async throws(ContractViolation)
  {
    let source = await fixture.makeSource()
    let collection = fixture.missingCollection
    try await Calls.error(.notFound, .ms16, "tracks(in:) of a collection that is gone") {
      () async throws(SourceError) in try await source.tracks(in: collection)
    }
    let track = fixture.missingTrack
    try await Calls.error(.notFound, .ms20, "open(_:) of a track that is gone") {
      () async throws(SourceError) in try await source.open(track)
    }
  }

  /// MS-16: a collection without audio has an empty list.
  static func aCollectionWithoutAudio(_ fixture: ContractFixture) async throws(ContractViolation) {
    guard let locator = fixture.emptyCollectionLocator else {
      return
    }
    let source = await fixture.makeSource()
    let collection = try await resolve(locator, on: source)
    let tracks = try await Calls.value(.ms16, "tracks(in:) of \(locator)") {
      () async throws(SourceError) in try await source.tracks(in: collection.ref)
    }
    guard tracks.isEmpty else {
      throw ContractViolation(
        .ms16, "tracks(in:) of \(locator), which has no audio, lists \(tracks.expected)")
    }
  }

  /// The collection behind `locator`, which the fixture says is there (MS-12).
  static func resolve(_ locator: String, on source: any MediaSource)
    async throws(ContractViolation) -> MediaCollection
  {
    try await Calls.value(.ms12, "collection(at:) with \(locator)") {
      () async throws(SourceError) in try await source.collection(at: locator)
    }
  }

  /// Some total order of expected tracks, to compare two lists as sets.
  private static func order(_ left: ExpectedTrack, _ right: ExpectedTrack) -> Bool {
    (left.title, left.fileName ?? "", left.byteSize ?? -1)
      < (right.title, right.fileName ?? "", right.byteSize ?? -1)
  }
}
