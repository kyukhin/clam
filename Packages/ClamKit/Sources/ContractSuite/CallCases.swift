import Foundation
import SourceAPI

/// The cases about calls in every state of the source: a call from a cancelled task (MS-4) and
/// the sign-in (MS-9 to MS-11).
enum CallCases {
  /// MS-4, its first sentence: each content call and a read, made from a task that is cancelled
  /// before the call, throws `cancelled`. Each is made with what would give a value otherwise:
  /// the locator, the ref of the collection, the ref of the sample and a stream of it. Whether
  /// the storage was touched cannot be seen through the contract, so the case holds the error.
  static func aCallFromACancelledTask(_ fixture: ContractFixture) async throws(ContractViolation) {
    let source = await fixture.makeSource()
    let locator = fixture.collection.locator
    let collection = try await FindingCases.resolve(locator, on: source)
    let sample = try Sample.find(
      fixture, in: try await Sample.listTracks(of: collection, on: source))
    let stream = try await ReadingCases.open(sample, on: source)

    for (what, call) in contentCalls(source, locator, collection, sample, stream) {
      switch await Calls.fromACancelledTask(call) {
      case .success(let value):
        throw ContractViolation(
          .ms4, "\(what) from a cancelled task returned \(Calls.describe(value))")
      case .failure(let error) where error != .cancelled:
        throw ContractViolation(.ms4, "\(what) from a cancelled task threw \(error), not cancelled")
      case .failure:
        continue
      }
    }
  }

  /// MS-9, MS-10, MS-11, with the sign-in script of the fixture. The fixture makes sources that
  /// are `ready`, so the case signs out first: the state becomes `needsAuthorization` with the
  /// first form of the script, and every content call and a read throw `authorizationRequired`.
  /// Then, form by form: an answer to a form that is not current (one the source never showed,
  /// and then the form before) and an answer without one of its fields, each field in turn,
  /// throw `invalidRequest`, the wrong
  /// answer of the script throws `rejected` with its kind and the form stays, and the right
  /// answers lead to the next form of the script and at last to `ready`, after which no form
  /// takes an answer. The case watches one stream of `states()`, made before it signs out; it
  /// waits for a state at most `MediaSourceContract.atOnce` and skips a state it does not wait
  /// for.
  static func theSignInScript(_ fixture: ContractFixture) async throws(ContractViolation) {
    guard let script = fixture.signInScript, !script.steps.isEmpty else {
      return
    }
    let source = await fixture.makeSource()
    let locator = fixture.collection.locator
    let collection = try await FindingCases.resolve(locator, on: source)
    let sample = try Sample.find(
      fixture, in: try await Sample.listTracks(of: collection, on: source))
    let stream = try await ReadingCases.open(sample, on: source)
    let states = source.states()
    let limit = MediaSourceContract.atOnce

    try await Calls.value(.ms11, "signOut()") { () async throws(SourceError) in
      try await source.signOut()
    }
    let signedOut = await Calls.nextState(of: states, within: limit) {
      if case .needsAuthorization = $0 { true } else { false }
    }
    guard case .needsAuthorization(var form) = signedOut else {
      throw ContractViolation(
        .ms11, "after signOut() no state needsAuthorization came within \(limit)")
    }
    try expect(form, asks: script.steps[0], .ms11, "the form after signOut()")
    for (what, call) in contentCalls(source, locator, collection, sample, stream) {
      try await Calls.error(.authorizationRequired, .ms9, "\(what) while not signed in", call)
    }

    let unknown = form.id + "-not-current"
    try await expectInvalid(
      source, script.steps[0].answers, to: unknown,
      "an answer to \"\(unknown)\", a form the source never showed")
    for (index, step) in script.steps.enumerated() {
      let id = form.id
      for field in form.fields {
        var partial = step.answers
        partial[field.kind] = nil
        try await expectInvalid(
          source, partial, to: id, "an answer to \"\(id)\" without its field \(field.kind)")
      }
      let wrong = script.wrongAnswer
      if wrong.step == index {
        var answers = step.answers
        answers[wrong.kind] = wrong.value
        try await Calls.error(.rejected(wrong.kind), .ms10, "the wrong \(wrong.kind) to \"\(id)\"")
        { () async throws(SourceError) in try await source.submit(answers, to: id) }
      }
      try await Calls.value(.ms10, "the right answers to \"\(id)\"") {
        () async throws(SourceError) in try await source.submit(step.answers, to: id)
      }

      let current = SourceState.needsAuthorization(form)
      let next = await Calls.nextState(of: states, within: limit) { $0 != current }
      let seen = next.map { "\($0)" } ?? "unchanged after \(limit)"
      guard index + 1 < script.steps.count else {
        guard next == .ready else {
          throw ContractViolation(
            .ms10, "after the right answers to the last form \"\(id)\" the state is \(seen)")
        }
        try await expectInvalid(
          source, step.answers, to: id, "an answer to \"\(id)\" when the source is ready")
        break
      }
      guard case .needsAuthorization(let nextForm) = next else {
        throw ContractViolation(
          .ms10,
          "after the right answers to \"\(id)\" the state is \(seen), not the form of step"
            + " \(index + 2)")
      }
      try expect(nextForm, asks: script.steps[index + 1], .ms10, "the form of step \(index + 2)")
      try await expectInvalid(
        source, step.answers, to: id, "an answer to \"\(id)\", the form before the current one")
      form = nextForm
    }
    _ = try await FindingCases.resolve(locator, on: source)
  }

