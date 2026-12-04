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
  /// ID-2: an instance made after the first repeats the key of its first track when it lists by a
  /// ref it gave itself.
  case aKeyRepeatedInTheListingOfALaterInstance
  /// ID-6: refs that only the instance that gave them accepts.
  case refsOfTheInstance
  /// ID-2: a listing by the ref of another instance repeats the key of its first track.
  case aKeyRepeatedByTheRefOfAnotherInstance
  /// MS-20: a stream of a track as the instance first opened it reports a size one byte longer
  /// than the file.
  case aStreamOneByteLonger
  /// MS-20: a stream of a track as the instance first opened it reports a revision of its own,
  /// not the one of the listing.
  case aStreamWithARevisionOfItsOwn
  /// MS-21: a read returns one byte more than asked, when the file has it.
  case aByteMoreThanAsked
  /// MS-21: a read that asks past the end returns the rest of the file and zeros after it.
  case zerosPastTheEnd
  /// MS-21: a read that asks past the end returns nothing, before the size.
  case nothingWhenAskedPastTheEnd
  /// MS-21: a read at the size that asks for more than one byte returns a zero byte, on a track
  /// as the instance first opened it.
  case aZeroAtTheSize
  /// MS-1: a stream serves reads only from the task that opened it, as a handle bound to one
  /// thread would.
  case readsOnlyFromTheTaskThatOpened
  /// MS-23: a range read a second time on a stream gives other bytes.
  case aRangeReadAgainGivesOtherBytes
  /// MS-23: a read at an offset before the one of the read before it gives other bytes, as a
  /// stream that only reads forward would.
  case aReadBackGivesOtherBytes
  /// MS-22: a read at a negative offset reads from the first byte.
  case aNegativeOffsetReadsFromTheStart
  /// MS-22: a read at an offset past the size returns nothing.
  case anOffsetPastTheSizeIsEmpty
  /// MS-22: a read with a length below 1 returns nothing.
  case aLengthBelowOneIsEmpty
  /// MS-21: a read of one byte at the size throws `invalidRequest`, as if the size were outside
  /// the file, on a track as the instance first opened it. The case of a range outside the file
  /// reads there.
  case oneByteAtTheSizeIsInvalid
  /// MS-16: the tracks of a collection that is gone are an empty list.
  case aGoneCollectionIsEmpty
  /// MS-20: a track that is gone is a general failure when opened.
  case aGoneTrackFails
  /// MS-4: `collection(at:)` from a cancelled task does its work.
  case theLocatorIgnoresCancellation
  /// MS-4: `collection(_:)` from a cancelled task does its work.
  case aRefIgnoresCancellation
  /// MS-4: `collections()` from a cancelled task does its work.
  case theListingOfCollectionsIgnoresCancellation
  /// MS-4: `tracks(in:)` from a cancelled task does its work.
  case theListingOfTracksIgnoresCancellation
  /// MS-4: `open(_:)` from a cancelled task does its work.
  case openIgnoresCancellation
  /// MS-4: a read from a cancelled task does its work.
  case aReadIgnoresCancellation
  /// MS-16: a collection without audio is `notFound`.
  case anEmptyCollectionIsGone
  /// ID-4: the key of a track carries its revision, so it changes with the bytes.
  case aReplacedTrackGetsANewKey
  /// ID-5: a listing gives each track the revision of its first listing in the instance; the
  /// streams report the revision of the file.
  case theListingKeepsTheFirstRevision
  /// ID-5: a stream reports the revision of the first stream of its track in the instance.
  case aStreamKeepsTheFirstRevision
  /// MS-20: a stream of a track whose bytes changed since the instance first opened it reports a
  /// revision of its own, which is neither the old one nor the one of the listing.
  case aStreamOfAChangedTrackReportsARevisionOfItsOwn
  /// MS-20: a stream of a track whose bytes changed reports the size of the first stream of the
  /// track in the instance.
  case aStreamOfAChangedTrackKeepsTheFirstSize
  /// MS-20: the second stream of a track in an instance reports a revision of its own; the
  /// first and the third report the one of the file.
  case aSecondStreamReportsAnotherRevision
  /// MS-21: a read at the size of a track whose bytes changed returns a zero byte.
  case aByteAfterTheEndOfAChangedTrack
  /// ID-5: the revision of a track is the one of its whole collection, so it changes when another
  /// track of it changes.
  case aRevisionOfTheWholeCollection
  /// MS-24: a stream whose revision is no longer served reads the new bytes.
  case anOldStreamServesTheNewBytes
  /// MS-24: the reads are kept by track and offset, not by revision, so a new stream of a
  /// replaced track gives the old bytes.
  case aReadCacheKeepsTheOldBytes
  /// MS-9: `collection(at:)` answers while not signed in.
  case theLocatorResolvesWithoutSignIn
  /// MS-9: `collection(_:)` answers while not signed in.
  case aRefResolvesWithoutSignIn
  /// MS-9: `collections()` lists nothing while not signed in.
  case collectionsListedWithoutSignIn
  /// MS-9: `tracks(in:)` lists nothing while not signed in.
  case tracksListedWithoutSignIn
  /// MS-9: `open(_:)` gives an empty stream while not signed in.
  case aTrackOpensWithoutSignIn
  /// MS-9: a read returns nothing while not signed in.
  case aStreamReadsWithoutSignIn
  /// MS-10: a wrong value is `invalidRequest`, not `rejected` with its kind.
  case aWrongAnswerIsAnInvalidRequest
  /// MS-10: an answer to a form the source never asked, and that no answer was taken for, is
  /// ignored without an error.
  case anAnswerToAnUnknownFormIsIgnored
  /// MS-10: while the source is not signed in, an answer to a form that took an answer before is
  /// ignored without an error.
  case anAnswerToAFormAnsweredBeforeIsIgnored
  /// MS-10: an answer while the source is `ready` is ignored without an error.
  case anAnswerWhenReadyIsIgnored
  /// MS-10: an answer without a field is ignored without an error.
  case anAnswerWithoutAFieldIsIgnored
  /// MS-10: an answer that has the first field of the form and lacks a later one is ignored
  /// without an error.
  case anAnswerWithoutALaterFieldIsIgnored
  /// MS-10: the states skip every form after the first, so an accepted answer seems to change
  /// nothing.
  case theFormsAfterTheFirstAreNotShown
  /// MS-10: the states skip `ready` after a form, so the last accepted answer seems to change
  /// nothing.
  case readyIsNotShownAfterAForm
  /// MS-10: every form after the first shows all its fields but the last.
  case theLaterFormsLoseTheirLastField
  /// MS-10: every form shows its first field twice.
  case aFormWithTwoFieldsOfAKind
  /// MS-11: `signOut()` keeps the session.
  case signOutKeepsTheSession
  /// MS-11: the first form shows no field.
  case theFirstFormLosesItsFields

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
    case .trackKeysOfTheInstance, .trackKeysWithoutTheKind, .aKeyRepeatedInTheSecondListing,
      .aKeyRepeatedInTheListingOfALaterInstance:
      "Keys are unique, and equal in a second listing and in a second instance"
    case .refsOfTheInstance, .aKeyRepeatedByTheRefOfAnotherInstance:
      "A second instance accepts the refs of the first"
    case .aStreamOneByteLonger, .aStreamWithARevisionOfItsOwn:
      "`open` reports the size of the file and the revision of the listing"
    case .aByteMoreThanAsked, .zerosPastTheEnd, .nothingWhenAskedPastTheEnd, .aZeroAtTheSize:
      "Reading from the first byte to the last gives the file"
    case .readsOnlyFromTheTaskThatOpened, .aRangeReadAgainGivesOtherBytes,
      .aReadBackGivesOtherBytes:
      "Reads at chosen offsets, in any order and at the same time, give the right bytes"
    case .aNegativeOffsetReadsFromTheStart, .anOffsetPastTheSizeIsEmpty, .aLengthBelowOneIsEmpty,
      .oneByteAtTheSizeIsInvalid:
      "A range outside the file"
    case .aGoneCollectionIsEmpty, .aGoneTrackFails:
      "A collection and a track that are gone"
    case .theLocatorIgnoresCancellation, .aRefIgnoresCancellation,
      .theListingOfCollectionsIgnoresCancellation, .theListingOfTracksIgnoresCancellation,
      .openIgnoresCancellation, .aReadIgnoresCancellation:
      "A call from a cancelled task"
    case .anEmptyCollectionIsGone:
      "A collection without audio (optional)"
    case .aReplacedTrackGetsANewKey, .theListingKeepsTheFirstRevision,
      .aStreamKeepsTheFirstRevision, .aStreamOfAChangedTrackReportsARevisionOfItsOwn,
      .aStreamOfAChangedTrackKeepsTheFirstSize, .aSecondStreamReportsAnotherRevision,
      .aByteAfterTheEndOfAChangedTrack, .aRevisionOfTheWholeCollection,
      .anOldStreamServesTheNewBytes, .aReadCacheKeepsTheOldBytes:
      "The file is replaced (optional)"
    case .theLocatorResolvesWithoutSignIn, .aRefResolvesWithoutSignIn,
      .collectionsListedWithoutSignIn, .tracksListedWithoutSignIn, .aTrackOpensWithoutSignIn,
      .aStreamReadsWithoutSignIn, .aWrongAnswerIsAnInvalidRequest,
      .anAnswerToAnUnknownFormIsIgnored, .anAnswerToAFormAnsweredBeforeIsIgnored,
      .anAnswerWhenReadyIsIgnored, .anAnswerWithoutAFieldIsIgnored,
      .anAnswerWithoutALaterFieldIsIgnored, .theFormsAfterTheFirstAreNotShown,
      .readyIsNotShownAfterAForm,
      .theLaterFormsLoseTheirLastField, .aFormWithTwoFieldsOfAKind, .signOutKeepsTheSession,
      .theFirstFormLosesItsFields:
      "The sign-in script (optional)"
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
    case .aKeyRepeatedInTheSecondListing, .aKeyRepeatedInTheListingOfALaterInstance: .id2
    case .refsOfTheInstance: .id6
    case .aKeyRepeatedByTheRefOfAnotherInstance: .id2
    case .aStreamOneByteLonger, .aStreamWithARevisionOfItsOwn,
      .aStreamOfAChangedTrackReportsARevisionOfItsOwn, .aStreamOfAChangedTrackKeepsTheFirstSize,
      .aSecondStreamReportsAnotherRevision:
      .ms20
    case .aByteAfterTheEndOfAChangedTrack: .ms21
    case .aByteMoreThanAsked, .zerosPastTheEnd, .nothingWhenAskedPastTheEnd, .aZeroAtTheSize,
      .oneByteAtTheSizeIsInvalid:
      .ms21
    case .readsOnlyFromTheTaskThatOpened: .ms1
    case .aRangeReadAgainGivesOtherBytes, .aReadBackGivesOtherBytes: .ms23
    case .aNegativeOffsetReadsFromTheStart, .anOffsetPastTheSizeIsEmpty, .aLengthBelowOneIsEmpty:
      .ms22
    case .aGoneCollectionIsEmpty: .ms16
    case .aGoneTrackFails: .ms20
    case .theLocatorIgnoresCancellation, .aRefIgnoresCancellation,
      .theListingOfCollectionsIgnoresCancellation, .theListingOfTracksIgnoresCancellation,
      .openIgnoresCancellation, .aReadIgnoresCancellation:
      .ms4
    case .anEmptyCollectionIsGone: .ms16
    case .aReplacedTrackGetsANewKey: .id4
    case .theListingKeepsTheFirstRevision, .aStreamKeepsTheFirstRevision,
      .aRevisionOfTheWholeCollection:
      .id5
    case .anOldStreamServesTheNewBytes, .aReadCacheKeepsTheOldBytes: .ms24
    case .theLocatorResolvesWithoutSignIn, .aRefResolvesWithoutSignIn,
      .collectionsListedWithoutSignIn, .tracksListedWithoutSignIn, .aTrackOpensWithoutSignIn,
      .aStreamReadsWithoutSignIn:
      .ms9
    case .aWrongAnswerIsAnInvalidRequest, .anAnswerToAnUnknownFormIsIgnored,
      .anAnswerToAFormAnsweredBeforeIsIgnored, .anAnswerWhenReadyIsIgnored,
      .anAnswerWithoutAFieldIsIgnored, .anAnswerWithoutALaterFieldIsIgnored,
      .theFormsAfterTheFirstAreNotShown, .readyIsNotShownAfterAForm,
      .theLaterFormsLoseTheirLastField, .aFormWithTwoFieldsOfAKind:
      .ms10
    case .signOutKeepsTheSession, .theFirstFormLosesItsFields: .ms11
    }
  }

  /// The kind of call that does its work from a cancelled task under this fault.
  var ignoresCancellation: FakeSource.Call? {
    switch self {
    case .theLocatorIgnoresCancellation: .collectionAtLocator
    case .aRefIgnoresCancellation: .collection
    case .theListingOfCollectionsIgnoresCancellation: .collections
    case .theListingOfTracksIgnoresCancellation: .tracks
    case .openIgnoresCancellation: .open
    case .aReadIgnoresCancellation: .read
    default: nil
    }
  }

  /// The kind of call that answers while not signed in under this fault.
  var answersWithoutSignIn: FakeSource.Call? {
    switch self {
    case .theLocatorResolvesWithoutSignIn: .collectionAtLocator
    case .aRefResolvesWithoutSignIn: .collection
    case .collectionsListedWithoutSignIn: .collections
    case .tracksListedWithoutSignIn: .tracks
    case .aTrackOpensWithoutSignIn: .open
    case .aStreamReadsWithoutSignIn: .read
    default: nil
    }
  }

  var description: String { rawValue }
}

