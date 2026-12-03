import Foundation

// The identifiers of the source contract. Each is a string in a struct of its own, so that the
// compiler keeps a key from standing in for a ref. Each encodes to a plain JSON string, its raw
// value, by the conformance to `RawRepresentable` and `Codable`, and adds nothing to it.
// `docs/architecture/CONTRACTS.md`, "Declarations"; ADR-0003 and ADR-0004.

/// The name of a connected source in the records of the library, given by the app target:
/// `fake`, `telegram`. Every implementation that reaches the same storage for the same user takes
/// the same one (`CONTRACTS.md`, "Declarations"; invariant 2).
public struct SourceID: RawRepresentable, Hashable, Sendable, Codable {
  public let rawValue: String

  public init(rawValue: String) {
    self.rawValue = rawValue
  }
}

/// The lasting identity of a collection, to which the library binds what it keeps. Opaque outside
/// its source: ID-1 to ID-4 and ID-7 of `CONTRACTS.md`.
public struct CollectionKey: RawRepresentable, Hashable, Sendable, Codable {
  public let rawValue: String

  public init(rawValue: String) {
    self.rawValue = rawValue
  }
}

/// The lasting identity of a track, to which positions are bound. Opaque outside its source:
/// ID-1 to ID-4 and ID-7 of `CONTRACTS.md`.
public struct TrackKey: RawRepresentable, Hashable, Sendable, Codable {
  public let rawValue: String

  public init(rawValue: String) {
    self.rawValue = rawValue
  }
}

/// What a source needs to find a collection again. Opaque outside its source: ID-6 and ID-7 of
/// `CONTRACTS.md`.
public struct CollectionRef: RawRepresentable, Hashable, Sendable, Codable {
  public let rawValue: String

  public init(rawValue: String) {
    self.rawValue = rawValue
  }
}

/// What a source needs to find a track again. Opaque outside its source: ID-6 and ID-7 of
/// `CONTRACTS.md`.
public struct TrackRef: RawRepresentable, Hashable, Sendable, Codable {
  public let rawValue: String

  public init(rawValue: String) {
    self.rawValue = rawValue
  }
}

/// The version of the bytes of a track. Opaque outside its source: ID-5 and ID-7 of
/// `CONTRACTS.md`; a stream never mixes two of them (MS-24).
public struct TrackRevision: RawRepresentable, Hashable, Sendable, Codable {
  public let rawValue: String

  public init(rawValue: String) {
    self.rawValue = rawValue
  }
}