  /// Each content call and a read, by its name, each with what gives a value from a source that
  /// is signed in.
  private static func contentCalls(
    _ source: any MediaSource, _ locator: String, _ collection: MediaCollection,
    _ sample: MediaTrack, _ stream: any MediaStream
  ) -> [(String, @Sendable () async throws(SourceError) -> any Sendable)] {
    let ref = collection.ref
    let track = sample.ref
    return [
      (
        "collection(at:)",
        { () async throws(SourceError) in try await source.collection(at: locator) }
      ),
      ("collection(_:)", { () async throws(SourceError) in try await source.collection(ref) }),
      ("collections()", { () async throws(SourceError) in try await source.collections() }),
      ("tracks(in:)", { () async throws(SourceError) in try await source.tracks(in: ref) }),
      ("open(_:)", { () async throws(SourceError) in try await source.open(track) }),
      (
        "read(at: 0, maxLength: 1) of a stream opened before",
        { () async throws(SourceError) in try await stream.read(at: 0, maxLength: 1) }
      ),
    ]
  }

  /// MS-10, MS-11: `form` has at most one field of a kind (MS-10), and asks the fields of
  /// `step`, in its order (`rule`).
  private static func expect(
    _ form: AuthForm, asks step: SignInScript.Step, _ rule: ContractRule, _ what: String
  ) throws(ContractViolation) {
    let kinds = form.fields.map(\.kind)
    guard Set(kinds).count == kinds.count else {
      throw ContractViolation(
        .ms10, "\(what), \"\(form.id)\", has two fields of a kind: \(kinds.map(\.rawValue))")
    }
    guard kinds == step.fields else {
      throw ContractViolation(
        rule,
        "\(what), \"\(form.id)\", asks for \(kinds.map(\.rawValue)), not"
          + " \(step.fields.map(\.rawValue))")
    }
  }

  /// MS-10: `answers` to the form `id` throw `invalidRequest`.
  private static func expectInvalid(
    _ source: any MediaSource, _ answers: [AuthFieldKind: String], to id: AuthForm.ID,
    _ what: String
  ) async throws(ContractViolation) {
    try await Calls.error(.invalidRequest, .ms10, what) { () async throws(SourceError) in
      try await source.submit(answers, to: id)
    }
  }
}
