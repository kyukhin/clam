import Foundation
import SourceAPI

/// One case of the contract suite: a row of the table in `docs/architecture/CONTRACTS.md`, "The
/// contract suite". It runs on a fixture and throws a `ContractViolation` when the source breaks a
/// rule. A test target runs it and turns a violation into a failure (ADR-0003, L2).
public struct ContractCase: Sendable, Identifiable, CustomStringConvertible {
  /// The body of a case: it makes the sources it needs from the fixture.
  typealias Body = @Sendable (ContractFixture) async throws(ContractViolation) -> Void

  /// The text of the row, by which a failed case shows.
  public let name: String
  /// The rules of the row.
  public let rules: [ContractRule]
  /// The optional part of the fixture the case needs, or nil when it needs none.
  public let needs: FixturePart?
  private let body: Body

  init(_ name: String, rules: [ContractRule], needs: FixturePart? = nil, body: @escaping Body) {
    self.name = name
    self.rules = rules
    self.needs = needs
    self.body = body
  }

  /// The name: a parameterized test shows the case by it, and can run it again by it.
  public var id: String { name }

  public var description: String { name }

  /// True when `fixture` gives what the case needs.
  public func runs(with fixture: ContractFixture) -> Bool {
    needs.map(fixture.optionalParts.contains) ?? true
  }

  /// Runs the case on `fixture`. It returns when the source holds the rules of the case, and
  /// throws the first violation it finds otherwise.
  public func run(on fixture: ContractFixture) async throws(ContractViolation) {
    try await body(fixture)
  }
}

/// The contract suite: the cases every source has to pass (ADR-0003; spec E-02, "The contract
/// suite").
public enum MediaSourceContract {
  /// How long "at once" may take, for MS-7: long enough for a busy test machine, and short enough
  /// that a stream that never yields fails the run instead of stopping it.
  public static let atOnce: Duration = .seconds(5)

  /// Every case, in the order of the table.
  public static let cases: [ContractCase] = [
    ContractCase(
      "Every caller of `states()` gets the current state at once", rules: [.ms7],
      body: FindingCases.everyCallerGetsTheCurrentState),
    ContractCase(
      "The locator resolves to the same key every time, and `collection(_:)` accepts its ref",
      rules: [.ms12, .ms13, .id1], body: FindingCases.theLocatorResolves),
    ContractCase(
      "A text that is no locator; a locator with nothing behind it", rules: [.ms12],
      body: FindingCases.locatorsWithNothingBehindThem),
    ContractCase(
      "`collections()` follows the capability", rules: [.ms14],
      body: FindingCases.collectionsFollowTheCapability),
    ContractCase(
      "The tracks are the expected ones, complete, in the order of the storage, with titles",
      rules: [.ms16, .ms17, .ms19], body: FindingCases.theTracksAreTheExpectedOnes),
    ContractCase(
      "Keys are unique, and equal in a second listing and in a second instance",
      rules: [.id1, .id2], body: IdentityCases.keysAreUniqueAndLasting),
    ContractCase(
      "A second instance accepts the refs of the first", rules: [.id6],
      body: IdentityCases.aSecondInstanceAcceptsTheRefs),
    ContractCase(
      "`open` reports the size of the file and the revision of the listing", rules: [.ms20],
      body: ReadingCases.openReportsTheSizeAndTheRevision),
    ContractCase(
      "Reading from the first byte to the last gives the file", rules: [.ms21],
      body: ReadingCases.readingGivesTheFile),
    ContractCase(
      "Reads at chosen offsets, in any order and at the same time, give the right bytes",
      rules: [.ms1, .ms23], body: ReadingCases.readsInAnyOrderAtTheSameTime),
    ContractCase(
      "A range outside the file", rules: [.ms22], body: ReadingCases.aRangeOutsideTheFile),
    ContractCase(
      "A collection and a track that are gone", rules: [.ms16, .ms20],
      body: FindingCases.aCollectionAndATrackThatAreGone),
    ContractCase(
      "A call from a cancelled task", rules: [.ms4], body: CallCases.aCallFromACancelledTask),
    ContractCase(
      "A collection without audio (optional)", rules: [.ms16], needs: .collectionWithoutAudio,
      body: FindingCases.aCollectionWithoutAudio),
    ContractCase(
      "The file is replaced (optional)", rules: [.ms24, .id4, .id5], needs: .replaceHook,
      body: ReadingCases.theFileIsReplaced),
    ContractCase(
      "The sign-in script (optional)", rules: [.ms9, .ms10, .ms11], needs: .signInScript,
      body: CallCases.theSignInScript),
  ]

  /// The cases that run on `fixture`, in the order of the table: every case, except those that
  /// need an optional part the fixture does not give. A test target runs this list.
  public static func cases(for fixture: ContractFixture) -> [ContractCase] {
    cases.filter { $0.runs(with: fixture) }
  }
}
