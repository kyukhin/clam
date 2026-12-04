import ContractSuite
import Foundation
import SourceAPI
import SourceFake
import Testing

/// The suite judged on sources that each break one rule (spec E-02, C3): the case of the rule
/// finds the fault and names the rule, every other case passes on that source, and every case
/// passes on the same sources without a fault. `docs/architecture/CONTRACTS.md`, "The contract
/// suite".
@Suite struct ContractSuiteTests {
  // MARK: - The list

  @Test func theListHoldsTheCasesOfTheTableInItsOrder() {
    let rows = MediaSourceContract.cases.map { "\($0.name) | \($0.rules)" }
    #expect(
      rows == [
        "Every caller of `states()` gets the current state at once | [MS-7]",
        "The locator resolves to the same key every time, and `collection(_:)` accepts its ref"
          + " | [MS-12, MS-13, ID-1]",
        "A text that is no locator; a locator with nothing behind it | [MS-12]",
        "`collections()` follows the capability | [MS-14]",
        "The tracks are the expected ones, complete, in the order of the storage, with titles"
          + " | [MS-16, MS-17, MS-19]",
        "Keys are unique, and equal in a second listing and in a second instance | [ID-1, ID-2]",
        "A second instance accepts the refs of the first | [ID-6]",
        "`open` reports the size of the file and the revision of the listing | [MS-20]",
        "Reading from the first byte to the last gives the file | [MS-21]",
        "Reads at chosen offsets, in any order and at the same time, give the right bytes"
          + " | [MS-1, MS-23]",
        "A range outside the file | [MS-22]",
        "A collection and a track that are gone | [MS-16, MS-20]",
        "A call from a cancelled task | [MS-4]",
        "A collection without audio (optional) | [MS-16]",
        "The file is replaced (optional) | [MS-24, ID-4, ID-5]",
        "The sign-in script (optional) | [MS-9, MS-10, MS-11]",
      ])
    let needs: [FixturePart?] =
      Array(repeating: nil, count: 13) + [.collectionWithoutAudio, .replaceHook, .signInScript]
    #expect(MediaSourceContract.cases.map(\.needs) == needs)
  }

  @Test func aCaseShowsAndIsKnownByItsName() {
    for contractCase in MediaSourceContract.cases {
      #expect(String(describing: contractCase) == contractCase.name)
      #expect(contractCase.id == contractCase.name)
    }
    #expect(Set(MediaSourceContract.cases.map(\.id)).count == MediaSourceContract.cases.count)
  }

  @Test(arguments: FixturePart.allCases)
  func aFixtureWithoutAnOptionalPartLeavesOutOnlyTheCaseThatNeedsIt(_ part: FixturePart) {
    let all = MediaSourceContract.cases.map(\.name)
    let fixture = Self.fixture(fault: nil, without: part)
    let needing: [FixturePart: String] = [
      .collectionWithoutAudio: "A collection without audio (optional)",
      .replaceHook: "The file is replaced (optional)",
      .signInScript: "The sign-in script (optional)",
    ]

    #expect(fixture.optionalParts == Set(FixturePart.allCases).subtracting([part]))
    #expect(
      MediaSourceContract.cases(for: fixture).map(\.name) == all.filter { $0 != needing[part] })
  }

  @Test func aFixtureWithEveryOptionalPartRunsTheWholeList() {
    let fixture = Self.fixture(fault: nil)

    #expect(fixture.optionalParts == Set(FixturePart.allCases))
    #expect(
      MediaSourceContract.cases(for: fixture).map(\.name)
        == MediaSourceContract.cases.map(\.name))
  }

  @Test func aViolationSaysTheRuleAndWhatTheCaseSaw() {
    let violation = ContractViolation(.ms17, "tracks(in:) lists another order")
    #expect(String(describing: violation) == "MS-17: tracks(in:) lists another order")
    #expect(ContractRule.allCases.map(\.description).allSatisfy { $0.contains("-") })
  }

  // MARK: - The faults

  /// Every rule of a row has a fault that its case finds. A case also names a rule outside its
  /// row when a call on its way breaks that rule; those are listed here, each with its fault.
  @Test func everyRuleOfEveryCaseHasAFault() {
    let alsoNamed: [String: Set<ContractRule>] = [
      "A second instance accepts the refs of the first": [.id2],
      "A range outside the file": [.ms21],
      "The file is replaced (optional)": [.ms20, .ms21],
    ]
    let names = Set(MediaSourceContract.cases.map(\.name))
    #expect(Set(Fault.allCases.map(\.brokenCase)) == names)
    #expect(Set(alsoNamed.keys).isSubset(of: names))
    for contractCase in MediaSourceContract.cases {
      let rules = Set(
        Fault.allCases.filter { $0.brokenCase == contractCase.name }.map(\.rule))
      #expect(
        rules == Set(contractCase.rules).union(alsoNamed[contractCase.name] ?? []),
        "the faults of \(contractCase.name)")
    }
  }

  @Test(arguments: Fault.allCases)
  func theCaseOfTheFaultFindsItAndNamesItsRule(_ fault: Fault) async throws {
    let fixture = Self.fixture(fault: fault)
    let contractCase = try #require(
      MediaSourceContract.cases(for: fixture).first { $0.name == fault.brokenCase })

    let violation = await #expect(throws: ContractViolation.self) {
      try await contractCase.run(on: fixture)
    }

    #expect(violation?.rule == fault.rule, "\(String(describing: violation))")
  }

  /// Each case runs on a fixture of its own, as in the test of the case of the fault, so that the
  /// instances one case makes do not count for another.
  @Test(arguments: Fault.allCases)
  func everyOtherCasePassesOnTheFaultySource(_ fault: Fault) async {
    let others = MediaSourceContract.cases(for: Self.fixture(fault: fault)).filter {
      $0.name != fault.brokenCase
    }

    #expect(others.count == MediaSourceContract.cases.count - 1)
    for contractCase in others {
      do {
        try await contractCase.run(on: Self.fixture(fault: fault))
      } catch {
        Issue.record("\(contractCase.name): \(error)")
      }
    }
  }

  @Test func everyCasePassesOnTheSameSourceWithoutAFault() async {
    let fixture = Self.fixture(fault: nil)

    #expect(MediaSourceContract.cases(for: fixture).count == MediaSourceContract.cases.count)
    for contractCase in MediaSourceContract.cases(for: fixture) {
      do {
        try await contractCase.run(on: fixture)
      } catch {
        Issue.record("\(contractCase.name): \(error)")
      }
    }
  }

  /// MS-21 lets a read return fewer bytes than asked: a source whose every read returns at most
  /// 100 bytes breaks no rule, and every case passes on it.
  @Test func everyCasePassesOnASourceThatReturnsFewerBytesThanAsked() async {
    let fixture = Self.fixture(fault: nil, shortReads: true)

    #expect(MediaSourceContract.cases(for: fixture).count == MediaSourceContract.cases.count)
    for contractCase in MediaSourceContract.cases(for: fixture) {
      do {
        try await contractCase.run(on: fixture)
      } catch {
        Issue.record("\(contractCase.name): \(error)")
      }
    }
  }

  // MARK: - Reads at the same time

  /// AC4: the case of reads at the same time has every read of its task group under way at once.
  /// The gate of the fake source holds the reads, and the test opens it only when all twelve
  /// wait there: six ranges of the sample of 768 bytes, each twice. Then the case reads them once
  /// more, one after the other, and passes.
  @Test(.timeLimit(.minutes(1)))
  func theReadsAtTheSameTimeAreAllUnderWayTogether() async throws {
    let fake = FakeSource(id: SourceID(rawValue: "fake"), catalog: Self.catalog)
    let fixture = Self.fixture { fake }
    let contractCase = try #require(
      MediaSourceContract.cases.first {
        $0.name
          == "Reads at chosen offsets, in any order and at the same time, give the right bytes"
      })
    fake.closeGate(for: .read)

    let run = Task { await Self.violation(of: contractCase, on: fixture) }
    do {
      try await fake.waitUntilWaiting(12, for: .read)
    } catch {
      Issue.record("the twelve reads were not under way together before the time limit")
    }
    let waiting = fake.waitingCallCount(for: .read)
    fake.openGate(for: .read)
    let violation = await run.value

    #expect(waiting == 12)
    #expect(violation == nil, "\(String(describing: violation))")
    #expect(fake.reads.count == 24)
    #expect(fake.reads.allSatisfy { if case .returned = $0.outcome { true } else { false } })
  }

  /// The violation `contractCase` throws on `fixture`, or nil when it passes.
  static func violation(of contractCase: ContractCase, on fixture: ContractFixture) async
    -> ContractViolation?
  {
    do {
      try await contractCase.run(on: fixture)
      return nil
    } catch {
      return error
    }
  }

  // MARK: - The fixture

  /// A book of three short tracks, listed in an order that is neither the order of their titles
  /// nor of their file names, and a book without a track.
  static let catalog = FakeCatalog(books: [
    FakeCatalog.Book(
      id: "book", title: "The book",
      tracks: [
        FakeCatalog.Track(
          id: "c", title: "Gamma", fileName: "gamma.mp3", mimeType: "audio/mpeg",
          content: FakeCatalog.Content(frames: 3)),
        FakeCatalog.Track(
          id: "a", title: "Alpha", fileName: "alpha.mp3", mimeType: "audio/mpeg",
          content: FakeCatalog.Content(frames: 2, repeats: 2)),
        FakeCatalog.Track(
          id: "b", title: "Beta", fileName: nil, mimeType: nil,
          content: FakeCatalog.Content(frames: 1)),
      ]),
    FakeCatalog.Book(id: "silent", title: "Silent", tracks: []),
  ])

  /// The whole content of "Alpha": the first 2 frames of the test sound, twice.
  static let sampleContent: Data = {
    let frames = (try? TestSound.bytes())?.prefix(2 * FakeCatalog.Content.frameSize) ?? Data()
    return frames + frames
  }()

  /// The ref of the sample, "Alpha".
  static let sampleRef = TrackRef(rawValue: "book/a")

  /// The content the replace hook gives the sample: 3 frames once, 576 bytes, which differ from
  /// the old bytes from byte 384 on.
  static let replacedContent = FakeCatalog.Content(frames: 3)

  /// A sign-in of two forms, the second with two fields.
  static let signIn = FakeSignIn(steps: [
    FakeSignIn.Step(
      form: AuthForm(id: "phone", fields: [AuthField(kind: .phoneNumber, detail: nil)]),
      answers: [.phoneNumber: "+10000000000"]),
    FakeSignIn.Step(
      form: AuthForm(
        id: "code",
        fields: [
          AuthField(kind: .oneTimeCode, detail: nil), AuthField(kind: .password, detail: nil),
        ]),
      answers: [.oneTimeCode: "24680", .password: "tom"]),
  ])

  /// A fake source over `catalog` with the sign-in script, signed in: the fixture makes sources
  /// that are `ready`.
  static func signedInSource() async -> FakeSource {
    let source = FakeSource(id: SourceID(rawValue: "fake"), catalog: catalog, signIn: signIn)
    for step in signIn.steps {
      try? await source.submit(step.answers, to: step.form.id)
    }
    return source
  }

  /// The fixture of `catalog`, each instance of its source signed in and behind `fault`, with
  /// every optional part but `missing`.
  static func fixture(
    fault: Fault?, without missing: FixturePart? = nil, shortReads: Bool = false
  ) -> ContractFixture {
    let instances = Counter()
    return fixture(without: missing) {
      FaultySource(
        inner: await signedInSource(), fault: fault, number: await instances.next(),
        shortReads: shortReads)
    }
  }

  /// The fixture of `catalog` whose sources `makeSource` makes, with every optional part but
  /// `missing`.
  static func fixture(
    without missing: FixturePart? = nil, makeSource: @escaping ContractFixture.MakeSource
  ) -> ContractFixture {
    ContractFixture(
      makeSource: makeSource,
      storageKind: "fake",
      collection: ExpectedCollection(
        locator: "fake://book", title: "The book",
        tracks: [
          ExpectedTrack(title: "Gamma", fileName: "gamma.mp3", byteSize: 576),
          ExpectedTrack(title: "Alpha", fileName: "alpha.mp3", byteSize: 768),
          ExpectedTrack(title: "Beta", fileName: nil, byteSize: 192),
        ]),
      sampleTrackIndex: 1,
      sampleContent: sampleContent,
      notALocator: "https://example.com/book",
      missingLocator: "fake://missing",
      missingCollection: CollectionRef(rawValue: "missing"),
      missingTrack: TrackRef(rawValue: "book/missing"),
      emptyCollectionLocator: missing == .collectionWithoutAudio ? nil : "fake://silent",
      replaceSampleTrack: missing == .replaceHook ? nil : replaceSample,
      signInScript: missing == .signInScript
        ? nil
        : SignInScript(
          steps: signIn.steps.map {
            SignInScript.Step(fields: $0.form.fields.map(\.kind), answers: $0.answers)
          },
          wrongAnswer: SignInScript.WrongAnswer(step: 0, kind: .phoneNumber, value: "+19999999999")
        ))
  }

  /// The replace hook: "Alpha" gets `replacedContent` in the fake source that `source` is, or
  /// holds; it returns the new bytes.
  @Sendable static func replaceSample(in source: any MediaSource) async -> Data {
    guard let fake = (source as? FaultySource)?.inner ?? source as? FakeSource,
      (try? fake.changeContent(of: sampleRef, to: replacedContent)) != nil
    else {
      return Data()
    }
    return (try? TestSound.bytes())?.prefix(Int(replacedContent.byteSize)) ?? Data()
  }
}
