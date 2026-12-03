import Foundation
import SourceAPI

/// The least a source can be: an actor that conforms to `MediaSource`, written only to show that
/// the protocol can be implemented in language mode 6 and called through `any MediaSource`
/// (ADR-0003, L1). It follows no rule of `CONTRACTS.md` beyond the declarations: the fake source
/// and the contract suite come with later tickets of E-02.
///
/// Every content and sign-in method throws `failure` when it is set, and otherwise returns the
/// values the probe was made with.
actor ProbeSource: MediaSource {
  nonisolated let id: SourceID
  nonisolated let capabilities: SourceCapabilities
  private let state: SourceState
  private let collection: MediaCollection
  private let track: MediaTrack
  private let stream: ProbeStream
  private let failure: SourceError?

  /// What `submit` received, by the id of the form.
  private(set) var submitted: [AuthForm.ID: [AuthFieldKind: String]] = [:]
  /// How many times `signOut()` was called.
  private(set) var signOuts = 0

  init(
    id: SourceID, capabilities: SourceCapabilities, state: SourceState,
    collection: MediaCollection, track: MediaTrack, stream: ProbeStream,
    failure: SourceError? = nil
  ) {
    self.id = id
    self.capabilities = capabilities
    self.state = state
    self.collection = collection
    self.track = track
    self.stream = stream
    self.failure = failure
  }

  nonisolated func states() -> AsyncStream<SourceState> {
    AsyncStream { continuation in
      continuation.yield(state)
      continuation.finish()
    }
  }

  func submit(_ answers: [AuthFieldKind: String], to form: AuthForm.ID) async throws(SourceError) {
    if let failure { throw failure }
    submitted[form] = answers
  }

  func signOut() async throws(SourceError) {
    if let failure { throw failure }
    signOuts += 1
  }

  func collection(at locator: String) async throws(SourceError) -> MediaCollection {
    if let failure { throw failure }
    return collection
  }

  func collection(_ ref: CollectionRef) async throws(SourceError) -> MediaCollection {
    if let failure { throw failure }
    return collection
  }

  func collections() async throws(SourceError) -> [MediaCollection] {
    if let failure { throw failure }
    return [collection]
  }

  func tracks(in collection: CollectionRef) async throws(SourceError) -> [MediaTrack] {
    if let failure { throw failure }
    return [track]
  }

  func open(_ track: TrackRef) async throws(SourceError) -> any MediaStream {
    if let failure { throw failure }
    return stream
  }
}

/// The least a stream can be: the bytes it was made with, served by offset. `read` throws
/// `failure` when it is set.
struct ProbeStream: MediaStream {
  let revision: TrackRevision
  let mimeType: String?
  let bytes: Data
  let failure: SourceError?

  var size: Int64 { Int64(bytes.count) }

  func read(at offset: Int64, maxLength: Int) async throws(SourceError) -> Data {
    if let failure { throw failure }
    guard offset >= 0, offset <= size, maxLength >= 1 else { throw .invalidRequest }
    let start = Int(offset)
    return bytes.subdata(in: start..<min(bytes.count, start + maxLength))
  }
}
