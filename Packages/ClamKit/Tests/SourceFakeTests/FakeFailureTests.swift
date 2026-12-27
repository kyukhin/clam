import Foundation
import SourceAPI
import Testing

@testable import SourceFake

/// The failures that a test sets on a `FakeSource`: the next calls of a kind throw a given error,
/// as many times as set, and then succeed again; a call of another kind is not touched. Spec
/// E-02, "The fake source", C6.
@Suite(.timeLimit(.minutes(1))) struct FakeFailureTests {
  typealias Support = ControlTestSupport

  static let script = FakeSignIn(steps: [
    FakeSignIn.Step(
      form: AuthForm(id: "phone", fields: [AuthField(kind: .phoneNumber, detail: nil)]),
      answers: [.phoneNumber: "+10000000000"])
  ])
  static let set = SourceError.failed(code: "set-by-test")

  /// The calls of `kind` throw the error set, twice, and the third call succeeds. A source with a
  /// script is signed in first, except for `submit`, whose call is the sign-in itself.
  @Test(arguments: FakeSource.Call.allCases)
  func aFailureIsThrownByTheNextCallsOfItsKindAsManyTimesAsSet(kind: FakeSource.Call) async throws {
    let source = FakeSource(id: SourceID(rawValue: "fake"), catalog: .standard, signIn: Self.script)
    if kind != .submit {
      try await source.submit([.phoneNumber: "+10000000000"], to: "phone")
    }
    let stream = kind == .read ? try await source.open(Support.soundCheck) : nil

    source.failNext(kind, with: Self.set, times: 2)

    #expect(await Self.outcome(of: kind, on: source, stream: stream) == Self.set)
    #expect(await Self.outcome(of: kind, on: source, stream: stream) == Self.set)
    #expect(await Self.outcome(of: kind, on: source, stream: stream) == nil)
  }

  /// While a failure is set for `kind`, every other kind ends as it does without one; then the
  /// call of `kind` throws it.
  @Test(arguments: FakeSource.Call.allCases)
  func aCallOfAnotherKindIsNotTouched(kind: FakeSource.Call) async throws {
    let source = Support.standard()
    let stream = try await source.open(Support.soundCheck)
    var expected: [FakeSource.Call: SourceError] = [:]
    for call in FakeSource.Call.allCases {
      expected[call] = await Self.outcome(of: call, on: source, stream: stream)
    }
    #expect(expected == [.submit: .invalidRequest])

    source.failNext(kind, with: Self.set)

    for other in FakeSource.Call.allCases where other != kind {
      #expect(
        await Self.outcome(of: other, on: source, stream: stream) == expected[other], "\(other)")
    }
    #expect(await Self.outcome(of: kind, on: source, stream: stream) == Self.set)
    #expect(await Self.outcome(of: kind, on: source, stream: stream) == expected[kind])
  }

  /// MS-9 comes before a failure: while the source is not signed in, a content call throws
  /// `authorizationRequired` and leaves the failure set for its kind to the first call after the
  /// sign-in. For `read`, the stream is opened while the source is signed in, before a sign-out.
  @Test(arguments: FakeSource.Call.allCases.filter(\.isContentCall))
  func aContentCallThatNeedsTheSignInLeavesTheFailureForTheFirstCallAfterIt(
    kind: FakeSource.Call
  ) async throws {
    let source = FakeSource(id: SourceID(rawValue: "fake"), catalog: .standard, signIn: Self.script)
    var stream: (any MediaStream)?
    if kind == .read {
      try await source.submit([.phoneNumber: "+10000000000"], to: "phone")
      stream = try await source.open(Support.soundCheck)
      try await source.signOut()
    }

    source.failNext(kind, with: Self.set)

    #expect(await Self.outcome(of: kind, on: source, stream: stream) == .authorizationRequired)
    #expect(await Self.outcome(of: kind, on: source, stream: stream) == .authorizationRequired)
    try await source.submit([.phoneNumber: "+10000000000"], to: "phone")
    #expect(await Self.outcome(of: kind, on: source, stream: stream) == Self.set)
    #expect(await Self.outcome(of: kind, on: source, stream: stream) == nil)
  }

  /// `submit` and `signOut()` are no content calls: a failure set for them is thrown whether the
  /// source is signed in or not.
  @Test func aFailureOfSubmitOrSignOutIsThrownInAnyState() async throws {
    let source = FakeSource(id: SourceID(rawValue: "fake"), catalog: .standard, signIn: Self.script)

    source.failNext(.signOut, with: Self.set)
    #expect(await Self.outcome(of: .signOut, on: source, stream: nil) == Self.set)
    #expect(await Self.outcome(of: .signOut, on: source, stream: nil) == nil)

    try await source.submit([.phoneNumber: "+10000000000"], to: "phone")
    source.failNext(.submit, with: Self.set)
    #expect(await Self.outcome(of: .submit, on: source, stream: nil) == Self.set)
    #expect(await Self.outcome(of: .submit, on: source, stream: nil) == .invalidRequest)
    source.failNext(.signOut, with: Self.set)
    #expect(await Self.outcome(of: .signOut, on: source, stream: nil) == Self.set)
  }

  @Test func aFailureThatIsClearedIsNoLongerThrown() async throws {
    let source = Support.standard()
    source.failNext(.tracks, with: .network, times: 3)
    let ref = CollectionRef(rawValue: "sound-check")

    await #expect(throws: SourceError.network) { try await source.tracks(in: ref) }
    source.clearFailure(.tracks)

    #expect(try await source.tracks(in: ref).count == 1)
    #expect(try await source.tracks(in: ref).count == 1)
  }

  @Test func aFailureSetAgainReplacesTheOneBefore() async throws {
    let source = Support.standard()
    source.failNext(.open, with: .network, times: 5)
    source.failNext(.open, with: .accessDenied)

    await #expect(throws: SourceError.accessDenied) { try await source.open(Support.soundCheck) }
    #expect(try await source.open(Support.soundCheck).size == 240_000)
  }

  @Test func eachFailureIsThrownWithItsOwnError() async throws {
    let source = Support.standard()
    let errors: [SourceError] = [
      .rateLimited(retryAfter: .seconds(7)), .network, .accessDenied, .failed(code: "x-1"),
    ]
    for error in errors {
      source.failNext(.collections, with: error)
      await #expect(throws: error) { try await source.collections() }
    }
    #expect(try await source.collections().count == 14)
  }

  /// A call from a cancelled task throws `cancelled` before it starts (MS-4), so it does not use
  /// up the failure.
  @Test func aCallFromACancelledTaskDoesNotCount() async throws {
    let source = Support.standard()
    source.failNext(.collections, with: .network)

    let cancelled = await Task { () async -> SourceError? in
      withUnsafeCurrentTask { $0?.cancel() }
      return await Self.outcome(of: .collections, on: source, stream: nil)
    }.value

    #expect(cancelled == .cancelled)
    await #expect(throws: SourceError.network) { try await source.collections() }
    #expect(try await source.collections().count == 14)
  }

  /// A failure set from the test while a call waits at the gate is thrown by that call when the
  /// gate opens.
  @Test func aFailureSetWhileACallWaitsIsThrownByIt() async throws {
    let source = Support.standard()
    source.closeGate(for: .open)
    let task = Support.start { try await source.open(Support.soundCheck).size }
    try await source.waitUntilWaiting(1, for: .open)

    source.failNext(.open, with: .network)
    source.openGate(for: .open)

    #expect(
      await Support.result(of: task, openingOnCancel: .open, of: source) == .failure(.network))
    #expect(try await source.open(Support.soundCheck).size == 240_000)
  }

  // MARK: - Helpers

  /// The error of one call of `kind` on `source`, or nil when it returns. The arguments are those
  /// with which the call succeeds on the standard catalog; `submit` answers the one form of
  /// `script`, so on a source without a script it throws `invalidRequest`.
  static func outcome(of kind: FakeSource.Call, on source: FakeSource, stream: (any MediaStream)?)
    async -> SourceError?
  {
    do throws(SourceError) {
      switch kind {
      case .collectionAtLocator: _ = try await source.collection(at: "fake://sound-check")
      case .collection: _ = try await source.collection(CollectionRef(rawValue: "sound-check"))
      case .collections: _ = try await source.collections()
      case .tracks: _ = try await source.tracks(in: CollectionRef(rawValue: "sound-check"))
      case .open: _ = try await source.open(Support.soundCheck)
      case .submit: try await source.submit([.phoneNumber: "+10000000000"], to: "phone")
      case .signOut: try await source.signOut()
      case .read:
        guard let stream else {
          return .failed(code: "no-stream-in-the-test")
        }
        _ = try await stream.read(at: 0, maxLength: 16)
      }
      return nil
    } catch {
      return error
    }
  }
}