/// A `FakeSource` behind one fault: every call goes to the fake source, and the answer of the
/// fault differs. Without a fault it changes nothing, which the control test shows. A fault
/// changes the answer of a call after the fake source has answered it, unless the fault is about
/// what the call asks, so an error of the fake source (a cancelled task, a source that is not
/// signed in, a range outside the file) stays what it is.
struct FaultySource: MediaSource {
  let inner: FakeSource
  let fault: Fault?
  /// The place of this instance among the instances of its fixture, from 1.
  let number: Int
  /// True for a source that holds every rule and returns fewer bytes than asked, as MS-21 allows.
  let shortReads: Bool
  /// What tells this instance from another over the same catalog.
  let instance = UUID().uuidString
  /// The one stream of `oneStreamOfStatesForEveryCaller`.
  let sharedStates: AsyncStream<SourceState>
  /// The calls of `collection(at:)` that found a collection, for `anotherKeyFromTheSecondCall`.
  let resolutions = Counter()
  /// The calls of `tracks(in:)` that listed a collection, for `aKeyRepeatedInTheSecondListing`.
  let listings = Counter()
  /// The reads of `aReadCacheKeepsTheOldBytes`.
  let cache = ReadCache()
  /// The first revision of each track, for `theListingKeepsTheFirstRevision` and
  /// `aStreamKeepsTheFirstRevision`.
  let revisions = FirstRevisions()
  /// The forms that took an answer.
  let answered = AnsweredForms()
  /// The streams opened of each track, and the size of the first.
  let opens = Opens()

