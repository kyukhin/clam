import SourceAPI

/// Why the stream of a track did not reach the player: what the owner of a `StreamAsset` learns
/// and a request of the player is finished with. A typed failure, never a text (ADR-0002, rule
/// 5). Spec E-02, "The first part of the player".
public enum StreamFailure: Error, Hashable, Sendable {
  /// A read of the stream threw this error (`docs/architecture/CONTRACTS.md`, "Errors").
  case source(SourceError)
  /// The system does not know the type of the track as audio or video, by its MIME type or by
  /// the extension of its file name, or the player does not accept that type.
  case unplayable
}
