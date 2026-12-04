import ContractSuite
import Foundation
import SourceAPI
import Testing

@testable import SourceFake

/// The contract suite on a `FakeSource`, the optional cases included (spec E-02, C4;
/// `docs/architecture/CONTRACTS.md`, "The contract suite"). One parameterized test runs the list
/// for the fake's fixture, so a failed case shows by its name (ADR-0003, L2). The fixture's
/// sources have a sign-in script and are signed in, and its replace hook changes the content of
/// the sample with the control of the fake.
@Suite(.timeLimit(.minutes(1))) struct FakeContractTests {
  @Test(arguments: MediaSourceContract.cases(for: FakeContractTests.fixture))
  func theFakeSourcePasses(_ contractCase: ContractCase) async throws {
    try await contractCase.run(on: Self.fixture)
  }

  /// The fake source gives every part of a fixture, so it runs every case (C4).
  @Test func theListForTheFakesFixtureIsTheWholeList() {
    #expect(
      MediaSourceContract.cases(for: Self.fixture).map(\.name)
        == MediaSourceContract.cases.map(\.name))
    #expect(!MediaSourceContract.cases.isEmpty)
  }

  /// The fixture says of the catalog what the catalog holds: the sizes, and the bytes of the
  /// sample, which `FakeReadTests` proves the source serves.
  @Test func theFixtureSaysWhatTheCatalogHolds() throws {
    let book = try #require(Self.catalog.books.first)
    #expect(Self.fixture.collection.title == book.title)
    #expect(
      Self.fixture.collection.tracks
        == book.tracks.map {
          ExpectedTrack(title: $0.title, fileName: $0.fileName, byteSize: $0.content.byteSize)
        })
    let sound = try TestSound.bytes()
    let sample = book.tracks[Self.fixture.sampleTrackIndex].content
    let period = Int(sample.period)
    #expect(sample.repeats == 2)
    #expect(Int64(Self.fixture.sampleContent.count) == sample.byteSize)
    #expect(Self.fixture.sampleContent.prefix(period) == sound.prefix(period))
    #expect(Self.fixture.sampleContent.suffix(period) == sound.prefix(period))
  }

  /// The fixture's sources are signed in with its script, and the script of the fixture is the
  /// one of the fake: its forms, its answers, and a wrong answer the fake rejects.
  @Test func theFixturesSourceIsSignedInWithTheScriptOfTheFixture() async throws {
    let source = try #require(await Self.fixture.makeSource() as? FakeSource)
    var states = source.states().makeAsyncIterator()
    #expect(await states.next() == .ready)

    let script = try #require(Self.fixture.signInScript)
    #expect(
      script.steps
        == Self.signIn.steps.map {
          SignInScript.Step(fields: $0.form.fields.map(\.kind), answers: $0.answers)
        })
    let wrong = script.wrongAnswer
    #expect(Self.signIn.steps[wrong.step].answers[wrong.kind] != wrong.value)
  }

  /// The hook of the fixture gives the sample new content in the source it is handed, and
  /// returns the bytes the source then serves.
  @Test func theReplaceHookChangesTheContentOfTheSample() async throws {
    let source = try #require(await Self.fixture.makeSource() as? FakeSource)
    let hook = try #require(Self.fixture.replaceSampleTrack)
    let before = try await source.open(Self.sampleRef)

    let replaced = await hook(source)

    let after = try await source.open(Self.sampleRef)
    #expect(after.revision != before.revision)
    #expect(replaced != Self.fixture.sampleContent)
    #expect(Int64(replaced.count) == after.size)
    #expect(try await after.read(at: 0, maxLength: replaced.count) == replaced)
  }

  // MARK: - The fixture

  /// A test catalog, not the standard one: a book of a few short tracks, listed in an order that
  /// is neither the order of their titles nor of their identifiers, one of them without a file
  /// name; and a book without a track.
  static let catalog = FakeCatalog(books: [
    FakeCatalog.Book(
      id: "contract", title: "Contract book",
      tracks: [
        FakeCatalog.Track(
          id: "one", title: "Chapter one", fileName: "01-one.mp3", mimeType: "audio/mpeg",
          content: FakeCatalog.Content(frames: 3)),
        FakeCatalog.Track(
          id: "two", title: "Chapter two", fileName: "02-two.mp3", mimeType: "audio/mpeg",
          content: FakeCatalog.Content(frames: 5, repeats: 2)),
        FakeCatalog.Track(
          id: "three", title: "Chapter three", fileName: nil, mimeType: nil,
          content: FakeCatalog.Content(frames: 1)),
      ]),
    FakeCatalog.Book(id: "silent", title: "Silent book", tracks: []),
  ])

  /// The whole content of "Chapter two": the first 5 frames of the test sound, twice. Empty when
  /// the bundle lacks the test sound, which `TestSoundTests` reports.
  static let sampleContent: Data = {
    let frames = (try? TestSound.bytes())?.prefix(5 * FakeCatalog.Content.frameSize) ?? Data()
    return frames + frames
  }()

  /// The ref of the sample, "Chapter two".
  static let sampleRef = TrackRef(rawValue: "contract/two")

  /// The content the replace hook gives the sample: 7 frames once, 1,344 bytes, which differ
  /// from the old bytes from byte 960 on.
  static let replacedContent = FakeCatalog.Content(frames: 7)

  /// A sign-in of two forms, the second with two fields.
  static let signIn = FakeSignIn(steps: [
    FakeSignIn.Step(
      form: AuthForm(id: "phone", fields: [AuthField(kind: .phoneNumber, detail: nil)]),
      answers: [.phoneNumber: "+10000000000"]),
    FakeSignIn.Step(
      form: AuthForm(
        id: "code",
        fields: [
          AuthField(kind: .oneTimeCode, detail: "Sent to the other device"),
          AuthField(kind: .password, detail: nil),
        ]),
      answers: [.oneTimeCode: "24680", .password: "tom"]),
  ])

  /// A source with the sign-in script, signed in before it is handed over: the fixture makes
  /// sources that are `ready`.
  static func signedInSource() async -> FakeSource {
    let source = FakeSource(id: SourceID(rawValue: "fake"), catalog: catalog, signIn: signIn)
    for step in signIn.steps {
      try? await source.submit(step.answers, to: step.form.id)
    }
    return source
  }

  static let fixture = ContractFixture(
    makeSource: { await signedInSource() },
    storageKind: "fake",
    collection: ExpectedCollection(
      locator: "fake://contract", title: "Contract book",
      tracks: [
        ExpectedTrack(title: "Chapter one", fileName: "01-one.mp3", byteSize: 576),
        ExpectedTrack(title: "Chapter two", fileName: "02-two.mp3", byteSize: 1_920),
        ExpectedTrack(title: "Chapter three", fileName: nil, byteSize: 192),
      ]),
    sampleTrackIndex: 1,
    sampleContent: sampleContent,
    notALocator: "https://example.com/contract",
    missingLocator: "fake://missing",
    missingCollection: CollectionRef(rawValue: "missing"),
    missingTrack: TrackRef(rawValue: "contract/missing"),
    emptyCollectionLocator: "fake://silent",
    replaceSampleTrack: { source in
      guard let fake = source as? FakeSource,
        (try? fake.changeContent(of: sampleRef, to: replacedContent)) != nil
      else {
        return Data()
      }
      return (try? TestSound.bytes())?.prefix(Int(replacedContent.byteSize)) ?? Data()
    },
    signInScript: SignInScript(
      steps: signIn.steps.map {
        SignInScript.Step(fields: $0.form.fields.map(\.kind), answers: $0.answers)
      },
      wrongAnswer: SignInScript.WrongAnswer(step: 1, kind: .oneTimeCode, value: "13579")))
}
