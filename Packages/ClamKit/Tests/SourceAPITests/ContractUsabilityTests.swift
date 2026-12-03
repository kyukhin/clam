import Foundation
import SourceAPI
import Testing

/// The protocols of `SourceAPI` can be implemented in language mode 6 and called through
/// `any MediaSource` and `any MediaStream`, and what a call throws is a `SourceError` with no cast:
/// every call below runs where only a `SourceError` may be thrown, so a method that threw any
/// other error would not compile. Spec E-02, C1; ADR-0003, L1.
@Suite struct ContractUsabilityTests {
  static let sourceID = SourceID(rawValue: "probe")
  static let form = AuthForm(
    id: "form-1",
    fields: [
      AuthField(kind: .phoneNumber, detail: nil),
      AuthField(kind: .oneTimeCode, detail: "Sent to the app"),
    ])
  static let collection = MediaCollection(
    key: CollectionKey(rawValue: "probe:book"), ref: CollectionRef(rawValue: "book"),
    title: "A book", trackCount: 1)
  static let track = MediaTrack(
    key: TrackKey(rawValue: "probe:book/1"), ref: TrackRef(rawValue: "book/1"),
    revision: TrackRevision(rawValue: "r1"), title: "Chapter 1", fileName: "chapter-1.mp3",
    mimeType: "audio/mpeg", byteSize: 10, duration: .seconds(3))
  static let bytes = Data([0, 1, 2, 3, 4, 5, 6, 7, 8, 9])

  /// Every case of `SourceError`, those with values both with and without them.
  static let errors: [SourceError] = [
    .unsupportedLocator, .notFound, .accessDenied, .authorizationRequired,
    .rejected(.password), .rateLimited(retryAfter: .seconds(30)), .rateLimited(retryAfter: nil),
    .network, .contentChanged, .invalidRequest, .cancelled, .failed(code: "probe-42"),
  ]

  static func probe(failure: SourceError? = nil, readFailure: SourceError? = nil) -> ProbeSource {
    ProbeSource(
      id: sourceID, capabilities: SourceCapabilities(listsCollections: true),
      state: .needsAuthorization(form), collection: collection, track: track,
      stream: ProbeStream(
        revision: track.revision, mimeType: track.mimeType, bytes: bytes, failure: readFailure),
      failure: failure)
  }

  @Test func everyMethodOfASourceAndAStreamAnswersThroughTheExistentials() async {
    let probe = Self.probe()
    let source: any MediaSource = probe

    #expect(source.id == Self.sourceID)
    #expect(source.capabilities == SourceCapabilities(listsCollections: true))
    var states: [SourceState] = []
    for await state in source.states() { states.append(state) }
    #expect(states == [.needsAuthorization(Self.form)])

    do throws(SourceError) {
      try await source.submit([.phoneNumber: "+0000", .oneTimeCode: "12345"], to: Self.form.id)
      try await source.signOut()
      let located = try await source.collection(at: "probe://book")
      let found = try await source.collection(Self.collection.ref)
      let listed = try await source.collections()
      let tracks = try await source.tracks(in: Self.collection.ref)
      let stream: any MediaStream = try await source.open(Self.track.ref)
      let first = try await stream.read(at: 0, maxLength: 4)
      let last = try await stream.read(at: 8, maxLength: 4)
      let end = try await stream.read(at: 10, maxLength: 4)

      #expect(located == Self.collection)
      #expect(found == Self.collection)
      #expect(listed == [Self.collection])
      #expect(tracks == [Self.track])
      #expect(stream.size == 10)
      #expect(stream.revision == TrackRevision(rawValue: "r1"))
      #expect(stream.mimeType == "audio/mpeg")
      #expect(first == Data([0, 1, 2, 3]))
      #expect(last == Data([8, 9]))
      #expect(end == Data())
    } catch {
      Issue.record("The probe threw \(error)")
    }

    let submitted = await probe.submitted
    let signOuts = await probe.signOuts
    #expect(submitted == ["form-1": [.phoneNumber: "+0000", .oneTimeCode: "12345"]])
    #expect(signOuts == 1)
  }

  @Test(arguments: errors) func everyMethodOfASourceThrowsItsSourceError(_ error: SourceError)
    async
  {
    let source: any MediaSource = Self.probe(failure: error)
    var errors: [SourceError?] = []

    errors.append(await caught { () async throws(SourceError) in try await source.signOut() })
    errors.append(
      await caught { () async throws(SourceError) in
        try await source.submit([.password: "not-the-password"], to: "form-1")
      })
    errors.append(
      await caught { () async throws(SourceError) in
        _ = try await source.collection(at: "probe://book")
      })
    errors.append(
      await caught { () async throws(SourceError) in
        _ = try await source.collection(Self.collection.ref)
      })
    errors.append(
      await caught { () async throws(SourceError) in _ = try await source.collections() })
    errors.append(
      await caught { () async throws(SourceError) in
        _ = try await source.tracks(in: Self.collection.ref)
      })
    errors.append(
      await caught { () async throws(SourceError) in _ = try await source.open(Self.track.ref) })

    #expect(errors == Array(repeating: error, count: 7))
  }

  @Test(arguments: errors) func aReadOfAStreamThrowsItsSourceError(_ error: SourceError) async {
    let source: any MediaSource = Self.probe(readFailure: error)

    do throws(SourceError) {
      let stream: any MediaStream = try await source.open(Self.track.ref)
      let readError = await caught { () async throws(SourceError) in
        _ = try await stream.read(at: 0, maxLength: 1)
      }
      #expect(readError == error)
    } catch {
      Issue.record("Opening the probe threw \(error)")
    }
  }

  @Test func theCaughtErrorIsASourceErrorThatCanBeMatchedByCase() async {
    let source: any MediaSource = Self.probe(failure: .rateLimited(retryAfter: .seconds(5)))

    do throws(SourceError) {
      _ = try await source.collections()
      Issue.record("The probe returned a value")
    } catch .rateLimited(let retryAfter) {
      #expect(retryAfter == .seconds(5))
    } catch {
      Issue.record("The probe threw \(error)")
    }
  }

  /// The error the body threw, or nil. The body may throw only a `SourceError`, and the result is
  /// that error as it is, with no cast.
  private func caught(_ body: () async throws(SourceError) -> Void) async -> SourceError? {
    do throws(SourceError) {
      try await body()
      return nil
    } catch {
      let sourceError: SourceError = error
      return sourceError
    }
  }
}
