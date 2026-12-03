import Foundation

/// What a source can do beyond what every source does (`docs/architecture/CONTRACTS.md`,
/// "Declarations").
public struct SourceCapabilities: Hashable, Sendable {
  /// Whether `MediaSource.collections()` lists what the account holds (MS-14).
  public let listsCollections: Bool

  public init(listsCollections: Bool) {
    self.listsCollections = listsCollections
  }
}

/// What the user has to do for a source: nothing, or sign in. Yielded by `MediaSource.states()`:
/// MS-7 to MS-11 of `CONTRACTS.md`.
public enum SourceState: Hashable, Sendable {
  /// The source decides from what is stored on the phone (MS-8).
  case starting
  /// The source answers content calls.
  case ready
  /// The source needs the answers to this form; content calls throw `authorizationRequired`
  /// (MS-9, MS-10).
  case needsAuthorization(AuthForm)
}

/// A step of signing in: the fields the source asks for, answered by `MediaSource.submit(_:to:)`
/// (MS-10). It says nothing of the look of the screen that shows it.
public struct AuthForm: Hashable, Sendable, Identifiable {
  /// The id that `submit(_:to:)` names (MS-10).
  public let id: String
  /// The fields of the form, at most one of a kind (MS-10).
  public let fields: [AuthField]

  public init(id: String, fields: [AuthField]) {
    self.id = id
    self.fields = fields
  }
}

/// A field of a form.
public struct AuthField: Hashable, Sendable {
  /// What the field asks for.
  public let kind: AuthFieldKind
  /// Data of the storage about the field, unchanged, or nil (MS-5).
  public let detail: String?

  public init(kind: AuthFieldKind, detail: String?) {
    self.kind = kind
    self.detail = detail
  }
}

/// The kinds of fields a form can ask for: the sign-in of PRD §9. Not all a storage can ask: a new
/// kind is added by the ADR of the source that needs it (`CONTRACTS.md`, "Declarations";
/// ADR-0003, V8).
public enum AuthFieldKind: String, Hashable, Sendable, CaseIterable {
  case phoneNumber
  case oneTimeCode
  case password
}
