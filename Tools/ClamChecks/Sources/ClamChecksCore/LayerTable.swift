/// How a row of the layer table, or a list of imports, names modules.
enum ModuleSelector: Equatable, Sendable {
  /// One module by its exact name.
  case exact(String)
  /// Every module whose name starts with the text: `Feature…`, `Source…`, `Skin…`.
  case prefix(String)
  /// Every module of a layer, by the name of the layer: `Core` names the modules of both Core
  /// rows. Only an import list uses it.
  case layer(String)
}

/// What a row may import from the project.
enum ImportAllowance: Equatable, Sendable {
  case everything
  case only([ModuleSelector])
}

/// Modules that a row may not import, and the rule of ADR-0002 behind it. The rule is for the
/// message only: a row refuses what it does not allow, whether a denial names it or not.
struct DeniedImport: Equatable, Sendable {
  let modules: [ModuleSelector]
  let rule: Int
}

/// One row of the table of ADR-0002, "The graph".
struct LayerRow: Equatable, Sendable {
  /// The name of the layer.
  let layer: String
  /// The modules of the row, each by an exact name or by the start of a name.
  let modules: [ModuleSelector]
  /// The modules and layers of the project that the row may import.
  let mayImport: ImportAllowance
  /// The frameworks that the row never imports.
  let neverImportsFrameworks: [String]
  let deniedImports: [DeniedImport]
  /// True for a row whose modules are made for tests: no target that is no test target may use
  /// them, and every test target may.
  let madeForTests: Bool
}

/// A layer whose modules only the app target may use, and the rule of ADR-0002 that says so.
struct ConcreteLayer: Equatable, Sendable {
  let layer: String
  let rule: Int
  /// What the message calls such a module.
  let noun: String
}

/// An exception for tests to rule 1 or rule 2 of ADR-0002.
enum TestException: Equatable, Sendable {
  /// Every test target may use the modules that the selector names.
  case anyTestTarget(mayUse: ModuleSelector)
  /// Only `<Module>Tests` may use each module that the selector names.
  case onlyTheTestTargetOf(ModuleSelector)
}

/// The layer table of ADR-0002 as data, for the check `boundaries`
/// (docs/specs/E-01-project-skeleton.md, "Checks", "What `boundaries` holds"). The check takes a
/// table as a value; on the repository it is `LayerTable.adr0002`.
struct LayerTable: Sendable {
  let rows: [LayerRow]
  let concreteLayers: [ConcreteLayer]
  let testExceptions: [TestException]
  /// The rule of ADR-0002 behind a ban on a framework.
  let frameworkRule: Int
}

extension LayerTable {
  /// The ten rows of the table of ADR-0002, in its order, and the exceptions for tests of its
  /// rules 1 and 2 (the second is ADR-0006). Of the column "Frameworks" only the entries that say
  /// "never" are here, and CarPlay, which only the car screen and the app import (rule 3). One row
  /// is made for tests, the row of `ContractSuite` (ADR-0003): only test targets depend on it.
  static let adr0002 = LayerTable(
    rows: [
      LayerRow(
        layer: "Contract",
        modules: [.exact("SourceAPI")],
        mayImport: .only([]),
        neverImportsFrameworks: ["CarPlay"],
        deniedImports: [],
        madeForTests: false),
      LayerRow(
        layer: "Contract",
        modules: [.exact("ContractSuite")],
        mayImport: .only([.exact("SourceAPI")]),
        neverImportsFrameworks: ["CarPlay"],
        deniedImports: [],
        madeForTests: true),
      LayerRow(
        layer: "Sources",
        modules: [.prefix("Source")],
        mayImport: .only([.exact("SourceAPI")]),
        neverImportsFrameworks: ["CarPlay"],
        deniedImports: [DeniedImport(modules: [.exact("Localization")], rule: 5)],
        madeForTests: false),
      LayerRow(
        layer: "Core",
        modules: [.exact("LibraryCore"), .exact("PlayerCore"), .exact("PositionStore")],
        mayImport: .only([.exact("SourceAPI")]),
        neverImportsFrameworks: ["SwiftUI", "UIKit", "CarPlay"],
        deniedImports: [DeniedImport(modules: [.exact("Localization")], rule: 5)],
        madeForTests: false),
      LayerRow(
        layer: "Core",
        modules: [.exact("ListeningCore")],
        mayImport: .only([
          .exact("SourceAPI"), .exact("LibraryCore"), .exact("PlayerCore"),
          .exact("PositionStore"),
        ]),
        neverImportsFrameworks: ["SwiftUI", "UIKit", "CarPlay"],
        deniedImports: [DeniedImport(modules: [.exact("Localization")], rule: 5)],
        madeForTests: false),
      LayerRow(
        layer: "UI resources",
        modules: [.exact("Localization"), .exact("DesignSystem")],
        mayImport: .only([]),
        neverImportsFrameworks: ["CarPlay"],
        deniedImports: [],
        madeForTests: false),
      LayerRow(
        layer: "Skins",
        modules: [.prefix("Skin")],
        mayImport: .only([.exact("DesignSystem")]),
        neverImportsFrameworks: ["CarPlay"],
        deniedImports: [],
        madeForTests: false),
      // "Not each other": a `Feature…` may not import another one, nor the car screen.
      LayerRow(
        layer: "Phone screens",
        modules: [.prefix("Feature")],
        mayImport: .only([
          .layer("Core"), .exact("SourceAPI"), .exact("DesignSystem"), .exact("Localization"),
        ]),
        neverImportsFrameworks: ["CarPlay"],
        deniedImports: [DeniedImport(modules: [.prefix("Feature"), .exact("CarPlayUI")], rule: 3)],
        madeForTests: false),
      LayerRow(
        layer: "Car screen",
        modules: [.exact("CarPlayUI")],
        mayImport: .only([.layer("Core"), .exact("SourceAPI"), .exact("Localization")]),
        neverImportsFrameworks: [],
        deniedImports: [DeniedImport(modules: [.prefix("Feature")], rule: 3)],
        madeForTests: false),
      LayerRow(
        layer: "Assembly",
        modules: [.exact("Clam")],
        mayImport: .everything,
        neverImportsFrameworks: [],
        deniedImports: [],
        madeForTests: false),
    ],
    // Rule 1: the modules of "Sources" but `SourceAPI`, which is a row of its own. Rule 2: skins.
    concreteLayers: [
      ConcreteLayer(layer: "Sources", rule: 1, noun: "concrete source"),
      ConcreteLayer(layer: "Skins", rule: 2, noun: "concrete skin"),
    ],
    testExceptions: [
      .anyTestTarget(mayUse: .exact("SourceFake")),
      .onlyTheTestTargetOf(.exact("SourceTelegram")),
      .onlyTheTestTargetOf(.prefix("Skin")),
    ],
    frameworkRule: 3)
}
