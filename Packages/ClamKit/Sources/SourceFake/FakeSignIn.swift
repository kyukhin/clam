import Foundation
import SourceAPI

/// The sign-in script of a `FakeSource`, for tests only: the forms in the order the source asks
/// for them, and the right answer for every field. A source with a script starts at
/// `needsAuthorization` with the first form; right answers to the last form make it `ready`.
/// `docs/architecture/CONTRACTS.md`, MS-9 to MS-11; spec E-02, "The fake source".
///
/// Every script has a form, no two forms share an id, no form has two fields of a kind (MS-10),
/// and every step has an answer for each field of its form and for nothing else. A script that
/// breaks this is a mistake of the test that makes it and stops the process.
public struct FakeSignIn: Hashable, Sendable {
  /// The steps, in the order the source asks for their forms.
  public let steps: [Step]

  public init(steps: [Step]) {
    if let problem = Self.problem(in: steps) {
      preconditionFailure("Not a fake sign-in script: \(problem)")
    }
    self.steps = steps
  }

  /// One form and the right answer for each of its fields.
  public struct Step: Hashable, Sendable {
    /// The form the source shows in `needsAuthorization`: its id, and its fields with their
    /// kinds and details.
    public let form: AuthForm
    /// The right answer for each field of the form, by the kind of the field.
    public let answers: [AuthFieldKind: String]

    public init(form: AuthForm, answers: [AuthFieldKind: String]) {
      self.form = form
      self.answers = answers
    }
  }

  /// Why `steps` make no script, or nil when they make one.
  static func problem(in steps: [Step]) -> String? {
    guard !steps.isEmpty else {
      return "it has no form"
    }
    var formIDs = Set<String>()
    for step in steps {
      let form = step.form
      guard formIDs.insert(form.id).inserted else {
        return "two forms have the id \"\(form.id)\""
      }
      let kinds = form.fields.map(\.kind)
      guard Set(kinds).count == kinds.count else {
        return "the form \"\(form.id)\" has two fields of one kind"
      }
      guard Set(kinds) == Set(step.answers.keys) else {
        return "the answers of the form \"\(form.id)\" are not one for each of its fields"
      }
    }
    return nil
  }
}
