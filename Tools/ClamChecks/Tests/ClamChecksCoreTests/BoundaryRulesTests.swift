import Foundation
import Testing

@testable import ClamChecksCore

/// AC2, AC3 and AC5 of #75 and C5 of the spec of E-01, and C2 and C15 of the spec of E-02 (#100),
/// the cases about imports and the table: they run on the source text that a test gives, with the
/// subject (a target, the app or the UI tests) that a test names, and need no manifest.
@Suite struct BoundaryRulesTests {
  private static let projectModules: Set<String> = [
    "SourceAPI", "SourceFake", "SourceTelegram", "LibraryCore", "PlayerCore", "PositionStore",
    "ListeningCore", "Localization", "DesignSystem", "SkinRetro", "FeatureAbout", "FeatureOther",
    "CarPlayUI", "SupportKit", "ContractSuite",
  ]

  /// A row for a module made for tests that no row of ADR-0002 names, so that the rule of the mark
  /// is proved apart from the one row of the repository that carries it (`ContractSuite`).
  private static let supportRow = LayerRow(
    layer: "Test support", modules: [.exact("SupportKit")], mayImport: .only([.exact("SourceAPI")]),
    neverImportsFrameworks: [], deniedImports: [], madeForTests: true)

  private static let tableWithTestSupport = LayerTable(
    rows: LayerTable.adr0002.rows + [supportRow],
    concreteLayers: LayerTable.adr0002.concreteLayers,
    testExceptions: LayerTable.adr0002.testExceptions,
    frameworkRule: LayerTable.adr0002.frameworkRule)

  private func target(_ name: String) -> BoundarySubject {
    .target(name: name, isTest: false)
  }

  private func testTarget(_ name: String) -> BoundarySubject {
    .target(name: name, isTest: true)
  }

  /// The messages for the imports of `source`, read as the source of `subject`.
  private func messages(
    _ source: String, by subject: BoundarySubject, table: LayerTable = .adr0002
  ) -> [String] {
    let rules = BoundaryRules(
      table: table, appModule: "Clam", projectModules: Self.projectModules)
    return ImportScanner.scan(source).flatMap { rules.importMessages(for: $0, by: subject) }
  }

  // MARK: AC3: what fails

  @Test func aModuleThatTheRowDoesNotAllowFailsAlthoughItIsInTheClosure() {
    // The build lets such an import through when the module is in the closure (ADR-0002, L2).
    let found = messages("import PlayerCore\n", by: target("LibraryCore"))
    #expect(found.count == 1)
    #expect(found.first?.contains("the layer table of ADR-0002") == true)
    #expect(found.first?.contains("LibraryCore imports PlayerCore") == true)
    #expect(found.first?.contains("Core may not import") == true)
  }

