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
        "A collection and a track that are gone | [MS-16, MS-20]",
        "A collection without audio (optional) | [MS-16]",
      ])
    let needs: [FixturePart?] = Array(repeating: nil, count: 8) + [.collectionWithoutAudio]
    #expect(MediaSourceContract.cases.map(\.needs) == needs)
  }

  @Test func aCaseShowsAndIsKnownByItsName() {
    for contractCase in MediaSourceContract.cases {
      #expect(String(describing: contractCase) == contractCase.name)
      #expect(contractCase.id == contractCase.name)
    }
    #expect(Set(MediaSourceContract.cases.map(\.id)).count == MediaSourceContract.cases.count)
  }

  @Test func aFixtureWithoutACollectionWithoutAudioLeavesOutTheCaseThatNeedsIt() {
    let all = MediaSourceContract.cases.map(\.name)
    let fixture = Self.fixture(fault: nil, emptyCollection: false)

    #expect(fixture.optionalParts.isEmpty)
    #expect(
      MediaSourceContract.cases(for: fixture).map(\.name)
        == all.filter { $0 != "A collection without audio (optional)" })
  }

  @Test func aFixtureWithEveryOptionalPartRunsTheWholeList() {
    let fixture = Self.fixture(fault: nil, everyOptionalPart: true)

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
      "A second instance accepts the refs of the first": [.id2]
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

  @Test(arguments: Fault.allCases)
  func everyOtherCasePassesOnTheFaultySource(_ fault: Fault) async {
    let fixture = Self.fixture(fault: fault)
    let others = MediaSourceContract.cases(for: fixture).filter { $0.name != fault.brokenCase }

    #expect(others.count == MediaSourceContract.cases.count - 1)
    for contractCase in others {
      do {
        try await contractCase.run(on: fixture)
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

  /// The fixture of `catalog`, each instance of its source behind `fault`.
  static func fixture(
    fault: Fault?, emptyCollection: Bool = true, everyOptionalPart: Bool = false
  ) -> ContractFixture {
    ContractFixture(
      makeSource: {
        FaultySource(
          inner: FakeSource(id: SourceID(rawValue: "fake"), catalog: catalog), fault: fault)
      },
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
      emptyCollectionLocator: emptyCollection || everyOptionalPart ? "fake://silent" : nil,
      replaceSampleTrack: everyOptionalPart ? { @Sendable _ in Data() } : nil,
      signInScript: everyOptionalPart
        ? SignInScript(
          steps: [SignInScript.Step(fields: [.password], answers: [.password: "right"])],
          wrongAnswer: SignInScript.WrongAnswer(step: 0, kind: .password, value: "wrong"))
        : nil)
  }
}
