import Foundation

/// One kind of storage under one account: the boundary between the sources and the rest of Clam
/// (invariants 1 and 2). The rules every implementation follows are MS-1 to MS-26 and ID-1 to
/// ID-7 of `docs/architecture/CONTRACTS.md`; the reasons are ADR-0003.
public protocol MediaSource: Sendable {
  /// The name of the source in the records of the library.
  var id: SourceID { get }
  /// What the source can do beyond what every source does.
  var capabilities: SourceCapabilities { get }

  /// A new stream of the state: the current one at once, then every change (MS-7, MS-8).
  func states() -> AsyncStream<SourceState>
  /// Answers the form whose id it names (MS-10).
  func submit(_ answers: [AuthFieldKind: String], to form: AuthForm.ID) async throws(SourceError)
  /// Ends the session at the storage and deletes what the source stored for it (MS-11).
  func signOut() async throws(SourceError)

  /// The collection behind the text the user gave (MS-12).
  func collection(at locator: String) async throws(SourceError) -> MediaCollection
  /// The collection behind a ref, as it is now (MS-13).
  func collection(_ ref: CollectionRef) async throws(SourceError) -> MediaCollection
  /// What the account holds, where the capability says so (MS-14).
  func collections() async throws(SourceError) -> [MediaCollection]
  /// Every track of a collection, in the order of the storage (MS-16 to MS-19).
  func tracks(in collection: CollectionRef) async throws(SourceError) -> [MediaTrack]

  /// Opens a track for reading by offset (MS-20, MS-26).
  func open(_ track: TrackRef) async throws(SourceError) -> any MediaStream
}
