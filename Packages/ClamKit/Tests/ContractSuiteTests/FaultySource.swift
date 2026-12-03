import ContractSuite
import Foundation
import SourceAPI
import SourceFake

/// One rule broken on purpose: the answer of a `FaultySource` that differs from the answer of the
/// fake source under it. Each fault changes one answer, of the rule of one case, and nothing
/// else (spec E-02, C3).
enum Fault: String, CaseIterable, Sendable, CustomStringConvertible {
  /// MS-7: every caller of `states()` gets the one stream made with the source, so a second
  /// caller gets nothing at once.
  case oneStreamOfStatesForEveryCaller
  /// MS-12: the locator resolves to another title.
  case anotherTitleByLocator
  /// ID-1: the locator resolves to another key from the second call of an instance on, as a key
  /// made from a count of calls would.
  case anotherKeyFromTheSecondCall
  /// MS-13: `collection(_:)` returns an old title.
  case anOldTitleByRef
  /// MS-12: a locator with nothing behind it is `unsupportedLocator`.
  case aMissingLocatorIsUnsupported
  /// MS-14: the source says it lists its collections and throws `invalidRequest`.
  case noListingWithTheCapability
  /// MS-14: the source says it does not list its collections and lists them.
  case aListingWithoutTheCapability
  /// MS-14: the listing holds the first collection twice.
  case theFirstCollectionListedTwice
  /// MS-17: the tracks in the reverse of the order of the storage.
  case theTracksReversed
  /// MS-16: the listing leaves out the last track.
  case theLastTrackLeftOut
  /// MS-19: every track without a title.
  case tracksWithoutTitles
  /// ID-1: track keys that carry the instance, as a key made from a session would.
  case trackKeysOfTheInstance
  /// ID-2: track keys without the kind of storage.
  case trackKeysWithoutTheKind
  /// ID-2: the second listing of an instance repeats the key of its first track.
  case aKeyRepeatedInTheSecondListing
  /// ID-6: refs that only the instance that gave them accepts.
  case refsOfTheInstance
  /// ID-2: a listing by the ref of another instance repeats the key of its first track.
  case aKeyRepeatedByTheRefOfAnotherInstance
  /// MS-16: the tracks of a collection that is gone are an empty list.
  case aGoneCollectionIsEmpty
  /// MS-20: a track that is gone is a general failure when opened.
  case aGoneTrackFails
  /// MS-16: a collection without audio is `notFound`.
  case anEmptyCollectionIsGone

  /// The name of the case that has to find the fault.
  var brokenCase: String {
    switch self {
    case .oneStreamOfStatesForEveryCaller:
      "Every caller of `states()` gets the current state at once"
    case .anotherTitleByLocator, .anotherKeyFromTheSecondCall, .anOldTitleByRef:
      "The locator resolves to the same key every time, and `collection(_:)` accepts its ref"
    case .aMissingLocatorIsUnsupported:
      "A text that is no locator; a locator with nothing behind it"
    case .noListingWithTheCapability, .aListingWithoutTheCapability,
      .theFirstCollectionListedTwice:
      "`collections()` follows the capability"
    case .theTracksReversed, .theLastTrackLeftOut, .tracksWithoutTitles:
      "The tracks are the expected ones, complete, in the order of the storage, with titles"
    case .trackKeysOfTheInstance, .trackKeysWithoutTheKind, .aKeyRepeatedInTheSecondListing:
      "Keys are unique, and equal in a second listing and in a second instance"
    case .refsOfTheInstance, .aKeyRepeatedByTheRefOfAnotherInstance:
      "A second instance accepts the refs of the first"
    case .aGoneCollectionIsEmpty, .aGoneTrackFails:
      "A collection and a track that are gone"
    case .anEmptyCollectionIsGone:
      "A collection without audio (optional)"
    }
  }