  init(inner: FakeSource, fault: Fault?, number: Int = 1, shortReads: Bool = false) {
    self.inner = inner
    self.fault = fault
    self.number = number
    self.shortReads = shortReads
    sharedStates = inner.states()
  }

  var id: SourceID { inner.id }

  var capabilities: SourceCapabilities {
    fault == .aListingWithoutTheCapability
      ? SourceCapabilities(listsCollections: false) : inner.capabilities
  }

  // MARK: - State and authorization

  func states() -> AsyncStream<SourceState> {
    switch fault {
    case .oneStreamOfStatesForEveryCaller:
      return sharedStates
    case .theFormsAfterTheFirstAreNotShown:
      return mappedStates { first, form in form.id == first ? .needsAuthorization(form) : nil }
    case .theLaterFormsLoseTheirLastField:
      return mappedStates { first, form in
        form.id == first
          ? .needsAuthorization(form)
          : .needsAuthorization(AuthForm(id: form.id, fields: Array(form.fields.dropLast())))
      }
    case .theFirstFormLosesItsFields:
      return mappedStates { first, form in
        form.id == first
          ? .needsAuthorization(AuthForm(id: form.id, fields: [])) : .needsAuthorization(form)
      }
    case .aFormWithTwoFieldsOfAKind:
      return mappedStates { _, form in
        .needsAuthorization(AuthForm(id: form.id, fields: form.fields + form.fields.prefix(1)))
      }
    case .readyIsNotShownAfterAForm:
      return mappedStates(dropsReadyAfterAForm: true) { _, form in .needsAuthorization(form) }
    default:
      return inner.states()
    }
  }

