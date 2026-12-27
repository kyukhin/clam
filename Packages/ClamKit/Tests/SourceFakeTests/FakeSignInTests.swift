import Foundation
import SourceAPI
import Testing

@testable import SourceFake

/// The sign-in script of a `FakeSource`, against MS-7 and MS-9 to MS-11 of `CONTRACTS.md`: the
/// source starts at `needsAuthorization` with the first form, every content call throws
/// `authorizationRequired`, `submit` moves through the forms or refuses, `signOut()` and the end
/// of the session from outside start again, and every stream of `states()` sees each change in
/// order. Spec E-02, "The fake source", C6.
@Suite(.timeLimit(.minutes(1))) struct FakeSignInTests {
  typealias Support = ControlTestSupport

  static let phone = AuthForm(id: "phone", fields: [AuthField(kind: .phoneNumber, detail: nil)])
  static let code = AuthForm(
    id: "code",
    fields: [
      AuthField(kind: .oneTimeCode, detail: "Sent to the other device"),
      AuthField(kind: .password, detail: "The name of the cat"),
    ])
  static let phoneAnswers: [AuthFieldKind: String] = [.phoneNumber: "+10000000000"]
  static let codeAnswers: [AuthFieldKind: String] = [.oneTimeCode: "24680", .password: "tom"]
  static let script = FakeSignIn(steps: [
    FakeSignIn.Step(form: phone, answers: phoneAnswers),
    FakeSignIn.Step(form: code, answers: codeAnswers),
  ])

  static func source() -> FakeSource {
    FakeSource(id: SourceID(rawValue: "fake"), catalog: .standard, signIn: script)
  }

  /// The state a new stream of `states()` yields first: the current one (MS-7).
  static func current(_ source: FakeSource) async -> SourceState? {
    var states = source.states().makeAsyncIterator()
    return await states.next()
  }

  static func signIn(_ source: FakeSource) async throws {
    try await source.submit(phoneAnswers, to: "phone")
    try await source.submit(codeAnswers, to: "code")
  }

  // MARK: - The start

  @Test func aSourceWithAScriptStartsAtTheFirstForm() async {
    let source = Self.source()
    #expect(await Self.current(source) == .needsAuthorization(Self.phone))
  }

  /// MS-9: every content call throws `authorizationRequired` before the sign-in, after
  /// `signOut()` and after the end of the session from outside; `read` also on a stream opened
  /// while the source was signed in.
  @Test(arguments: [false, true])
  func everyContentCallThrowsAuthorizationRequiredWhileNotSignedIn(endedFromOutside: Bool)
    async throws
  {
    let source = Self.source()
    let content = FakeSource.Call.allCases.filter(\.isContentCall)
    #expect(content == [.collectionAtLocator, .collection, .collections, .tracks, .open, .read])
    for call in content where call != .read {
      #expect(
        await FakeFailureTests.outcome(of: call, on: source, stream: nil) == .authorizationRequired,
        "\(call)")
    }

    try await Self.signIn(source)
    let stream = try await source.open(Support.soundCheck)
    for call in content {
      #expect(
        await FakeFailureTests.outcome(of: call, on: source, stream: stream) == nil, "\(call)")
    }

    if endedFromOutside {
      source.endSession()
    } else {
      try await source.signOut()
    }

    for call in content {
      #expect(
        await FakeFailureTests.outcome(of: call, on: source, stream: stream)
          == .authorizationRequired, "\(call)")
    }
  }

  // MARK: - Submit

  @Test func rightAnswersLeadThroughTheFormsToReady() async throws {
    let source = Self.source()

    try await source.submit(Self.phoneAnswers, to: "phone")
    #expect(await Self.current(source) == .needsAuthorization(Self.code))
    try await source.submit(Self.codeAnswers, to: "code")
    #expect(await Self.current(source) == .ready)

    #expect(try await source.collections().count == 14)
  }

  /// A wrong value throws `rejected` with the kind of its field, the first wrong one in the order
  /// of the form, and the form stays current (MS-10).
  @Test func aWrongAnswerIsRejectedWithItsKindAndTheFormStays() async throws {
    let source = Self.source()

    await #expect(throws: SourceError.rejected(.phoneNumber)) {
      try await source.submit([.phoneNumber: "+10000000001"], to: "phone")
    }
    #expect(await Self.current(source) == .needsAuthorization(Self.phone))

    try await source.submit(Self.phoneAnswers, to: "phone")
    await #expect(throws: SourceError.rejected(.password)) {
      try await source.submit([.oneTimeCode: "24680", .password: "felix"], to: "code")
    }
    await #expect(throws: SourceError.rejected(.oneTimeCode)) {
      try await source.submit([.oneTimeCode: "13579", .password: "felix"], to: "code")
    }
    await #expect(throws: SourceError.rejected(.oneTimeCode)) {
      try await source.submit([.oneTimeCode: "", .password: "tom"], to: "code")
    }
    #expect(await Self.current(source) == .needsAuthorization(Self.code))
  }

  /// An answer to a form that is not the current one, or without an answer for a field, throws
  /// `invalidRequest`, also when its values are right; the form stays (MS-10).
  @Test func anAnswerToAnotherFormOrWithoutAFieldIsAnInvalidRequest() async throws {
    let source = Self.source()

    await #expect(throws: SourceError.invalidRequest) {
      try await source.submit(Self.codeAnswers, to: "code")
    }
    await #expect(throws: SourceError.invalidRequest) {
      try await source.submit(Self.phoneAnswers, to: "nothing")
    }
    await #expect(throws: SourceError.invalidRequest) {
      try await source.submit([:], to: "phone")
    }
    await #expect(throws: SourceError.invalidRequest) {
      try await source.submit([.oneTimeCode: "+10000000000"], to: "phone")
    }
    #expect(await Self.current(source) == .needsAuthorization(Self.phone))

    try await source.submit(Self.phoneAnswers, to: "phone")
    await #expect(throws: SourceError.invalidRequest) {
      try await source.submit(Self.phoneAnswers, to: "phone")
    }
    await #expect(throws: SourceError.invalidRequest) {
      try await source.submit([.oneTimeCode: "24680"], to: "code")
    }
    await #expect(throws: SourceError.invalidRequest) {
      try await source.submit([.password: "wrong", .phoneNumber: "+10000000000"], to: "code")
    }
    #expect(await Self.current(source) == .needsAuthorization(Self.code))

    try await source.submit(Self.codeAnswers, to: "code")
    await #expect(throws: SourceError.invalidRequest) {
      try await source.submit(Self.codeAnswers, to: "code")
    }
    #expect(await Self.current(source) == .ready)
  }

  /// MS-10 says nothing of an answer for a kind the form does not ask for: the source ignores it.
  @Test func anAnswerForAKindTheFormDoesNotAskForIsIgnored() async throws {
    let source = Self.source()
    try await source.submit([.phoneNumber: "+10000000000", .password: "anything"], to: "phone")
    #expect(await Self.current(source) == .needsAuthorization(Self.code))
  }

  /// Two right answers to the same form at the same time: one moves the state on, and the other
  /// is then to a form that is no longer current.
  @Test func twoAnswersAtTheSameTimeMoveTheStateOnOnce() async throws {
    let source = Self.source()

    let errors = await withTaskGroup { group in
      for _ in 0..<2 {
        group.addTask { () -> SourceError? in
          do throws(SourceError) {
            try await source.submit(Self.phoneAnswers, to: "phone")
            return nil
          } catch {
            return error
          }
        }
      }
      return await group.reduce(into: [SourceError?]()) { $0.append($1) }
    }

    #expect(errors.filter { $0 == nil }.count == 1)
    #expect(errors.contains(.invalidRequest))
    #expect(await Self.current(source) == .needsAuthorization(Self.code))
  }

  // MARK: - The end of the session

  @Test(arguments: [false, true])
  func theEndOfTheSessionLeadsToTheFirstFormAgain(endedFromOutside: Bool) async throws {
    let source = Self.source()
    try await Self.signIn(source)
    #expect(await Self.current(source) == .ready)

    if endedFromOutside {
      source.endSession()
    } else {
      try await source.signOut()
    }
    #expect(await Self.current(source) == .needsAuthorization(Self.phone))

    try await source.submit(Self.phoneAnswers, to: "phone")
    if endedFromOutside {
      source.endSession()
    } else {
      try await source.signOut()
    }
    #expect(await Self.current(source) == .needsAuthorization(Self.phone))

    try await Self.signIn(source)
    #expect(await Self.current(source) == .ready)
  }

  @Test func withoutAScriptTheEndOfTheSessionChangesNothing() async throws {
    let source = Support.standard()
    var states = source.states().makeAsyncIterator()
    #expect(await states.next() == .ready)

    source.endSession()
    try await source.signOut()
    source.closeGate(for: .collections)
    let task = Support.start { try await source.collections().count }
    try await source.waitUntilWaiting(1, for: .collections)
    source.openGate(for: .collections)

    #expect(
      await Support.result(of: task, openingOnCancel: .collections, of: source) == .success(14))
    #expect(await Self.current(source) == .ready)
  }

  // MARK: - The streams of states

  /// Two streams made before the changes see the same states in the same order, one state for
  /// each change and nothing for a refused answer or for a sign-out at the first form (MS-7).
  @Test func twoStreamsOfStatesSeeEveryChangeInOrder() async throws {
    let source = Self.source()
    var first = source.states().makeAsyncIterator()
    var second = source.states().makeAsyncIterator()

    try? await source.submit([.phoneNumber: "+1"], to: "phone")
    try await source.signOut()
    try await source.submit(Self.phoneAnswers, to: "phone")
    try await source.submit(Self.codeAnswers, to: "code")
    try await source.signOut()
    try await source.submit(Self.phoneAnswers, to: "phone")
    source.endSession()
    try await Self.signIn(source)
    source.endSession()

    let expected: [SourceState?] = [
      .needsAuthorization(Self.phone), .needsAuthorization(Self.code), .ready,
      .needsAuthorization(Self.phone), .needsAuthorization(Self.code),
      .needsAuthorization(Self.phone), .needsAuthorization(Self.code), .ready,
      .needsAuthorization(Self.phone),
    ]
    #expect(await Support.next(expected.count, of: &first) == expected)
    #expect(await Support.next(expected.count, of: &second) == expected)
  }

  /// A stream made later starts at the state of that moment and sees the changes after it.
  @Test func aStreamMadeLaterStartsAtTheCurrentState() async throws {
    let source = Self.source()
    try await source.submit(Self.phoneAnswers, to: "phone")

    var later = source.states().makeAsyncIterator()
    try await source.submit(Self.codeAnswers, to: "code")

    #expect(await Support.next(2, of: &later) == [.needsAuthorization(Self.code), .ready])
  }

  /// Changes made from many tasks at once reach every stream in the same order, each of them.
  /// The tasks move the state only between the two forms: every accepted answer is one change to
  /// the second form, and the first answer in the order of the lock is always accepted. So each
  /// stream holds the second form once for every accepted answer of the tasks, and once more
  /// for the sign-in at the end.
  @Test func streamsSeeTheSameOrderWhenTheChangesComeFromManyTasks() async throws {
    let source = Self.source()
    var first = source.states().makeAsyncIterator()
    var second = source.states().makeAsyncIterator()

    let accepted = await withTaskGroup { group in
      for index in 0..<40 {
        group.addTask { () -> Int in
          if index.isMultiple(of: 2) {
            return (try? await source.submit(Self.phoneAnswers, to: "phone")) == nil ? 0 : 1
          }
          source.endSession()
          return 0
        }
      }
      return await group.reduce(0, +)
    }
    // The tasks never answer the second form, so `ready` comes only after this sign-in.
    source.endSession()
    try await Self.signIn(source)

    let seenFirst = await Self.statesUntilReady(&first)
    let seenSecond = await Self.statesUntilReady(&second)
    #expect(accepted >= 1)
    #expect(seenFirst == seenSecond)
    #expect(seenFirst.first == .needsAuthorization(Self.phone))
    #expect(seenFirst.last == .ready)
    #expect(seenFirst.filter { $0 == .needsAuthorization(Self.code) }.count == accepted + 1)
    #expect(seenFirst.count == 2 * (accepted + 1) + 1)
    for (before, after) in zip(seenFirst, seenFirst.dropFirst()) {
      #expect(before != after)
    }
  }

  /// Streams whose tasks are cancelled while the session changes end, and the source goes on
  /// answering: no state is yielded under the lock of the source, which the end of a stream
  /// takes. 100 times, 6 streams each, 30 changes back and forth.
  @Test func cancellingStreamsWhileTheSessionChangesLeavesTheSourceWorking() async throws {
    for _ in 0..<100 {
      let source = Self.source()
      let streams = (0..<6).map { _ in
        Task { () async -> [SourceState] in
          var states: [SourceState] = []
          var iterator = source.states().makeAsyncIterator()
          while let state = await iterator.next() {
            states.append(state)
          }
          return states
        }
      }

      await withTaskGroup { group in
        group.addTask {
          for _ in 0..<30 {
            try? await source.submit(Self.phoneAnswers, to: "phone")
            source.endSession()
          }
        }
        group.addTask {
          for stream in streams {
            stream.cancel()
            await Task.yield()
          }
        }
      }

      for stream in streams {
        let states = await stream.value
        for (before, after) in zip(states, states.dropFirst()) {
          #expect(before != after)
        }
      }
      #expect(await Self.current(source) == .needsAuthorization(Self.phone))
      try await Self.signIn(source)
      #expect(try await source.collections().count == 14)
    }
  }

  /// A sign-out that races an `open` never makes it `notFound` for a track that is there: the
  /// call is decided on the state and the catalog of one moment (MS-9). 300 times.
  @Test func aSignOutDuringAnOpenGivesAStreamOrAuthorizationRequired() async throws {
    var outcomes: [Result<Int64, SourceError>] = []
    for _ in 0..<300 {
      let source = Self.source()
      try await Self.signIn(source)
      let open = Support.start { try await source.open(Support.soundCheck).size }
      try await source.signOut()
      outcomes.append(await Support.result(of: open, openingOnCancel: .open, of: source))
    }
    #expect(
      outcomes.allSatisfy { $0 == .success(240_000) || $0 == .failure(.authorizationRequired) })
  }

  /// The states of `iterator` up to the first `ready`, or up to its end.
  static func statesUntilReady(_ iterator: inout AsyncStream<SourceState>.Iterator) async
    -> [SourceState]
  {
    var states: [SourceState] = []
    while let state = await iterator.next() {
      states.append(state)
      if state == .ready {
        break
      }
    }
    return states
  }

  // MARK: - What is no script

  @Test func aScriptWithoutAProblemIsAScript() {
    #expect(FakeSignIn.problem(in: Self.script.steps) == nil)
  }

  @Test func aScriptWithoutAFormIsAProblem() {
    #expect(FakeSignIn.problem(in: []) == "it has no form")
  }

  @Test func twoFormsWithOneIDAreAProblem() {
    let steps = [
      FakeSignIn.Step(form: Self.phone, answers: Self.phoneAnswers),
      FakeSignIn.Step(
        form: AuthForm(id: "phone", fields: [AuthField(kind: .password, detail: nil)]),
        answers: [.password: "x"]),
    ]
    #expect(FakeSignIn.problem(in: steps) == "two forms have the id \"phone\"")
  }

  @Test func aFormWithTwoFieldsOfAKindIsAProblem() {
    let form = AuthForm(
      id: "twice",
      fields: [
        AuthField(kind: .password, detail: "one"), AuthField(kind: .password, detail: "two"),
      ])
    #expect(
      FakeSignIn.problem(in: [FakeSignIn.Step(form: form, answers: [.password: "x"])])
        == "the form \"twice\" has two fields of one kind")
  }

  @Test(arguments: [
    [AuthFieldKind: String](), [.oneTimeCode: "24680"], [.password: "tom"],
    [.oneTimeCode: "24680", .password: "tom", .phoneNumber: "+10000000000"],
  ])
  func answersThatAreNotOneForEachFieldAreAProblem(answers: [AuthFieldKind: String]) {
    #expect(
      FakeSignIn.problem(in: [FakeSignIn.Step(form: Self.code, answers: answers)])
        == "the answers of the form \"code\" are not one for each of its fields")
  }
}