  /// The rule the fault breaks, which the violation has to name.
  var rule: ContractRule {
    switch self {
    case .oneStreamOfStatesForEveryCaller: .ms7
    case .anotherTitleByLocator: .ms12
    case .anotherKeyFromTheSecondCall: .id1
    case .anOldTitleByRef: .ms13
    case .aMissingLocatorIsUnsupported: .ms12
    case .noListingWithTheCapability, .aListingWithoutTheCapability,
      .theFirstCollectionListedTwice:
      .ms14
    case .theTracksReversed: .ms17
    case .theLastTrackLeftOut: .ms16
    case .tracksWithoutTitles: .ms19
    case .trackKeysOfTheInstance: .id1
    case .trackKeysWithoutTheKind: .id2
    case .aKeyRepeatedInTheSecondListing: .id2
    case .refsOfTheInstance: .id6
    case .aKeyRepeatedByTheRefOfAnotherInstance: .id2
    case .aGoneCollectionIsEmpty: .ms16
    case .aGoneTrackFails: .ms20
    case .anEmptyCollectionIsGone: .ms16
    }
  }

  var description: String { rawValue }
}

/// A `FakeSource` behind one fault: every call goes to the fake source, and the answer of the
/// fault differs. Without a fault it changes nothing, which the control test shows.
struct FaultySource: MediaSource {
  let inner: FakeSource
  let fault: Fault?
  /// What tells this instance from another over the same catalog.
  let instance = UUID().uuidString
  /// The one stream of `oneStreamOfStatesForEveryCaller`.
  let sharedStates: AsyncStream<SourceState>
  /// The calls of `collection(at:)` that found a collection, for `anotherKeyFromTheSecondCall`.
  let resolutions = Counter()
  /// The calls of `tracks(in:)` that listed a collection, for `aKeyRepeatedInTheSecondListing`.
  let listings = Counter()

  init(inner: FakeSource, fault: Fault?) {
    self.inner = inner
    self.fault = fault
    sharedStates = inner.states()
  }

  var id: SourceID { inner.id }

  var capabilities: SourceCapabilities {
    fault == .aListingWithoutTheCapability
      ? SourceCapabilities(listsCollections: false) : inner.capabilities
  }

  func states() -> AsyncStream<SourceState> {
    fault == .oneStreamOfStatesForEveryCaller ? sharedStates : inner.states()
  }

  func submit(_ answers: [AuthFieldKind: String], to form: AuthForm.ID) async throws(SourceError) {
    try await inner.submit(answers, to: form)
  }

  func signOut() async throws(SourceError) {
    try await inner.signOut()
  }

  func collection(at locator: String) async throws(SourceError) -> MediaCollection {
    let found: MediaCollection
    do {
      found = try outgoing(await inner.collection(at: locator))
    } catch .notFound where fault == .aMissingLocatorIsUnsupported {
      throw .unsupportedLocator
    }
    switch fault {
    case .anotherTitleByLocator:
      return MediaCollection(
        key: found.key, ref: found.ref, title: "Other " + found.title, trackCount: found.trackCount)
    case .anotherKeyFromTheSecondCall:
      let call = await resolutions.next()
      guard call > 1 else {
        return found
      }
      return MediaCollection(
        key: CollectionKey(rawValue: "\(found.key.rawValue)-\(call)"), ref: found.ref,
        title: found.title, trackCount: found.trackCount)
    default:
      return found
    }
  }

  func collection(_ ref: CollectionRef) async throws(SourceError) -> MediaCollection {
    let found = try outgoing(await inner.collection(incoming(ref)))
    guard fault == .anOldTitleByRef else {
      return found
    }
    return MediaCollection(
      key: found.key, ref: found.ref, title: "Old " + found.title, trackCount: found.trackCount)
  }

  func collections() async throws(SourceError) -> [MediaCollection] {
    switch fault {
    case .noListingWithTheCapability:
      throw .invalidRequest
    case .theFirstCollectionListedTwice:
      let listed = try await inner.collections().map(outgoing)
      return listed.prefix(1) + listed
    default:
      return try await inner.collections().map(outgoing)
    }
  }