  @Test func theModulesAReadyRowAllowsPass() {
    #expect(messages("import SourceAPI\n", by: target("LibraryCore")) == [])
    #expect(
      messages(
        "import SourceAPI\nimport LibraryCore\nimport PlayerCore\nimport PositionStore\n",
        by: target("ListeningCore")) == [])
    #expect(messages("import DesignSystem\n", by: target("SkinRetro")) == [])
    #expect(messages("import SourceAPI\n", by: target("SourceFake")) == [])
    #expect(messages("import Foundation\n", by: target("SourceAPI")) == [])
  }

  @Test func aFeatureThatImportsAnotherFeatureFails() {
    let found = messages("import FeatureOther\n", by: target("FeatureAbout"))
    #expect(found.count == 1)
    #expect(found.first?.hasPrefix("rule 3 of ADR-0002: ") == true)
    #expect(found.first?.contains("target FeatureAbout imports FeatureOther") == true)
  }

  @Test func aFeatureThatImportsTheCarScreenFails() {
    let found = messages("import CarPlayUI\n", by: target("FeatureAbout"))
    #expect(found.count == 1)
    #expect(found.first?.hasPrefix("rule 3 of ADR-0002: ") == true)
    #expect(found.first?.contains("target FeatureAbout imports CarPlayUI") == true)
  }

  @Test func theCarScreenThatImportsAFeatureFails() {
    let found = messages("import FeatureAbout\n", by: target("CarPlayUI"))
    #expect(found.count == 1)
    #expect(found.first?.hasPrefix("rule 3 of ADR-0002: ") == true)
    #expect(found.first?.contains("target CarPlayUI imports FeatureAbout") == true)
  }

  @Test func aFeatureAndTheCarScreenMayImportWhatTheirRowsAllow() {
    let feature = """
      import DesignSystem
      import ListeningCore
      import LibraryCore
      import Localization
      import SourceAPI
      import SwiftUI
      import UIKit
      """
    #expect(messages(feature, by: target("FeatureAbout")) == [])
    let car =
      "import CarPlay\nimport ListeningCore\nimport Localization\nimport SourceAPI\nimport UIKit\n"
    #expect(messages(car, by: target("CarPlayUI")) == [])
  }

  @Test(arguments: ["LibraryCore", "PlayerCore", "PositionStore", "ListeningCore"])
  func aCoreModuleThatImportsLocalizationFails(module: String) {
    let found = messages("import Localization\n", by: target(module))
    #expect(found.count == 1)
    #expect(found.first?.hasPrefix("rule 5 of ADR-0002: ") == true)
    #expect(found.first?.contains("target \(module) imports Localization") == true)
  }

  @Test func aSourceModuleThatImportsLocalizationFails() {
    for module in ["SourceFake", "SourceTelegram"] {
      let found = messages("import Localization\n", by: target(module))
      #expect(found.count == 1, "\(module)")
      #expect(found.first?.hasPrefix("rule 5 of ADR-0002: ") == true, "\(module)")
    }
    // The contract has no row that names Localization either, and no rule 5 is cited for it.
    let contract = messages("import Localization\n", by: target("SourceAPI"))
    #expect(contract.count == 1)
    #expect(contract.first?.hasPrefix("the layer table of ADR-0002: ") == true)
  }

  @Test(arguments: ["SwiftUI", "UIKit", "CarPlay"])
  func aCoreModuleThatImportsAFrameworkTheRowBansFails(framework: String) {
    for module in ["LibraryCore", "PlayerCore", "PositionStore", "ListeningCore"] {
      let found = messages("import \(framework)\n", by: target(module))
      #expect(found.count == 1, "\(module)")
      #expect(found.first?.hasPrefix("rule 3 of ADR-0002: ") == true, "\(module)")
      #expect(found.first?.contains("target \(module) imports the framework \(framework)") == true)
    }
  }

  @Test func aSubmoduleOrAKindOfImportCountsByItsFirstComponent() {
    #expect(messages("import UIKit.UIImage\n", by: target("LibraryCore")).count == 1)
    #expect(messages("import struct SwiftUI.Color\n", by: target("LibraryCore")).count == 1)
    #expect(messages("import CarPlay.CPTemplate\n", by: target("FeatureAbout")).count == 1)
    #expect(messages("import struct SourceFake.Item\n", by: target("FeatureAbout")).count == 1)
  }

  @Test func carPlayInAPhoneScreenFails() {
    let found = messages("import CarPlay\n", by: target("FeatureAbout"))
    #expect(found.count == 1)
    #expect(found.first?.hasPrefix("rule 3 of ADR-0002: ") == true)
    #expect(found.first?.contains("target FeatureAbout imports the framework CarPlay") == true)
  }

  @Test(arguments: [
    "SourceAPI", "ContractSuite", "SourceFake", "Localization", "DesignSystem", "SkinRetro",
    "FeatureAbout",
  ])
  func carPlayFailsInEveryRowButTheCarScreenAndTheApp(module: String) {
    #expect(messages("import CarPlay\n", by: target(module)).count == 1, "\(module)")
    #expect(messages("import CarPlay\n", by: testTarget(module + "Tests")).count == 1, "\(module)")
    #expect(messages("import CarPlay\n", by: target("CarPlayUI")) == [])
    #expect(messages("import CarPlay\n", by: .app) == [])
  }

  @Test func anExportedImportFailsInAModule() {
    let found = messages("@_exported import Foundation\n", by: target("LibraryCore"))
    #expect(found.count == 1)
    #expect(found.first?.hasPrefix("rule 6 of ADR-0002: ") == true)
    #expect(found.first?.contains("target LibraryCore re-exports Foundation") == true)
  }

  @Test func anExportedImportFailsInTheApp() {
    let found = messages("@_exported import Foundation\n", by: .app)
    #expect(found.count == 1)
    #expect(found.first?.hasPrefix("rule 6 of ADR-0002: ") == true)
    #expect(found.first?.contains("the app target re-exports Foundation") == true)
  }

  @Test func anExportedImportFailsInTheUITests() {
    let found = messages("@_exported import XCTest\n", by: .uiTests)
    #expect(found.count == 1)
    #expect(found.first?.hasPrefix("rule 6 of ADR-0002: ") == true)
    #expect(found.first?.contains("the UI tests re-export XCTest") == true)
  }

  @Test func anExportedImportFailsInATestTarget() {
    let found = messages("@_exported import Testing\n", by: testTarget("LibraryCoreTests"))
    #expect(found.count == 1)
    #expect(found.first?.hasPrefix("rule 6 of ADR-0002: ") == true)
  }

  @Test func anExportedImportOfAModuleThatBreaksAnotherRuleFailsTwice() {
    let found = messages("@_exported import SwiftUI\n", by: target("LibraryCore"))
    #expect(found.count == 2)
    #expect(found.contains { $0.hasPrefix("rule 6 of ADR-0002: ") })
    #expect(found.contains { $0.hasPrefix("rule 3 of ADR-0002: ") })
  }

  @Test func aSkinImportedInTheUITestsFails() {
    let found = messages("import SkinRetro\n", by: .uiTests)
    #expect(found.count == 1)
    #expect(found.first?.hasPrefix("rule 2 of ADR-0002: ") == true)
    #expect(found.first?.contains("the UI tests import the concrete skin SkinRetro") == true)
  }

  @Test func sourceTelegramImportedInTheUITestsFails() {
    let found = messages("import SourceTelegram\n", by: .uiTests)
    #expect(found.count == 1)
    #expect(found.first?.hasPrefix("rule 1 of ADR-0002: ") == true)
    #expect(
      found.first?.contains("the UI tests import the concrete source SourceTelegram") == true)
  }

  @Test func aLibraryModuleThatImportsAConcreteSourceOrSkinFails() {
    let source = messages("import SourceFake\n", by: target("FeatureAbout"))
    #expect(source.count == 1)
    #expect(source.first?.hasPrefix("rule 1 of ADR-0002: ") == true)
    let skin = messages("import SkinRetro\n", by: target("FeatureAbout"))
    #expect(skin.count == 1)
    #expect(skin.first?.hasPrefix("rule 2 of ADR-0002: ") == true)
    #expect(skin.first?.contains("target FeatureAbout imports the concrete skin SkinRetro") == true)
    // A source module may not import another source module either.
    #expect(messages("import SourceFake\n", by: target("SourceTelegram")).count == 1)
  }

  // MARK: AC2: what passes

  @Test func aTestTargetThatImportsSourceFakePasses() {
    for name in ["LibraryCoreTests", "FeatureAboutTests", "SourceAPITests", "SkinRetroTests"] {
      #expect(messages("import SourceFake\n", by: testTarget(name)) == [], "\(name)")
    }
    #expect(messages("import SourceFake\n", by: .uiTests) == [])
  }

  @Test func sourceTelegramTestsImportsSourceTelegram() {
    #expect(messages("import SourceTelegram\n", by: testTarget("SourceTelegramTests")) == [])
    #expect(
      messages(
        "@testable import SourceTelegram\nimport SourceAPI\n", by: testTarget("SourceTelegramTests")
      )
        == [])
  }

  @Test func noOtherTestTargetImportsSourceTelegram() {
    for name in [
      "LibraryCoreTests", "FeatureAboutTests", "SourceFakeTests", "SourceTelegramExtraTests",
    ] {
      let found = messages("import SourceTelegram\n", by: testTarget(name))
      #expect(found.count == 1, "\(name)")
      #expect(found.first?.hasPrefix("rule 1 of ADR-0002: ") == true, "\(name)")
    }
  }

  @Test func theTestTargetOfASkinImportsItsSkin() {
    #expect(
      messages("import SkinRetro\nimport DesignSystem\n", by: testTarget("SkinRetroTests")) == [])
  }

  @Test func noOtherTestTargetImportsASkin() {
    for name in [
      "FeatureAboutTests", "LibraryCoreTests", "DesignSystemTests", "SkinRetroExtraTests",
    ] {
      let found = messages("import SkinRetro\n", by: testTarget(name))
      #expect(found.count == 1, "\(name)")
      #expect(found.first?.hasPrefix("rule 2 of ADR-0002: ") == true, "\(name)")
    }
  }

  @Test func aTestTargetImportsItsModuleAndWhatTheRowOfTheModuleAllows() {
    let source = """
      @testable import FeatureAbout
      import DesignSystem
      import LibraryCore
      import ListeningCore
      import Localization
      import SourceAPI
      import SwiftUI
      import Testing
      import UIKit
      """
    #expect(messages(source, by: testTarget("FeatureAboutTests")) == [])
    #expect(
      messages(
        "@testable import LibraryCore\nimport SourceAPI\n", by: testTarget("LibraryCoreTests"))
        == [])
  }

  @Test func aTestTargetIsHeldToTheRowOfItsModule() {
    let found = messages("import PlayerCore\n", by: testTarget("LibraryCoreTests"))
    #expect(found.count == 1)
    #expect(found.first?.contains("test target LibraryCoreTests imports PlayerCore") == true)
    #expect(messages("import FeatureOther\n", by: testTarget("FeatureAboutTests")).count == 1)
  }

  @Test func aTestTargetIsHeldToTheFrameworkBansOfItsRow() {
    for framework in ["SwiftUI", "UIKit", "CarPlay"] {
      let found = messages("import \(framework)\n", by: testTarget("LibraryCoreTests"))
      #expect(found.count == 1, "\(framework)")
      #expect(found.first?.hasPrefix("rule 3 of ADR-0002: ") == true, "\(framework)")
    }
  }

  @Test func theFrameworksTheTableDoesNotBanPass() {
    // The check holds the entries that say "never" and CarPlay, no closed list of frameworks.
    #expect(messages("import SwiftUI\nimport UIKit\n", by: target("SourceAPI")) == [])
    #expect(
      messages("import SwiftUI\nimport UIKit\nimport Foundation\n", by: target("SourceTelegram"))
        == [])
    #expect(messages("import UIKit\n", by: target("Localization")) == [])
    #expect(messages("import UIKit\nimport SwiftUI\n", by: target("SkinRetro")) == [])
  }

  @Test func theAppImportsEverything() {
    let source = """
      import CarPlay
      import FeatureAbout
      import SkinRetro
      import SourceFake
      import SourceTelegram
      import SwiftUI
      import UIKit
      """
    #expect(messages(source, by: .app) == [])
  }

  @Test func carPlayInTheUITestsIsNotReported() {
    // The spec leaves it outside the check: the UI tests have no row (E-01, "Checks").
    #expect(messages("import CarPlay\nimport SwiftUI\nimport XCTest\n", by: .uiTests) == [])
    #expect(messages("import FeatureAbout\nimport LibraryCore\n", by: .uiTests) == [])
  }

  // MARK: AC5: modules made for tests

  @Test func aLibraryTargetThatImportsAModuleMadeForTestsFails() {
    let table = Self.tableWithTestSupport
    let found = messages("import SupportKit\n", by: target("FeatureAbout"), table: table)
    #expect(found.count == 1)
    #expect(found.first?.contains("target FeatureAbout imports SupportKit") == true)
    #expect(found.first?.contains("a module made for tests") == true)
    #expect(messages("import SupportKit\n", by: .app, table: table).count == 1)
  }

  @Test func aTestTargetImportsAModuleMadeForTestsWhateverItsRowSays() {
    let table = Self.tableWithTestSupport
    // The row of the contract imports nothing, and the row of a Core module imports no support
    // module: the mark lets every test target import it, as every test target uses SourceFake.
    for name in ["SourceAPITests", "LibraryCoreTests", "FeatureAboutTests", "SkinRetroTests"] {
      #expect(messages("import SupportKit\n", by: testTarget(name), table: table) == [], "\(name)")
    }
    #expect(messages("import SupportKit\n", by: .uiTests, table: table) == [])
  }

  @Test func theModuleMadeForTestsIsHeldToItsOwnRow() {
    let table = Self.tableWithTestSupport
    let found = messages("import FeatureAbout\n", by: target("SupportKit"), table: table)
    #expect(found.count == 1)
    #expect(found.first?.contains("target SupportKit imports FeatureAbout") == true)
    #expect(found.first?.contains("the layer Test support may not import") == true)
    #expect(messages("import SourceAPI\n", by: target("SupportKit"), table: table) == [])
    #expect(
      messages("import XCTest\nimport Foundation\n", by: target("SupportKit"), table: table) == [])
  }

  @Test func theTestTargetOfTheModuleMadeForTestsMayImportItsModule() {
    let table = Self.tableWithTestSupport
    #expect(
      messages(
        "@testable import SupportKit\nimport SourceAPI\n", by: testTarget("SupportKitTests"),
        table: table)
        == [])
  }

  @Test func theTableOfTheRepositoryMarksExactlyTheRowOfContractSuite() throws {
    // ADR-0002 says it of a row after the semicolon of the column "May import from the project".
    let said = try adrRemarks().map { $0.contains("only test targets depend on it") }
    #expect(said == LayerTable.adr0002.rows.map(\.madeForTests))
    #expect(
      LayerTable.adr0002.rows.filter(\.madeForTests).map(\.modules) == [[.exact("ContractSuite")]])
    #expect(LayerTable.adr0002.row(forModule: "ContractSuite")?.layer == "Contract")
    // A module that no row names is judged by the row of the subject alone.
    #expect(
      messages("import SupportKit\n", by: target("FeatureAbout")) == [
        "the layer table of ADR-0002: target FeatureAbout imports SupportKit, which the layer Phone "
          + "screens may not import"
      ])
  }

  // MARK: C2 of E-02: `ContractSuite`, with the table of the repository

  @Test(arguments: [
    "SourceAPI", "SourceFake", "SourceTelegram", "LibraryCore", "ListeningCore", "Localization",
    "SkinRetro", "FeatureAbout", "CarPlayUI",
  ])
  func aLibraryTargetThatImportsContractSuiteFails(module: String) {
    #expect(
      messages("import ContractSuite\n", by: target(module)) == [
        "target \(module) imports ContractSuite, a module made for tests, and is no test target"
      ])
    #expect(
      messages("@testable import ContractSuite\n", by: target(module)).first?.contains(
        "a module made for tests") == true)
  }

  @Test func aTestTargetAndTheUITestsImportContractSuiteWhateverTheirRowSays() {
    // The row of the contract imports nothing, the rows of a source and of a Core module import
    // only `SourceAPI`, and the row of a skin only `DesignSystem`.
    for name in [
      "SourceAPITests", "SourceFakeTests", "SourceTelegramTests", "LibraryCoreTests",
      "FeatureAboutTests", "SkinRetroTests", "CarPlayUITests",
    ] {
      #expect(messages("import ContractSuite\n", by: testTarget(name)) == [], "\(name)")
    }
    #expect(
      messages(
        "@testable import ContractSuite\nimport SourceAPI\n", by: testTarget("ContractSuiteTests"))
        == [])
    #expect(messages("import ContractSuite\nimport XCTest\n", by: .uiTests) == [])
  }

  @Test func contractSuiteIsHeldToItsOwnRow() {
    #expect(
      messages(
        "import Foundation\nimport SourceAPI\nimport Testing\nimport XCTest\n",
        by: target("ContractSuite")) == [])
    #expect(
      messages("import LibraryCore\n", by: target("ContractSuite")) == [
        "the layer table of ADR-0002: target ContractSuite imports LibraryCore, which the layer "
          + "Contract may not import"
      ])
    #expect(
      messages("import SourceFake\n", by: target("ContractSuite")) == [
        "rule 1 of ADR-0002: target ContractSuite imports the concrete source SourceFake"
      ])
    // Its test target is held to the same row, as every test target is held to the row of its
    // module, and uses `SourceFake` by the exception for tests.
    #expect(messages("import SourceFake\n", by: testTarget("ContractSuiteTests")) == [])
    #expect(messages("import LibraryCore\n", by: testTarget("ContractSuiteTests")).count == 1)
  }

  // MARK: Looking up a row

  @Test func anExactNameWinsOverTheStartOfAName() {
    #expect(LayerTable.adr0002.row(forModule: "SourceAPI")?.layer == "Contract")
    #expect(LayerTable.adr0002.row(forModule: "SourceFake")?.layer == "Sources")
    #expect(LayerTable.adr0002.row(forModule: "SourceTelegram")?.layer == "Sources")
    #expect(LayerTable.adr0002.row(forModule: "SourceAPIExtra")?.layer == "Sources")
  }

  @Test func theStartOfANameFitsFeatureSourceAndSkinModules() {
    #expect(LayerTable.adr0002.row(forModule: "FeatureLibrary")?.layer == "Phone screens")
    #expect(LayerTable.adr0002.row(forModule: "SkinGreen")?.layer == "Skins")
    #expect(LayerTable.adr0002.row(forModule: "SourceS3")?.layer == "Sources")
  }

  @Test func aNameThatFitsNoRowHasNone() {
    for name in ["Mystery", "Feat", "ClamKit", "Tdlib", "", "Core", "Ski"] {
      #expect(LayerTable.adr0002.row(forModule: name) == nil, "\(name)")
    }
  }

  @Test func aLongerStartWinsOverAShorterOne() {
    let table = LayerTable(
      rows: [
        LayerRow(
          layer: "Short", modules: [.prefix("Ab")], mayImport: .everything,
          neverImportsFrameworks: [], deniedImports: [], madeForTests: false),
        LayerRow(
          layer: "Long", modules: [.prefix("Abc")], mayImport: .everything,
          neverImportsFrameworks: [], deniedImports: [], madeForTests: false),
      ], concreteLayers: [], testExceptions: [], frameworkRule: 3)
    #expect(table.row(forModule: "AbcDef")?.layer == "Long")
    #expect(table.row(forModule: "AbDef")?.layer == "Short")
  }

  @Test func aTestTargetStandsForItsModule() {
    #expect(LayerTable.module(ofTarget: "FeatureAboutTests", isTest: true) == "FeatureAbout")
    #expect(LayerTable.module(ofTarget: "FeatureAbout", isTest: true) == "FeatureAbout")
    #expect(LayerTable.module(ofTarget: "FeatureAboutTests", isTest: false) == "FeatureAboutTests")
    #expect(LayerTable.module(ofTarget: "Tests", isTest: true) == "")
  }

  // MARK: AC5: the table

  /// The cells of every row of the table of ADR-0002, "The graph", in its order; the first cell is
  /// the empty text before the first bar.
  private func adrTable() throws -> [[String]] {
    let text = try RepositoryFile.read("docs/architecture/adr/0002-modules-and-boundaries.md")
    let lines = text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
    let header = try #require(lines.firstIndex { $0.hasPrefix("| Layer | Modules |") })
    var rows: [[String]] = []
    for line in lines[(header + 2)...] {
      guard line.hasPrefix("|") else {
        break
      }
      rows.append(
        line.split(separator: "|", omittingEmptySubsequences: false).map {
          $0.trimmingCharacters(in: .whitespaces)
        })
    }
    return rows
  }

  /// The modules of a row of the table of ADR-0002, as that document gives them: the names in
  /// back quotes, and a name that ends with an ellipsis as the start of a name.
  private func adrRows() throws -> [(layer: String, modules: [ModuleSelector])] {
    var rows: [(layer: String, modules: [ModuleSelector])] = []
    for cells in try adrTable() {
      var modules: [ModuleSelector] = []
      for (position, part) in cells[2].split(separator: "`", omittingEmptySubsequences: false)
        .enumerated() where position % 2 == 1
      {
        modules.append(
          part.hasSuffix("\u{2026}") ? .prefix(String(part.dropLast())) : .exact(String(part)))
      }
      // A name that a start of the same row covers adds nothing.
      let starts = modules.compactMap { selector -> String? in
        if case .prefix(let start) = selector { return start }
        return nil
      }
      modules = modules.filter { selector in
        guard case .exact(let name) = selector else { return true }
        return !starts.contains { name.hasPrefix($0) }
      }
      rows.append((cells[1], modules))
    }
    return rows
  }

  /// The column "May import from the project" of the table of ADR-0002, row by row: `nothing`,
  /// `everything`, or a list of names in back quotes (a module) and bare words (a layer), which
  /// may end with a remark after a semicolon.
  private func adrMayImport() throws -> [ImportAllowance] {
    var column: [ImportAllowance] = []
    for cells in try adrTable() {
      let cell = String(try #require(cells[3].split(separator: ";").first))
      switch cell {
      case "nothing": column.append(.only([]))
      case "everything": column.append(.everything)
      default:
        column.append(
          .only(
            cell.split(separator: ",").map { item -> ModuleSelector in
              let word = item.trimmingCharacters(in: .whitespaces)
              return word.hasPrefix("`") ? .exact(word.trimmingCharacters(in: ["`"])) : .layer(word)
            }))
      }
    }
    return column
  }

  /// The remark of the column "May import from the project" of the table of ADR-0002, row by row:
  /// the text after the first semicolon, or nothing.
  private func adrRemarks() throws -> [String] {
    try adrTable().map { cells in
      cells[3].split(separator: ";", maxSplits: 1).dropFirst().first.map {
        $0.trimmingCharacters(in: .whitespaces)
      } ?? ""
    }
  }

  @Test func theTableHoldsTheMayImportColumnOfAdr0002ForEveryRow() throws {
    let expected = try adrMayImport()
    #expect(expected.count == 10)
    #expect(LayerTable.adr0002.rows.count == 10)
    for (row, adr) in zip(LayerTable.adr0002.rows, expected) {
      #expect(row.mayImport == adr, "\(row.layer): \(row.modules)")
    }
    // The row of `ContractSuite` imports `SourceAPI`, and its remark is no module.
    #expect(expected.count > 1 && expected[1] == .only([.exact("SourceAPI")]))
  }

  @Test func theTableHoldsTheTenRowsOfAdr0002InItsOrder() throws {
    let expected = try adrRows()
    #expect(expected.count == 10)
    #expect(LayerTable.adr0002.rows.count == 10)
    for (row, adr) in zip(LayerTable.adr0002.rows, expected) {
      #expect(row.layer == adr.layer)
      #expect(row.modules == adr.modules, "\(adr.layer)")
    }
    // The second row of the layer "Contract" comes right after the row of `SourceAPI`.
    #expect(LayerTable.adr0002.rows.prefix(2).map(\.layer) == ["Contract", "Contract"])
    #expect(
      LayerTable.adr0002.rows.prefix(2).map(\.modules) == [
        [.exact("SourceAPI")], [.exact("ContractSuite")],
      ])
  }

  @Test func theTableHoldsTheExceptionsForTestsOfRules1And2() {
    #expect(
      LayerTable.adr0002.testExceptions == [
        .anyTestTarget(mayUse: .exact("SourceFake")),
        .onlyTheTestTargetOf(.exact("SourceTelegram")),
        .onlyTheTestTargetOf(.prefix("Skin")),
      ])
    #expect(
      LayerTable.adr0002.concreteLayers.map(\.rule) == [1, 2])
  }

  @Test func theTableHoldsNothingOfAdr0004Yet() {
    // ADR-0004, accepted on 2026-12-02, changes the table with E-13 and with the epic of the
    // SQLite wrapper (its "What this changes in ADR-0002"): until then `ListeningCore` and the
    // phone screens import what they imported before it.
    let listening = LayerTable.adr0002.rows.first { $0.modules.contains(.exact("ListeningCore")) }
    #expect(
      listening?.mayImport
        == .only([
          .exact("SourceAPI"), .exact("LibraryCore"), .exact("PlayerCore"), .exact("PositionStore"),
        ]))
    let feature = LayerTable.adr0002.rows.first { $0.modules.contains(.prefix("Feature")) }
    #expect(
      feature?.mayImport
        == .only([
          .layer("Core"), .exact("SourceAPI"), .exact("DesignSystem"), .exact("Localization"),
        ]))
  }

  @Test func theFrameworkBansAreTheNeverEntriesAndCarPlay() {
    func banned(_ module: String) -> [String]? {
      LayerTable.adr0002.row(forModule: module)?.neverImportsFrameworks
    }
    #expect(banned("LibraryCore") == ["SwiftUI", "UIKit", "CarPlay"])
    #expect(banned("PlayerCore") == ["SwiftUI", "UIKit", "CarPlay"])
    #expect(banned("PositionStore") == ["SwiftUI", "UIKit", "CarPlay"])
    #expect(banned("ListeningCore") == ["SwiftUI", "UIKit", "CarPlay"])
    #expect(banned("FeatureAbout") == ["CarPlay"])
    #expect(banned("SourceAPI") == ["CarPlay"])
    #expect(banned("ContractSuite") == ["CarPlay"])
    #expect(banned("SourceTelegram") == ["CarPlay"])
    #expect(banned("Localization") == ["CarPlay"])
    #expect(banned("DesignSystem") == ["CarPlay"])
    #expect(banned("SkinRetro") == ["CarPlay"])
    #expect(banned("CarPlayUI") == [])
    #expect(banned("Clam") == [])
  }

  @Test func theTableFileHoldsNoLogic() throws {
    let text = try RepositoryFile.read(
      "Tools/ClamChecks/Sources/ClamChecksCore/LayerTable.swift")
    let code = text.split(separator: "\n").filter {
      !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//")
    }
    let words = Set(
      code.flatMap {
        $0.split(whereSeparator: { !($0.isLetter || $0 == "_") }).map(String.init)
      })
    for keyword in ["func", "if", "else", "for", "while", "switch", "guard", "return"] {
      #expect(!words.contains(keyword), "\(keyword)")
    }
  }
}