  /// The states of the fake source, each form changed by `change`, which may drop it (nil) and
  /// is handed the id of the first form the stream showed. `ready` and `starting` pass, except
  /// `ready` after a form when `dropsReadyAfterAForm`.
  private func mappedStates(
    dropsReadyAfterAForm: Bool = false,
    _ change: @escaping @Sendable (_ first: String, AuthForm) -> SourceState?
  ) -> AsyncStream<SourceState> {
    let upstream = inner.states()
    return AsyncStream { continuation in
      let task = Task {
        var first: String?
        for await state in upstream {
          guard case .needsAuthorization(let form) = state else {
            if !(dropsReadyAfterAForm && state == .ready && first != nil) {
              continuation.yield(state)
            }
            continue
          }
          let firstForm = first ?? form.id
          first = firstForm
          if let changed = change(firstForm, form) {
            continuation.yield(changed)
          }
        }
        continuation.finish()
      }
      continuation.onTermination = { _ in task.cancel() }
    }
  }

  func submit(_ answers: [AuthFieldKind: String], to form: AuthForm.ID) async throws(SourceError) {
    let current = await currentState()
    var currentForm: AuthForm?
    if case .needsAuthorization(let form) = current {
      currentForm = form
    }
    let isCurrent = currentForm?.id == form
    let wasAnswered = await answered.contains(form)
    let lacksAField = currentForm?.fields.contains { answers[$0.kind] == nil } ?? false
    let lacksALaterField =
      currentForm.map { current in
        current.fields.first.map { answers[$0.kind] != nil } == true
          && current.fields.dropFirst().contains { answers[$0.kind] == nil }
      } ?? false
    switch fault {
    case .anAnswerToAnUnknownFormIsIgnored where !isCurrent && !wasAnswered,
      .anAnswerToAFormAnsweredBeforeIsIgnored where currentForm != nil && !isCurrent && wasAnswered,
      .anAnswerWhenReadyIsIgnored where current == .ready,
      .anAnswerWithoutAFieldIsIgnored where isCurrent && lacksAField,
      .anAnswerWithoutALaterFieldIsIgnored where isCurrent && lacksALaterField:
      return
    default:
      break
    }
    do {
      try await inner.submit(answers, to: form)
    } catch .rejected where fault == .aWrongAnswerIsAnInvalidRequest {
      throw .invalidRequest
    }
    await answered.insert(form)
  }

