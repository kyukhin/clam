import Foundation
import Testing

@testable import ClamChecksCore

/// AC1, AC2, AC5 and AC6 of #75 and C5 of the spec of E-01, and C2 of the spec of E-02 (#100),
/// the cases about targets: they run on
/// the stored fixture packages under `Fixtures/Boundaries`. Each folder is a small repository tree
/// that a test copies into a temporary git repository; a test that needs another case changes the
/// copy.
@Suite struct BoundariesCheckTests {
  private static let ownLine = ": boundaries: "

  /// The outcome of the check on a stored fixture, made once for every test that only reads it.
  private static func outcome(of fixture: String) -> Result<TemporaryRepository.Outcome, any Error>
  {
    Result {
      let repository = try TemporaryRepository()
      try BoundaryFixtures.install(fixture, into: repository)
      return repository.run(["boundaries"])
    }
  }

  private static let targetsRun = outcome(of: "targets")

  private func targetsLines() throws -> [String] {
    let outcome = try Self.targetsRun.get()
    #expect(outcome.standardError == "")
    #expect(outcome.status == 1)
    return outcome.lines
  }

  private func cleanRepository() throws -> TemporaryRepository {
    let repository = try TemporaryRepository()
    try BoundaryFixtures.install("clean", into: repository)
    return repository
  }

  /// The lines of the check on `repository`, read with the given table.
  private func lines(table: LayerTable, in repository: TemporaryRepository) throws -> [String] {
    let git = try GitRepository.locate(
      from: repository.root, environment: repository.environment)
    return Violation.sortedForOutput(try BoundariesCheck(table: table).violations(in: git))
      .map(\.formatted)
  }

  private func replace(
    _ old: String, with new: String, in path: String, of repository: TemporaryRepository
  ) throws {
    let text = String(decoding: try repository.read(path), as: UTF8.self)
    try #require(text.contains(old), "\(old) is not in \(path)")
    try repository.write(path, text.replacingOccurrences(of: old, with: new))
  }

  private static let clamKit = "Packages/ClamKit/Package.swift"
  private static let probe = "Packages/Probe/Package.swift"

  // MARK: AC1: what fails

