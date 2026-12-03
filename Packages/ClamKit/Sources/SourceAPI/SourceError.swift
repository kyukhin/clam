import Foundation

/// Every way a call of a source or of a stream can fail; nothing else is thrown (MS-2). When each
/// case is thrown and what the caller does is the table "Errors" of
/// `docs/architecture/CONTRACTS.md`.
public enum SourceError: Error, Hashable, Sendable {
  case unsupportedLocator
  case notFound
  case accessDenied
  case authorizationRequired
  case rejected(AuthFieldKind)
  case rateLimited(retryAfter: Duration?)
  case network
  case contentChanged
  case invalidRequest
  case cancelled
  /// The code is for the log: ASCII letters, digits and `-` (MS-5).
  case failed(code: String)
}