  func signOut() async throws(SourceError) {
    if fault == .signOutKeepsTheSession {
      return
    }
    try await inner.signOut()
  }

  /// The state of the fake source now: the first a new stream yields.
  private func currentState() async -> SourceState? {
    var states = inner.states().makeAsyncIterator()
    return await states.next()
  }

  // MARK: - Collections

  func collection(at locator: String) async throws(SourceError) -> MediaCollection {
    let found: MediaCollection
    do {
      found = try outgoing(
        await forward(.collectionAtLocator) { () async throws(SourceError) in
          try await inner.collection(at: locator)
        })
    } catch .notFound where fault == .aMissingLocatorIsUnsupported {
      throw .unsupportedLocator
    } catch .authorizationRequired where fault == .theLocatorResolvesWithoutSignIn {
      return Self.remembered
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
    let found: MediaCollection
    do {
      let inward = try incoming(ref)
      found = try outgoing(
        await forward(.collection) { () async throws(SourceError) in
          try await inner.collection(inward)
        })
    } catch .authorizationRequired where fault == .aRefResolvesWithoutSignIn {
      return Self.remembered
    }
    guard fault == .anOldTitleByRef else {
      return found
    }
    return MediaCollection(
      key: found.key, ref: found.ref, title: "Old " + found.title, trackCount: found.trackCount)
  }

  func collections() async throws(SourceError) -> [MediaCollection] {
    let listed: [MediaCollection]
    do {
      listed = try await forward(.collections) { () async throws(SourceError) in
        try await inner.collections()
      }.map(outgoing)
    } catch .authorizationRequired where fault == .collectionsListedWithoutSignIn {
      return []
    }
    switch fault {
    case .noListingWithTheCapability:
      throw .invalidRequest
    case .theFirstCollectionListedTwice:
      return listed.prefix(1) + listed
    default:
      return listed
    }
  }

  func tracks(in collection: CollectionRef) async throws(SourceError) -> [MediaTrack] {
    var tracks: [MediaTrack]
    do {
      let inward = try incoming(collection)
      tracks = try await forward(.tracks) { () async throws(SourceError) in
        try await inner.tracks(in: inward)
      }.map(outgoing)
    } catch .notFound where fault == .aGoneCollectionIsEmpty {
      return []
    } catch .authorizationRequired where fault == .tracksListedWithoutSignIn {
      return []
    }
    switch fault {
    case .aRevisionOfTheWholeCollection:
      let revision = Self.revision(ofTheWhole: tracks)
      tracks = tracks.map { $0.with(revision: revision) }
    case .theListingKeepsTheFirstRevision:
      var kept: [MediaTrack] = []
      for track in tracks {
        kept.append(track.with(revision: await revisions.first(track.key.rawValue, track.revision)))
      }
      tracks = kept
    default:
      break
    }
    switch fault {
    case .aKeyRepeatedInTheSecondListing:
      return await listings.next() == 2 ? tracks + tracks.prefix(1) : tracks
    case .aKeyRepeatedByTheRefOfAnotherInstance where !isOwn(collection.rawValue):
      return tracks + tracks.prefix(1)
    case .aKeyRepeatedInTheListingOfALaterInstance where isOwn(collection.rawValue) && number > 1:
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

  // MARK: - Reading

  func open(_ track: TrackRef) async throws(SourceError) -> any MediaStream {
    let inward: TrackRef
    let stream: any MediaStream
    do {
      inward = try incoming(track)
      stream = try await forward(.open) { () async throws(SourceError) in
        try await inner.open(inward)
      }
    } catch .notFound where fault == .aGoneTrackFails {
      throw .failed(code: "gone")
    } catch .authorizationRequired where fault == .aTrackOpensWithoutSignIn {
      return EmptyStream()
    }
    let firstRevision = await revisions.first(inward.rawValue, stream.revision)
    let changed = firstRevision != stream.revision
    let (count, firstSize) = await opens.next(inward.rawValue, size: stream.size)
    let revision: TrackRevision
    switch fault {
    case .aStreamWithARevisionOfItsOwn where !changed:
      revision = TrackRevision(rawValue: "own-" + stream.revision.rawValue)
    case .aStreamKeepsTheFirstRevision:
      revision = firstRevision
    case .aStreamOfAChangedTrackReportsARevisionOfItsOwn where changed:
      revision = TrackRevision(rawValue: "x-" + stream.revision.rawValue)
    case .aSecondStreamReportsAnotherRevision where count == 2:
      revision = TrackRevision(rawValue: "again-" + stream.revision.rawValue)
    case .aRevisionOfTheWholeCollection:
      let book = CollectionRef(rawValue: String(inward.rawValue.prefix { $0 != "/" }))
      revision = Self.revision(ofTheWhole: try await inner.tracks(in: book))
    default:
      revision = stream.revision
    }
    return FaultyStream(
      inner: stream, source: self, track: inward, revision: revision, changed: changed,
      firstSize: firstSize, opener: withUnsafeCurrentTask { $0?.hashValue })
  }

  /// A read of `stream`, a stream of this source.
  func read(_ stream: FaultyStream, at offset: Int64, maxLength: Int) async throws(SourceError)
    -> Data
  {
    var data: Data
    do {
      guard let asked = try await askedRead(stream, at: offset, maxLength: maxLength) else {
        return Data()
      }
      data = asked
    } catch .authorizationRequired where fault == .aStreamReadsWithoutSignIn {
      return Data()
    } catch .contentChanged where fault == .anOldStreamServesTheNewBytes {
      let reopened = try await inner.open(stream.track)
      data = try await reopened.read(at: offset, maxLength: maxLength)
    }
    let size = stream.inner.size
    let pastTheEnd = offset < size && Int64(maxLength) > size - offset
    switch fault {
    case .zerosPastTheEnd where pastTheEnd:
      data += Data(count: min(maxLength - data.count, 1_024))
    case .nothingWhenAskedPastTheEnd where pastTheEnd:
      data = Data()
    case .aZeroAtTheSize where !stream.changed && offset == size && maxLength > 1,
      .aByteAfterTheEndOfAChangedTrack where stream.changed && offset == size:
      data = Data(count: 1)
    case .readsOnlyFromTheTaskThatOpened
    where withUnsafeCurrentTask(body: { $0?.hashValue }) != stream.opener:
      throw .failed(code: "another-task")
    case .aRangeReadAgainGivesOtherBytes:
      if await stream.history.isRead(offset: offset, maxLength: maxLength) {
        data = Self.changed(data)
      }
    case .aReadBackGivesOtherBytes:
      if await stream.history.goesBack(to: offset) {
        data = Self.changed(data)
      }
    case .aReadCacheKeepsTheOldBytes:
      data = await cache.bytes(of: stream.track, at: offset, else: data).prefix(maxLength)
    default:
      break
    }
    return shortReads ? data.prefix(100) : data
  }

  /// What the fake source gives for the read, after the faults about what a read asks; nil for a
  /// read that one of them answers with nothing.
  private func askedRead(_ stream: FaultyStream, at offset: Int64, maxLength: Int)
    async throws(SourceError) -> Data?
  {
    var offset = offset
    var length = maxLength
    switch fault {
    case .aByteMoreThanAsked where maxLength >= 1 && maxLength < .max:
      length += 1
    case .aNegativeOffsetReadsFromTheStart where offset < 0:
      offset = 0
    case .anOffsetPastTheSizeIsEmpty where offset > stream.inner.size:
      return nil
    case .aLengthBelowOneIsEmpty where maxLength < 1:
      return nil
    case .oneByteAtTheSizeIsInvalid
    where !stream.changed && offset == stream.inner.size && maxLength == 1:
      throw .invalidRequest
    default:
      break
    }
    let inner = stream.inner
    return try await forward(.read) { [offset, length] () async throws(SourceError) in
      try await inner.read(at: offset, maxLength: length)
    }
  }

  // MARK: - What the faults change on the way out and in

  /// What `collection(at:)` and `collection(_:)` answer under the faults of MS-9.
  private static let remembered = MediaCollection(
    key: CollectionKey(rawValue: "fake:remembered"), ref: CollectionRef(rawValue: "remembered"),
    title: "Remembered", trackCount: nil)

  /// The revision of `aRevisionOfTheWholeCollection`: the revisions of every track, joined.
  private static func revision(ofTheWhole tracks: [MediaTrack]) -> TrackRevision {
    TrackRevision(rawValue: tracks.map(\.revision.rawValue).joined(separator: "+"))
  }

  /// `data` with its first byte inverted.
  private static func changed(_ data: Data) -> Data {
    guard let first = data.first else {
      return data
    }
    return Data([~first]) + data.dropFirst()
  }

  /// The answer of `call`, of the kind `kind`: from a task that is not cancelled when the fault
  /// ignores the cancellation of that kind.
  private func forward<Value: Sendable>(
    _ kind: FakeSource.Call, _ call: @escaping @Sendable () async throws(SourceError) -> Value
  ) async throws(SourceError) -> Value {
    guard fault?.ignoresCancellation == kind else {
      return try await call()
    }
    let result = await Task.detached { await Self.result(of: call) }.value
    return try result.get()
  }

  private static func result<Value>(of call: () async throws(SourceError) -> Value) async
    -> Result<Value, SourceError>
  {
    do {
      return .success(try await call())
    } catch {
      return .failure(error)
    }
  }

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
    case .aReplacedTrackGetsANewKey:
      key += "#" + track.revision.rawValue
    default:
      break
    }
    return MediaTrack(
      key: TrackKey(rawValue: key), ref: TrackRef(rawValue: outgoing(track.ref.rawValue)),
      revision: track.revision, title: fault == .tracksWithoutTitles ? "" : track.title,
      fileName: track.fileName, mimeType: track.mimeType, byteSize: track.byteSize,
      duration: track.duration)
  }

  /// True when refs carry the mark of the instance that gave them.
  private var marksRefs: Bool {
    switch fault {
    case .refsOfTheInstance, .aKeyRepeatedByTheRefOfAnotherInstance,
      .aKeyRepeatedInTheListingOfALaterInstance:
      true
    default:
      false
    }
  }

  private func outgoing(_ ref: String) -> String {
    marksRefs ? instance + "|" + ref : ref
  }

  /// True when `ref` carries the mark of this instance.
  private func isOwn(_ ref: String) -> Bool {
    ref.hasPrefix(instance + "|")
  }

  /// Under `refsOfTheInstance` a ref of another instance, or of no instance, is one this instance
  /// does not know. Under the other faults that mark refs, every instance accepts a ref of any
  /// instance.
  private func incoming(_ ref: CollectionRef) throws(SourceError) -> CollectionRef {
    CollectionRef(rawValue: try incoming(ref.rawValue))
  }

  private func incoming(_ ref: TrackRef) throws(SourceError) -> TrackRef {
    TrackRef(rawValue: try incoming(ref.rawValue))
  }

  private func incoming(_ ref: String) throws(SourceError) -> String {
    guard marksRefs else {
      return ref
    }
    guard fault == .refsOfTheInstance else {
      return ref.firstIndex(of: "|").map { String(ref[ref.index(after: $0)...]) } ?? ref
    }
    let mark = instance + "|"
    guard ref.hasPrefix(mark) else {
      throw .notFound
    }
    return String(ref.dropFirst(mark.count))
  }
}

/// A stream of a `FaultySource`: the stream of the fake source under it, and what its faults
/// change.
struct FaultyStream: MediaStream {
  let inner: any MediaStream
  let source: FaultySource
  /// The ref of the track for the fake source.
  let track: TrackRef
  let revision: TrackRevision
  /// True when the bytes of the track changed since the instance first opened it.
  let changed: Bool
  /// The size of the first stream of the track in the instance.
  let firstSize: Int64
  /// The task that opened the stream, by the hash of its handle, for
  /// `readsOnlyFromTheTaskThatOpened`.
  let opener: Int?
  let history = ReadHistory()