  @Test func aLibraryTargetThatDependsOnAConcreteSourceFails() throws {
    let found = try targetsLines().filter { $0.contains("target FeatureDirect ") }
    #expect(
      found == [
        Self.clamKit + Self.ownLine
          + "rule 1 of ADR-0002: target FeatureDirect depends on the concrete source SourceFake"
      ])
  }

  @Test func aLibraryTargetThatDependsOnAConcreteSourceThroughAnotherModuleFails() throws {
    let found = try targetsLines().filter { $0.contains("target FeatureThrough ") }
    #expect(
      found == [
        Self.clamKit + Self.ownLine
          + "rule 1 of ADR-0002: target FeatureThrough depends on the concrete source SourceFake "
          + "(through FeatureDirect)"
      ])
  }

  @Test func aLibraryTargetWithASkinInItsClosureFails() throws {
    let found = try targetsLines().filter { $0.contains("target FeatureSkin ") }
    #expect(
      found == [
        Self.clamKit + Self.ownLine
          + "rule 2 of ADR-0002: target FeatureSkin depends on the concrete skin SkinRetro"
      ])
  }

  @Test func aTestTargetThatUsesSourceTelegramAndIsNotItsTestTargetFails() throws {
    let found = try targetsLines().filter { $0.contains("FeatureTelegramTests") }
    #expect(
      found == [
        Self.probe + Self.ownLine
          + "rule 1 of ADR-0002: test target FeatureTelegramTests depends on the concrete source "
          + "SourceTelegram"
      ])
  }

  @Test func aTestTargetThatUsesASkinAndIsNotItsTestTargetFails() throws {
    let found = try targetsLines().filter { $0.contains("FeatureSkinTests") }
    #expect(
      found == [
        Self.probe + Self.ownLine
          + "rule 2 of ADR-0002: test target FeatureSkinTests depends on the concrete skin SkinRetro"
      ])
  }

  @Test func aTargetThatFitsNoRowFails() throws {
    let found = try targetsLines().filter { $0.contains("Mystery") }
    #expect(
      found == [
        Self.clamKit + Self.ownLine
          + "the layer table of ADR-0002: target Mystery fits no row; a new module gets its row "
          + "first"
      ])
  }

  @Test func aTestTargetOfAModuleThatFitsNoRowFails() throws {
    let repository = try cleanRepository()
    try replace(
      "    .testTarget(name: \"FeatureAboutTests\"",
      with: "    .testTarget(name: \"MysteryTests\", dependencies: [\"FeatureAbout\"]),\n"
        + "    .testTarget(name: \"FeatureAboutTests\"",
      in: Self.clamKit, of: repository)
    let outcome = repository.run(["boundaries"])
    #expect(outcome.status == 1)
    #expect(
      outcome.lines == [
        Self.clamKit + Self.ownLine
          + "the layer table of ADR-0002: test target MysteryTests fits no row; a new module gets "
          + "its row first"
      ])
  }

  @Test func theCasesThatFailAreTheOnlyOnesReported() throws {
    // The passing targets of the fixture are named in the next tests: `FeatureAboutTests`,
    // `FeatureFineTests` (uses `SourceFake`), `SourceTelegramTests`, `SkinRetro`, `SourceFake`.
    let found = try targetsLines()
    #expect(found.count == 7)
    for name in [
      "FeatureDirect", "FeatureThrough", "FeatureSkin", "FeatureTelegramTests", "FeatureSkinTests",
      "Mystery", "FeatureCloser",
    ] {
      #expect(found.filter { $0.contains(name) }.count >= 1, "\(name)")
    }
  }

  @Test func anImportOfAModuleThatIsInTheClosureButNotInTheRowFails() throws {
    // The manifest of `FeatureCloser` names `FeatureAbout`, so the build lets the import through
    // (ADR-0002, L2); the layer table does not.
    let found = try targetsLines().filter { $0.contains("FeatureCloser") }
    #expect(
      found == [
        "Packages/ClamKit/Sources/FeatureCloser/FeatureCloser.swift:2:8" + Self.ownLine
          + "rule 3 of ADR-0002: target FeatureCloser imports FeatureAbout, which the layer Phone "
          + "screens may not import"
      ])
  }

  @Test func theMessageOfATargetNamesTheManifestTheRuleTheTargetAndTheModule() throws {
    for line in try targetsLines() where line.hasPrefix("Packages/ClamKit/Package.swift") {
      #expect(line.contains(": boundaries: "))
      #expect(line.contains(" of ADR-0002: ") || line.contains("the layer table of ADR-0002"))
    }
  }

  // MARK: AC2: what passes

  @Test func aTestTargetThatUsesSourceFakePasses() throws {
    let found = try targetsLines()
    #expect(found.allSatisfy { !$0.contains("FeatureFineTests") })
  }

  @Test func sourceTelegramTestsWithSourceTelegramPasses() throws {
    #expect(try targetsLines().allSatisfy { !$0.contains("SourceTelegramTests") })
    #expect(try targetsLines().allSatisfy { !$0.hasPrefix("Packages/SourceTelegram/") })
  }

  @Test func aTestTargetThatImportsItsModuleAndWhatItsRowAllowsPasses() throws {
    #expect(try targetsLines().allSatisfy { !$0.contains("FeatureAboutTests") })
  }

  @Test func aCleanFixtureWithAModuleInEveryRowPasses() throws {
    let outcome = try Self.outcome(of: "clean").get()
    #expect(outcome.standardOutput == "")
    #expect(outcome.standardError == "")
    #expect(outcome.status == 0)
  }

  @Test func theCleanFixtureHasAModuleInEveryRowOfTheTable() throws {
    let repository = try cleanRepository()
    var names: Set<String> = []
    for manifest in [Self.clamKit, "Packages/SourceTelegram/Package.swift"] {
      let text = String(decoding: try repository.read(manifest), as: UTF8.self)
      for part in text.components(separatedBy: "name: \"").dropFirst() {
        names.insert(String(part.prefix { $0 != "\"" }))
      }
    }
    for row in LayerTable.adr0002.rows where row.layer != "Assembly" {
      let found = names.contains { name in
        row.modules.contains { LayerTable.adr0002.matches($0, module: name) }
          && LayerTable.adr0002.row(forModule: name)?.modules == row.modules
      }
      #expect(found, "\(row.layer): \(row.modules)")
    }
    #expect(FileManager.default.fileExists(atPath: repository.root + "/App/ClamApp.swift"))
  }

  // The exceptions are what lets the three test targets pass: without the exact name the same
  // targets fail.

  @Test func theTestTargetOfASkinFailsWithAnotherName() throws {
    let repository = try cleanRepository()
    try replace(
      "name: \"SkinRetroTests\"", with: "name: \"SkinRetroExtraTests\"", in: Self.clamKit,
      of: repository)
    let outcome = repository.run(["boundaries"])
    #expect(outcome.lines.count == 1)
    #expect(
      outcome.lines.first?.contains("rule 2 of ADR-0002: test target SkinRetroExtraTests") == true)
  }

  @Test func theTestTargetOfSourceTelegramFailsWithAnotherName() throws {
    let repository = try cleanRepository()
    try replace(
      "name: \"SourceTelegramTests\"", with: "name: \"SourceTelegramExtraTests\"",
      in: "Packages/SourceTelegram/Package.swift", of: repository)
    let outcome = repository.run(["boundaries"])
    #expect(outcome.lines.count == 1)
    #expect(
      outcome.lines.first?.contains("rule 1 of ADR-0002: test target SourceTelegramExtraTests")
        == true)
  }

  @Test func aLibraryTargetThatDependsOnSourceFakeFails() throws {
    let repository = try cleanRepository()
    try replace(
      "    .testTarget(name: \"SourceFakeTests\"",
      with: "    .target(name: \"FeatureProbe\", dependencies: [\"SourceFake\"]),\n"
        + "    .testTarget(name: \"SourceFakeTests\"",
      in: Self.clamKit, of: repository)
    let outcome = repository.run(["boundaries"])
    #expect(outcome.lines.count == 1)
    #expect(
      outcome.lines.first?.contains(
        "rule 1 of ADR-0002: target FeatureProbe depends on the concrete source SourceFake") == true
    )
  }

  // MARK: Rule 7

  @Test func aManifestOfClamKitThatNamesAnotherPackageOfPackagesFails() throws {
    let repository = try TemporaryRepository()
    try BoundaryFixtures.install("rule7", into: repository)
    let outcome = repository.run(["boundaries"])
    #expect(outcome.status == 1)
    #expect(outcome.standardError == "")
    #expect(
      outcome.lines == [
        Self.clamKit + Self.ownLine
          + "rule 7 of ADR-0002: the manifest of ClamKit names the package Packages/SourceTelegram"
      ])
  }

  @Test func theTelegramPackageMayNameClamKit() throws {
    // The clean fixture holds it: `Packages/SourceTelegram` names `../ClamKit`.
    let repository = try cleanRepository()
    let text = String(
      decoding: try repository.read("Packages/SourceTelegram/Package.swift"), as: UTF8.self)
    #expect(text.contains(".package(path: \"../ClamKit\")"))
    #expect(repository.run(["boundaries"]).status == 0)
  }

  @Test func theTelegramSourceMayNotDependOnContractSuiteButItsTestTargetMay() throws {
    // Rule 7: the test target of the Telegram package depends on `ClamKit` for `ContractSuite` as
    // well, as the clean fixture holds; the library target of that package may not.
    let repository = try cleanRepository()
    let manifest = "Packages/SourceTelegram/Package.swift"
    let suite = ".product(name: \"ContractSuite\", package: \"ClamKit\")"
    let text = String(decoding: try repository.read(manifest), as: UTF8.self)
    #expect(text.components(separatedBy: suite).count == 2, "one test target names it")
    let api = "[.product(name: \"SourceAPI\", package: \"ClamKit\")]"
    try replace(
      api, with: "[.product(name: \"SourceAPI\", package: \"ClamKit\"), \(suite)]",
      in: manifest, of: repository)
    let outcome = repository.run(["boundaries"])
    #expect(outcome.status == 1)
    #expect(
      outcome.lines == [
        manifest + Self.ownLine
          + "target SourceTelegram depends on ContractSuite, a module made for tests, and is no "
          + "test target"
      ])
  }

  // MARK: AC5: a module made for tests, with a table of the test

  private static let tableWithTestSupport = LayerTable(
    rows: LayerTable.adr0002.rows + [
      LayerRow(
        layer: "Test support", modules: [.exact("SupportKit")],
        mayImport: .only([.exact("SourceAPI")]), neverImportsFrameworks: [], deniedImports: [],
        madeForTests: true)
    ],
    concreteLayers: LayerTable.adr0002.concreteLayers,
    testExceptions: LayerTable.adr0002.testExceptions,
    frameworkRule: LayerTable.adr0002.frameworkRule)

  private func markedRepository() throws -> TemporaryRepository {
    let repository = try TemporaryRepository()
    try BoundaryFixtures.install("marked", into: repository)
    return repository
  }

  @Test func aLibraryTargetThatDependsOnAModuleMadeForTestsFails() throws {
    let found = try lines(table: Self.tableWithTestSupport, in: try markedRepository())
    let direct = found.filter { $0.contains("target FeatureUser ") }
    #expect(
      direct == [
        Self.clamKit + Self.ownLine
          + "target FeatureUser depends on SupportKit, a module made for tests, and is no test target"
      ])
    let through = found.filter { $0.contains("target FeatureViaUser ") }
    #expect(through.count == 1)
    #expect(through.first?.hasSuffix("(through FeatureUser)") == true)
  }

  @Test func aTestTargetThatDependsOnAModuleMadeForTestsPasses() throws {
    let found = try lines(table: Self.tableWithTestSupport, in: try markedRepository())
    #expect(found.count == 2, "only the two libraries")
    // `SourceAPITests` is the test target of a module whose row imports nothing.
    for name in ["SourceAPITests", "FeatureUserTests", "SupportKitTests"] {
      #expect(found.allSatisfy { !$0.contains(name) }, "\(name)")
    }
  }

  @Test func supportKitFitsNoRowOfTheTableOfTheRepositoryAndIsNotMarked() throws {
    // With the table of ADR-0002 the module has no row, and no target is reported for using it.
    let found = try lines(table: .adr0002, in: try markedRepository())
    #expect(found.allSatisfy { !$0.contains("made for tests") })
    #expect(found.contains { $0.contains("target SupportKit fits no row") })
  }

  // MARK: C2 of E-02: `ContractSuite`, with the table of the repository

  private static let contractSuiteRun = outcome(of: "contract-suite")

  private func contractSuiteLines() throws -> [String] {
    let outcome = try Self.contractSuiteRun.get()
    #expect(outcome.standardError == "")
    #expect(outcome.status == 1)
    return outcome.lines
  }

  @Test func aLibraryTargetThatDependsOnContractSuiteFails() throws {
    let found = try contractSuiteLines()
    #expect(
      found.filter { $0.contains("target FeatureSuite ") } == [
        Self.clamKit + Self.ownLine
          + "target FeatureSuite depends on ContractSuite, a module made for tests, and is no test "
          + "target"
      ])
    #expect(
      found.filter { $0.contains("target FeatureViaSuite ") } == [
        Self.clamKit + Self.ownLine
          + "target FeatureViaSuite depends on ContractSuite, a module made for tests, and is no "
          + "test target (through FeatureSuite)"
      ])
  }

  @Test func aLibraryTargetThatImportsContractSuiteFails() throws {
    // `LibraryCore` names only `SourceAPI` in its manifest; its file imports `ContractSuite`.
    #expect(
      try contractSuiteLines().filter { $0.contains("LibraryCore") } == [
        "Packages/ClamKit/Sources/LibraryCore/LibraryCore.swift:2:8" + Self.ownLine
          + "target LibraryCore imports ContractSuite, a module made for tests, and is no test target"
      ])
  }

  @Test func aTestTargetThatDependsOnContractSuiteAndImportsItPasses() throws {
    // `SourceAPITests` is the test target of a module whose row imports nothing; the UI tests
    // import it too.
    let found = try contractSuiteLines()
    #expect(found.count == 3, "only the three libraries")
    for name in ["SourceAPITests", "ContractSuiteTests", "UITests/", "target ContractSuite "] {
      #expect(found.allSatisfy { !$0.contains(name) }, "\(name)")
    }
  }

  @Test func theMarkIsWhatTheCasesOfContractSuiteTurnOn() throws {
    // The control: the same fixture, read with the table of the repository without the mark,
    // reports no library and refuses the test target whose row does not allow the module.
    let unmarked = LayerTable(
      rows: LayerTable.adr0002.rows.map { row in
        LayerRow(
          layer: row.layer, modules: row.modules, mayImport: row.mayImport,
          neverImportsFrameworks: row.neverImportsFrameworks, deniedImports: row.deniedImports,
          madeForTests: false)
      },
      concreteLayers: LayerTable.adr0002.concreteLayers,
      testExceptions: LayerTable.adr0002.testExceptions,
      frameworkRule: LayerTable.adr0002.frameworkRule)
    let repository = try TemporaryRepository()
    try BoundaryFixtures.install("contract-suite", into: repository)
    let found = try lines(table: unmarked, in: repository)
    #expect(found.allSatisfy { !$0.contains("made for tests") })
    #expect(found.allSatisfy { !$0.contains("FeatureSuite") && !$0.contains("FeatureViaSuite") })
    #expect(
      found.contains {
        $0.contains("test target SourceAPITests imports ContractSuite, which the layer Contract")
      })
  }

  // MARK: AC6: the files that are read

  @Test func aLibraryFileIsJudgedByTheRowOfItsTarget() throws {
    let repository = try cleanRepository()
    try repository.write(
      "Packages/ClamKit/Sources/LibraryCore/Extra.swift", "import Foundation\nimport SwiftUI\n")
    let outcome = repository.run(["boundaries"])
    #expect(outcome.status == 1)
    #expect(
      outcome.lines == [
        "Packages/ClamKit/Sources/LibraryCore/Extra.swift:2:8" + Self.ownLine
          + "rule 3 of ADR-0002: target LibraryCore imports the framework SwiftUI, which the layer "
          + "Core never imports"
      ])
  }

  @Test func aTestFileIsJudgedAsAFileOfATestTarget() throws {
    let repository = try cleanRepository()
    try repository.write(
      "Packages/ClamKit/Tests/FeatureAboutTests/Extra.swift",
      "import Testing\n\n@testable import SourceTelegram\n")
    let outcome = repository.run(["boundaries"])
    #expect(
      outcome.lines == [
        "Packages/ClamKit/Tests/FeatureAboutTests/Extra.swift:3:18" + Self.ownLine
          + "rule 1 of ADR-0002: test target FeatureAboutTests imports the concrete source "
          + "SourceTelegram"
      ])
  }

  @Test func theAppIsHeldToRule6AndNothingElse() throws {
    let repository = try cleanRepository()
    try repository.write(
      "App/Extra.swift", "import UIKit\n\n@_exported import Foundation\nimport CarPlay\n")
    let outcome = repository.run(["boundaries"])
    #expect(
      outcome.lines == [
        "App/Extra.swift:3:19" + Self.ownLine
          + "rule 6 of ADR-0002: the app target re-exports Foundation with @_exported import"
      ])
  }

  @Test func theUITestsAreHeldToRules1And2And6() throws {
    let repository = try cleanRepository()
    try repository.write(
      "UITests/Extra.swift",
      "import CarPlay\nimport SkinRetro\nimport SourceTelegram\n@_exported import XCTest\n")
    let outcome = repository.run(["boundaries"])
    #expect(outcome.status == 1)
    #expect(
      outcome.lines == [
        "UITests/Extra.swift:2:8" + Self.ownLine
          + "rule 2 of ADR-0002: the UI tests import the concrete skin SkinRetro",
        "UITests/Extra.swift:3:8" + Self.ownLine
          + "rule 1 of ADR-0002: the UI tests import the concrete source SourceTelegram",
        "UITests/Extra.swift:4:19" + Self.ownLine
          + "rule 6 of ADR-0002: the UI tests re-export XCTest with @_exported import",
      ])
  }

  @Test func theLineOfAnImportNamesTheFileTheLineAndTheModule() throws {
    let repository = try cleanRepository()
    try repository.write(
      "Packages/ClamKit/Sources/Localization/AboutStrings.swift",
      "import Foundation\n\n    import FeatureAbout\n")
    let outcome = repository.run(["boundaries"])
    #expect(outcome.lines.count == 1)
    #expect(
      outcome.lines.first?.hasPrefix(
        "Packages/ClamKit/Sources/Localization/AboutStrings.swift:3:12: boundaries: ") == true)
    #expect(outcome.lines.first?.contains("imports FeatureAbout") == true)
  }

  /// The clean fixture with a package that its `ClamKit` manifest names by a path outside
  /// `Packages/`, in the folder `Vendor/X`, whose manifest is no manifest.
  private func repositoryWithAVendoredPackage(ignored: Bool) throws -> TemporaryRepository {
    let repository = try cleanRepository()
    try replace(
      "  targets: [\n    .target(name: \"SourceAPI\"),",
      with: "  dependencies: [.package(path: \"../../Vendor/X\")],\n"
        + "  targets: [\n    .target(name: \"SourceAPI\"),",
      in: Self.clamKit, of: repository)
    try repository.write("Vendor/X/Package.swift", "this is not a manifest\n")
    if ignored {
      try repository.write(".gitignore", "Vendor/\n")
    }
    return repository
  }

  @Test func aPackageNamedByAPathWhoseManifestGitIgnoresIsNotRead() throws {
    // `dependencies` reads only the files of the checked set, and so does `boundaries`: the code
    // of an ignored file is not run, and a clean copy, which has no such file, gives the same.
    let repository = try repositoryWithAVendoredPackage(ignored: true)
    let outcome = repository.run(["boundaries"])
    #expect(outcome.standardError == "")
    #expect(outcome.standardOutput == "")
    #expect(outcome.status == 0)
  }

  @Test func aPackageNamedByAPathWhoseManifestIsInTheCheckedSetIsRead() throws {
    // The control of the test above: without the ignore line the manifest is in the set and
    // cannot be evaluated.
    let repository = try repositoryWithAVendoredPackage(ignored: false)
    let outcome = repository.run(["boundaries"])
    #expect(outcome.status == 2)
    #expect(
      outcome.standardError.contains(
        "clam-checks: Vendor/X/Package.swift: the manifest cannot be evaluated"))
  }

  @Test func aFileThatGitIgnoresIsNotJudged() throws {
    // The sources of a target, `App/` and `UITests/` come from git's list as well.
    let repository = try cleanRepository()
    try repository.write(".gitignore", "Ignored.swift\n")
    for path in [
      "Packages/ClamKit/Sources/LibraryCore/Ignored.swift", "App/Ignored.swift",
      "UITests/Ignored.swift",
    ] {
      try repository.write(path, "@_exported import SwiftUI\n")
    }
    #expect(repository.run(["boundaries"]).status == 0)
  }

  @Test func aFileOutsideEveryTargetIsNotRead() throws {
    let repository = try cleanRepository()
    try repository.write("Sources/Stray.swift", "@_exported import SwiftUI\n")
    try repository.write("Packages/ClamKit/Scripts/Stray.swift", "@_exported import SwiftUI\n")
    try repository.write(
      "Packages/ClamKit/Sources/LibraryCore/notes.txt", "@_exported import SwiftUI\n")
    #expect(repository.run(["boundaries"]).status == 0)
  }

  @Test func theFixturesUnderTheTestsOfTheToolAreNotRead() throws {
    let repository = try TemporaryRepository()
    let directory = "Tools/ClamChecks/Tests/ClamChecksCoreTests/Fixtures/Boundaries"
    for fixture in ["clean", "targets", "rule7", "marked", "contract-suite"] {
      try BoundaryFixtures.install(fixture, into: repository, below: directory + "/" + fixture)
    }
    let outcome = repository.run(["boundaries"])
    #expect(outcome.standardOutput == "")
    #expect(outcome.standardError == "")
    #expect(outcome.status == 0)
  }

  @Test func aRepositoryWithoutPackagesHasNothingToReport() throws {
    let repository = try TemporaryRepository()
    try repository.write("README.md", "text\n")
    let outcome = repository.run(["boundaries"])
    #expect(outcome.status == 0)
    #expect(outcome.standardOutput == "")
    #expect(outcome.standardError == "")
  }

  @Test func theAppAndTheUITestsAreReadAlsoWithoutPackages() throws {
    let repository = try TemporaryRepository()
    try repository.write("App/ClamApp.swift", "import SwiftUI\n@_exported import UIKit\n")
    let outcome = repository.run(["boundaries"])
    #expect(outcome.status == 1)
    #expect(outcome.lines.count == 1)
    #expect(outcome.lines.first?.hasPrefix("App/ClamApp.swift:2:19: boundaries: rule 6") == true)
  }

  // MARK: Errors and the tree

  @Test func aManifestThatCannotBeEvaluatedGivesStatus2AndTheOtherFilesAreStillChecked() throws {
    let repository = try cleanRepository()
    try repository.write("Packages/Broken/Package.swift", "this is not a manifest\n")
    try repository.write("App/Extra.swift", "@_exported import Foundation\n")
    let outcome = repository.run(["boundaries"])
    #expect(outcome.status == 2)
    #expect(
      outcome.standardError.contains(
        "clam-checks: Packages/Broken/Package.swift: the manifest cannot be evaluated"))
    #expect(outcome.lines.count == 1)
    #expect(outcome.lines.first?.hasPrefix("App/Extra.swift:1:19: boundaries: rule 6") == true)
  }

  @Test func theCheckWritesNothingIntoTheTree() throws {
    let repository = try TemporaryRepository()
    try BoundaryFixtures.install("targets", into: repository)
    let before = try snapshot(of: repository)
    let outcome = repository.run(["boundaries"])
    #expect(outcome.status == 1)
    let after = try snapshot(of: repository)
    #expect(after == before)
    for name in [".build", ".swiftpm", "Package.resolved"] {
      #expect(!after.keys.contains { $0.contains(name) }, "\(name)")
    }
  }

  @Test func theScratchFolderIsMadeUnderTheTemporaryFolderOfTheCallerAndRemoved() throws {
    let repository = try cleanRepository()
    // A temporary folder that only this test uses, so that no other test is counted.
    let temporary = URL(fileURLWithPath: NSTemporaryDirectory())
      .appendingPathComponent("clam-checks-tmpdir-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: temporary, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: temporary) }
    var environment = repository.environment
    environment["TMPDIR"] = temporary.path
    let outcome = repository.run(["boundaries"], environment: environment)
    #expect(outcome.status == 0)
    #expect(outcome.standardError == "")
    // Nothing is left: not the scratch folder, and not what `swift package` makes in its own
    // temporary folder (a lock file and a folder for each manifest).
    #expect(try FileManager.default.contentsOfDirectory(atPath: temporary.path) == [])
  }

  /// Every file and folder below the root except what git keeps, with the content of the files.
  private func snapshot(of repository: TemporaryRepository) throws -> [String: Data] {
    var found: [String: Data] = [:]
    let enumerator = try #require(FileManager.default.enumerator(atPath: repository.root))
    for case let path as String in enumerator where path != ".git" && !path.hasPrefix(".git/") {
      let full = repository.root + "/" + path
      var isDirectory: ObjCBool = false
      FileManager.default.fileExists(atPath: full, isDirectory: &isDirectory)
      found[isDirectory.boolValue ? path + "/" : path] =
        isDirectory.boolValue ? Data() : try Data(contentsOf: URL(fileURLWithPath: full))
    }
    return found
  }

  // MARK: The repository

  @Test func theRepositoryPasses() throws {
    var root = URL(fileURLWithPath: #filePath)
    for _ in 0..<5 {
      root.deleteLastPathComponent()
    }
    nonisolated(unsafe) var standardOutput = ""
    nonisolated(unsafe) var standardError = ""
    let status = CommandLineTool.run(
      arguments: ["boundaries"], currentDirectory: root.path,
      environment: ProcessInfo.processInfo.environment,
      output: OutputStreams(
        standardOutput: { standardOutput += $0 }, standardError: { standardError += $0 }))
    #expect(standardOutput == "")
    #expect(standardError == "")
    #expect(status == 0)
  }

  @Test func theRepositoryHoldsThePackagesTheAppAndTheUITestsTheCheckReads() throws {
    // The check passes on the repository only if it finds something to read: the two modules of
    // `ClamKit`, a file of the app and one of the UI tests.
    let manifest = try RepositoryFile.read("Packages/ClamKit/Package.swift")
    #expect(manifest.contains("name: \"Localization\""))
    #expect(manifest.contains("name: \"FeatureAbout\""))
    #expect(!(try RepositoryFile.read("App/ClamApp.swift")).isEmpty)
    #expect(!(try RepositoryFile.read("UITests/AboutScreenUITests.swift")).isEmpty)
  }
}

/// Copies a stored fixture of `Fixtures/Boundaries` into a temporary repository.
enum BoundaryFixtures {
  static func install(
    _ name: String, into repository: TemporaryRepository, below prefix: String = "",
    file: String = #filePath
  ) throws {
    let base = URL(fileURLWithPath: file).deletingLastPathComponent()
      .appendingPathComponent("Fixtures/Boundaries/\(name)").path
    let enumerator = try #require(FileManager.default.enumerator(atPath: base))
    for case let path as String in enumerator {
      var isDirectory: ObjCBool = false
      FileManager.default.fileExists(atPath: base + "/" + path, isDirectory: &isDirectory)
      if isDirectory.boolValue {
        continue
      }
      let content = try Data(contentsOf: URL(fileURLWithPath: base + "/" + path))
      try repository.write(prefix.isEmpty ? path : prefix + "/" + path, Array(content))
    }
  }
}
