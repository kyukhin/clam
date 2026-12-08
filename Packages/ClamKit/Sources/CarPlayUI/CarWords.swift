import PlayerCore
import SourceAPI

/// The word that a failure shows after the colon: the name of the case of `SourceError` without
/// its associated values, or `unplayable`. It is the word that the sound check of E-02 shows for
/// the same failure, so kyukhin tells one word whichever screen fails. The module may not import
/// `FeatureSoundCheck` (ADR-0002, rule 3), so this is a second copy of its table.
enum CarWords {
  static func word(of failure: StreamFailure) -> String {
    switch failure {
    case .unplayable: "unplayable"
    case .source(let error): word(of: error)
    }
  }

  static func word(of error: SourceError) -> String {
    switch error {
    case .unsupportedLocator: "unsupportedLocator"
    case .notFound: "notFound"
    case .accessDenied: "accessDenied"
    case .authorizationRequired: "authorizationRequired"
    case .rejected: "rejected"
    case .rateLimited: "rateLimited"
    case .network: "network"
    case .contentChanged: "contentChanged"
    case .invalidRequest: "invalidRequest"
    case .cancelled: "cancelled"
    case .failed: "failed"
    }
  }
}