  var size: Int64 {
    switch source.fault {
    case .aStreamOneByteLonger where !changed: inner.size + 1
    case .aStreamOfAChangedTrackKeepsTheFirstSize where changed: firstSize
    default: inner.size
    }
  }

  var mimeType: String? { inner.mimeType }

  func read(at offset: Int64, maxLength: Int) async throws(SourceError) -> Data {
    try await source.read(self, at: offset, maxLength: maxLength)
  }
}

/// The stream of `aTrackOpensWithoutSignIn`: an empty file.
struct EmptyStream: MediaStream {
  var size: Int64 { 0 }
  var revision: TrackRevision { TrackRevision(rawValue: "empty") }
  var mimeType: String? { nil }

  func read(at offset: Int64, maxLength: Int) async throws(SourceError) -> Data {
    Data()
  }
}

/// The reads of one `FaultyStream`, for the faults of MS-23.
actor ReadHistory {
  private var ranges = Set<String>()
  private var lastOffset: Int64?

  /// True when the range was read before on the stream; the range counts as read from now on.
  func isRead(offset: Int64, maxLength: Int) -> Bool {
    !ranges.insert("\(offset)+\(maxLength)").inserted
  }

  /// True when `offset` is before the offset of the read before it.
  func goesBack(to offset: Int64) -> Bool {
    defer { lastOffset = offset }
    return lastOffset.map { offset < $0 } ?? false
  }
}

/// The first revision of each track of a `FaultySource`, by its key or its ref.
actor FirstRevisions {
  private var kept: [String: TrackRevision] = [:]

  /// The revision kept for `track`, or else `revision`, which is kept for it from now on.
  func first(_ track: String, _ revision: TrackRevision) -> TrackRevision {
    if let old = kept[track] {
      return old
    }
    kept[track] = revision
    return revision
  }
}

/// The streams a `FaultySource` opened of each track, by its ref.
actor Opens {
  private var counts: [String: Int] = [:]
  private var sizes: [String: Int64] = [:]

  /// The count of streams of `track` with this one, and the size of the first.
  func next(_ track: String, size: Int64) -> (count: Int, firstSize: Int64) {
    counts[track, default: 0] += 1
    let first = sizes[track] ?? size
    sizes[track] = first
    return (counts[track] ?? 1, first)
  }
}

/// The forms of a `FaultySource` that took an answer.
actor AnsweredForms {
  private var forms = Set<AuthForm.ID>()

  func insert(_ form: AuthForm.ID) {
    forms.insert(form)
  }

  func contains(_ form: AuthForm.ID) -> Bool {
    forms.contains(form)
  }
}

/// The bytes of reads by track and offset, for `aReadCacheKeepsTheOldBytes`.
actor ReadCache {
  private var kept: [String: Data] = [:]

  /// The bytes kept for a read of `track` at `offset`, or else `data`, which is kept when it is
  /// not empty.
  func bytes(of track: TrackRef, at offset: Int64, else data: Data) -> Data {
    let key = "\(track.rawValue)@\(offset)"
    if let old = kept[key] {
      return old
    }
    if !data.isEmpty {
      kept[key] = data
    }
    return data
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

extension MediaTrack {
  /// The track with another revision.
  fileprivate func with(revision: TrackRevision) -> MediaTrack {
    MediaTrack(
      key: key, ref: ref, revision: revision, title: title, fileName: fileName, mimeType: mimeType,
      byteSize: byteSize, duration: duration)
  }
}
