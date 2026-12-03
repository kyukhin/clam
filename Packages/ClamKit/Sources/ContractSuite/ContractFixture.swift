import Foundation
import SourceAPI

/// What the test target of a source knows about its test storage, handed to every case of the
/// suite: `docs/architecture/CONTRACTS.md`, "The contract suite". The parts marked optional are
/// nil for a source that cannot give them, and the cases that need them do not run for it
/// (`MediaSourceContract.cases(for:)`).
public struct ContractFixture: Sendable {
  /// Makes a source that is `ready`. Every call makes another instance over the same storage, as
  /// a restart of the app would.
  public typealias MakeSource = @Sendable () async -> any MediaSource
  /// Replaces the bytes of the sample track in the storage that the given source reaches, and
  /// returns the new whole content of the track.
  public typealias ReplaceSampleTrack = @Sendable (any MediaSource) async -> Data

  public let makeSource: MakeSource
  /// The name of the kind of storage: every key starts with it and a colon (ID-2), `fake` for
  /// `fake:`.
  public let storageKind: String
  /// A locator and what is behind it.
  public let collection: ExpectedCollection
  /// The place in `collection.tracks` of the sample track. A case finds the sample in a listing by
  /// what is expected of it, not by its place: a source in a test of the suite may list in another
  /// order.
  public let sampleTrackIndex: Int
  /// The whole content of the sample track, from its first byte to its last.
  public let sampleContent: Data
  /// A text that is no locator of this storage.
  public let notALocator: String
  /// A locator of the right form with nothing behind it.
  public let missingLocator: String
  /// A collection ref of the right form with nothing behind it.
  public let missingCollection: CollectionRef
  /// A track ref of the right form with nothing behind it.
  public let missingTrack: TrackRef
  /// Optional: a locator of a collection without audio.
  public let emptyCollectionLocator: String?
  /// Optional: the hook that replaces the bytes of the sample track.
  public let replaceSampleTrack: ReplaceSampleTrack?
  /// Optional: the sign-in script.
  public let signInScript: SignInScript?

  public init(
    makeSource: @escaping MakeSource,
    storageKind: String,
    collection: ExpectedCollection,
    sampleTrackIndex: Int,
    sampleContent: Data,
    notALocator: String,
    missingLocator: String,
    missingCollection: CollectionRef,
    missingTrack: TrackRef,
    emptyCollectionLocator: String? = nil,
    replaceSampleTrack: ReplaceSampleTrack? = nil,
    signInScript: SignInScript? = nil
  ) {
    self.makeSource = makeSource
    self.storageKind = storageKind
    self.collection = collection
    self.sampleTrackIndex = sampleTrackIndex
    self.sampleContent = sampleContent
    self.notALocator = notALocator
    self.missingLocator = missingLocator
    self.missingCollection = missingCollection
    self.missingTrack = missingTrack
    self.emptyCollectionLocator = emptyCollectionLocator
    self.replaceSampleTrack = replaceSampleTrack
    self.signInScript = signInScript
  }

  /// The optional parts this fixture gives.
  public var optionalParts: Set<FixturePart> {
    var parts = Set<FixturePart>()
    if emptyCollectionLocator != nil {
      parts.insert(.collectionWithoutAudio)
    }
    if replaceSampleTrack != nil {
      parts.insert(.replaceHook)
    }
    if signInScript != nil {
      parts.insert(.signInScript)
    }
    return parts
  }
}

/// An optional part of a fixture, which some cases need.
public enum FixturePart: Hashable, Sendable, CaseIterable {
  /// `ContractFixture.emptyCollectionLocator`.
  case collectionWithoutAudio
  /// `ContractFixture.replaceSampleTrack`.
  case replaceHook
  /// `ContractFixture.signInScript`.
  case signInScript
}

/// A collection of the test storage as a case expects it.
public struct ExpectedCollection: Hashable, Sendable {
  /// The locator of the collection.
  public let locator: String
  /// Its title.
  public let title: String
  /// Its tracks, in the order of the storage.
  public let tracks: [ExpectedTrack]

  public init(locator: String, title: String, tracks: [ExpectedTrack]) {
    self.locator = locator
    self.title = title
    self.tracks = tracks
  }
}

/// A track of the test storage as a case expects it: what `MediaTrack` says of it.
public struct ExpectedTrack: Hashable, Sendable, CustomStringConvertible {
  public let title: String
  public let fileName: String?
  public let byteSize: Int64?

  public init(title: String, fileName: String?, byteSize: Int64?) {
    self.title = title
    self.fileName = fileName
    self.byteSize = byteSize
  }

  /// What a listed track says of these three.
  public init(_ track: MediaTrack) {
    self.init(title: track.title, fileName: track.fileName, byteSize: track.byteSize)
  }

  public var description: String {
    "\"\(title)\" (\(fileName.map { "\"\($0)\"" } ?? "no file name"), "
      + "\(byteSize.map { "\($0) bytes" } ?? "no size"))"
  }
}

/// The sign-in of the test storage, from a source that is signed out to one that is `ready`.
public struct SignInScript: Hashable, Sendable {
  /// The forms the source asks, in order, each with its answers.
  public let steps: [Step]
  /// One wrong answer, which the source rejects.
  public let wrongAnswer: WrongAnswer

  public init(steps: [Step], wrongAnswer: WrongAnswer) {
    self.steps = steps
    self.wrongAnswer = wrongAnswer
  }

  /// A form the source asks and the right answer to each of its fields.
  public struct Step: Hashable, Sendable {
    /// The kinds of the fields of the form, in its order.
    public let fields: [AuthFieldKind]
    /// The right answer to each field.
    public let answers: [AuthFieldKind: String]

    public init(fields: [AuthFieldKind], answers: [AuthFieldKind: String]) {
      self.fields = fields
      self.answers = answers
    }
  }

  /// A wrong value for one field of one step: the source rejects it with the kind of the field.
  public struct WrongAnswer: Hashable, Sendable {
    /// The place of the step in `steps`.
    public let step: Int
    /// The field the value is wrong for.
    public let kind: AuthFieldKind
    /// The wrong value.
    public let value: String

    public init(step: Int, kind: AuthFieldKind, value: String) {
      self.step = step
      self.kind = kind
      self.value = value
    }
  }
}
