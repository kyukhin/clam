import Foundation
import SourceAPI

/// The cases about identity: ID-1, ID-2 and ID-6 (ADR-0004).
enum IdentityCases {
  /// ID-1, ID-2: every key starts with the kind of storage and a colon, the keys of the collection
  /// and of its tracks differ in every listing, and a second listing and a second instance give
  /// each item the key it had.
  static func keysAreUniqueAndLasting(_ fixture: ContractFixture) async throws(ContractViolation) {
    let first = await fixture.makeSource()
    let locator = fixture.collection.locator
    let collection = try await FindingCases.resolve(locator, on: first)
    let tracks = try await listTracks(of: collection, on: first)
    let prefix = fixture.storageKind + ":"
    let keys = [collection.key.rawValue] + tracks.map(\.key.rawValue)
    if let foreign = keys.first(where: { !$0.hasPrefix(prefix) }) {
      throw ContractViolation(.id2, "the key \(foreign) does not start with \(prefix)")
    }
    try expectUniqueKeys(collection, tracks, "the first listing")

    let again = try await listTracks(of: collection, on: first)
    try expectUniqueKeys(collection, again, "a second listing")
    try expectSameKeys(again, as: tracks, "a second listing")

    let second = await fixture.makeSource()
    let collectionAgain = try await FindingCases.resolve(locator, on: second)
    guard collectionAgain.key == collection.key else {
      throw ContractViolation(
        .id1,
        "a second instance resolves \(locator) to the key \(collectionAgain.key.rawValue), not"
          + " \(collection.key.rawValue)")
    }
    let tracksAgain = try await listTracks(of: collectionAgain, on: second)
    try expectUniqueKeys(collectionAgain, tracksAgain, "the listing of a second instance")
    try expectSameKeys(tracksAgain, as: tracks, "a second instance")
  }

  /// ID-6: a second instance accepts the collection ref and the track refs of the first: it finds
  /// the same collection, lists its tracks and opens each of them.
  static func aSecondInstanceAcceptsTheRefs(_ fixture: ContractFixture)
    async throws(ContractViolation)
  {
    let first = await fixture.makeSource()
    let collection = try await FindingCases.resolve(fixture.collection.locator, on: first)
    let tracks = try await listTracks(of: collection, on: first)
    try expectUniqueKeys(collection, tracks, "the listing of the first instance")

    let second = await fixture.makeSource()
    let ref = collection.ref
    let found = try await Calls.value(
      .id6, "collection(_:) of a second instance with the ref of the first"
    ) { () async throws(SourceError) in try await second.collection(ref) }
    guard found.key == collection.key else {
      throw ContractViolation(
        .id6,
        "a second instance finds \(found.key.rawValue) by the ref of \(collection.key.rawValue)")
    }
    let listed = try await Calls.value(
      .id6, "tracks(in:) of a second instance with the ref of the first"
    ) { () async throws(SourceError) in try await second.tracks(in: ref) }
    try expectUniqueKeys(found, listed, "the listing of a second instance by the ref of the first")
    guard listed.expected == tracks.expected else {
      throw ContractViolation(
        .id6,
        "a second instance lists \(listed.expected) by the ref of the first, which lists"
          + " \(tracks.expected)")
    }
    for track in tracks {
      let trackRef = track.ref
      _ = try await Calls.value(
        .id6, "open(_:) of a second instance with the ref of \(track.key.rawValue) of the first"
      ) { () async throws(SourceError) in try await second.open(trackRef) }
    }
  }

  /// The tracks of `collection`, which the fixture says are there (MS-16).
  private static func listTracks(of collection: MediaCollection, on source: any MediaSource)
    async throws(ContractViolation) -> [MediaTrack]
  {
    try await Calls.value(.ms16, "tracks(in:) of \(collection.key.rawValue)") {
      () async throws(SourceError) in try await source.tracks(in: collection.ref)
    }
  }

  /// ID-2: in one listing, the collection and each of its tracks have a key of their own. Checked
  /// on every listing a case reads, before a listing is compared as a set.
  private static func expectUniqueKeys(
    _ collection: MediaCollection, _ tracks: [MediaTrack], _ what: String
  ) throws(ContractViolation) {
    var seen = Set([collection.key.rawValue])
    for key in tracks.map(\.key.rawValue) where !seen.insert(key).inserted {
      throw ContractViolation(
        .id2, "in \(what), two items of \(collection.key.rawValue) have the key \(key)")
    }
  }

  /// ID-1: `listed` gives every track the key it has in `tracks`. A track is known by what is
  /// expected of it, so a key that moves to another track is found too.
  private static func expectSameKeys(
    _ listed: [MediaTrack], as tracks: [MediaTrack], _ what: String
  ) throws(ContractViolation) {
    let before = Set(tracks.map { KeyedTrack(key: $0.key, track: ExpectedTrack($0)) })
    let after = Set(listed.map { KeyedTrack(key: $0.key, track: ExpectedTrack($0)) })
    guard after == before else {
      let lost = before.subtracting(after).map(\.description).sorted()
      let new = after.subtracting(before).map(\.description).sorted()
      throw ContractViolation(
        .id1, "\(what) gives the keys \(new) where the first listing gave \(lost)")
    }
  }

  private struct KeyedTrack: Hashable, CustomStringConvertible {
    let key: TrackKey
    let track: ExpectedTrack

    var description: String { "\(key.rawValue) for \(track)" }
  }
}