  func tracks(in collection: CollectionRef) async throws(SourceError) -> [MediaTrack] {
    let tracks: [MediaTrack]
    do {
      tracks = try await inner.tracks(in: incoming(collection)).map(outgoing)
    } catch .notFound where fault == .aGoneCollectionIsEmpty {
      return []
    }
    switch fault {
    case .aKeyRepeatedInTheSecondListing:
      return await listings.next() == 2 ? tracks + tracks.prefix(1) : tracks
    case .aKeyRepeatedByTheRefOfAnotherInstance where !isOwn(collection.rawValue):
      return tracks + tracks.prefix(1)
    case .theTracksReversed:
      return tracks.reversed()
    case .theLastTrackLeftOut:
      return Array(tracks.dropLast())
    case .anEmptyCollectionIsGone where tracks.isEmpty:
      throw .notFound
    default:
      return tracks
    }
  }

  func open(_ track: TrackRef) async throws(SourceError) -> any MediaStream {
    do {
      return try await inner.open(incoming(track))
    } catch .notFound where fault == .aGoneTrackFails {
      throw .failed(code: "gone")
    }
  }

  // MARK: - What the faults change on the way out and in

  private func outgoing(_ collection: MediaCollection) -> MediaCollection {
    MediaCollection(
      key: collection.key, ref: CollectionRef(rawValue: outgoing(collection.ref.rawValue)),
      title: collection.title, trackCount: collection.trackCount)
  }

  private func outgoing(_ track: MediaTrack) -> MediaTrack {
    var key = track.key.rawValue
    switch fault {
    case .trackKeysOfTheInstance:
      key += "@" + instance
    case .trackKeysWithoutTheKind:
      key = String(key.drop { $0 != ":" }.dropFirst())
    default:
      break
    }
    return MediaTrack(
      key: TrackKey(rawValue: key), ref: TrackRef(rawValue: outgoing(track.ref.rawValue)),
      revision: track.revision, title: fault == .tracksWithoutTitles ? "" : track.title,
      fileName: track.fileName, mimeType: track.mimeType, byteSize: track.byteSize,
      duration: track.duration)
  }

  private func outgoing(_ ref: String) -> String {
    switch fault {
    case .refsOfTheInstance, .aKeyRepeatedByTheRefOfAnotherInstance:
      instance + "|" + ref
    default:
      ref
    }
  }

  /// True when `ref` carries the mark of this instance.
  private func isOwn(_ ref: String) -> Bool {
    ref.hasPrefix(instance + "|")
  }

  /// Under `refsOfTheInstance` a ref of another instance, or of no instance, is one this instance
  /// does not know. Under `aKeyRepeatedByTheRefOfAnotherInstance` every instance accepts a ref
  /// of any instance.
  private func incoming(_ ref: CollectionRef) throws(SourceError) -> CollectionRef {
    CollectionRef(rawValue: try incoming(ref.rawValue))
  }

  private func incoming(_ ref: TrackRef) throws(SourceError) -> TrackRef {
    TrackRef(rawValue: try incoming(ref.rawValue))
  }

  private func incoming(_ ref: String) throws(SourceError) -> String {
    if fault == .aKeyRepeatedByTheRefOfAnotherInstance {
      return ref.firstIndex(of: "|").map { String(ref[ref.index(after: $0)...]) } ?? ref
    }
    guard fault == .refsOfTheInstance else {
      return ref
    }
    let mark = instance + "|"
    guard ref.hasPrefix(mark) else {
      throw .notFound
    }
    return String(ref.dropFirst(mark.count))
  }
}

/// A count that the instances of a `FaultySource` keep apart.
actor Counter {
  private var count = 0

  /// The count after one more.
  func next() -> Int {
    count += 1
    return count
  }
}
