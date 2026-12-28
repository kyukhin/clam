// swift-tools-version: 6.2

import PackageDescription

// The modules of the app, except the Telegram source. The layers and the rules for imports are
// in docs/architecture/adr/0002-modules-and-boundaries.md; this package declares no dependency.
// Spec: docs/specs/E-01-project-skeleton.md, "Layout" and "Project settings".

// A compiler warning in any module, tests included, fails the build.
let strictSettings: [SwiftSetting] = [.treatAllWarnings(as: .error)]

let package = Package(
  name: "ClamKit",
  defaultLocalization: "en",
  platforms: [.iOS(.v26)],
  products: [
    .library(name: "Localization", targets: ["Localization"]),
    .library(name: "DesignSystem", targets: ["DesignSystem"]),
    .library(name: "SkinRetro", targets: ["SkinRetro"]),
    .library(name: "FeatureKitGallery", targets: ["FeatureKitGallery"]),
    .library(name: "FeatureAbout", targets: ["FeatureAbout"]),
    .library(name: "SourceAPI", targets: ["SourceAPI"]),
    .library(name: "ContractSuite", targets: ["ContractSuite"]),
    .library(name: "SourceFake", targets: ["SourceFake"]),
    .library(name: "PlayerCore", targets: ["PlayerCore"]),
    .library(name: "LibraryCore", targets: ["LibraryCore"]),
    .library(name: "FeatureLibrary", targets: ["FeatureLibrary"]),
    .library(name: "FeatureSoundCheck", targets: ["FeatureSoundCheck"]),
    .library(name: "CarPlayUI", targets: ["CarPlayUI"]),
  ],
  targets: [
    .target(
      name: "Localization",
      resources: [.process("Resources")],
      swiftSettings: strictSettings
    ),
    .testTarget(
      name: "LocalizationTests",
      dependencies: ["Localization"],
      swiftSettings: strictSettings
    ),
    // The skin contract, the names and the standard numbers and places of docs/design/skin.md, and
    // the plain skin. It imports no module of the project. Spec:
    // docs/specs/E-05-retro-design-and-ui-kit.md, "Modules" and "The skin contract".
    .target(
      name: "DesignSystem",
      swiftSettings: strictSettings
    ),
    .testTarget(
      name: "DesignSystemTests",
      dependencies: ["DesignSystem"],
      swiftSettings: strictSettings
    ),
    // The retro skin: the colors, the pictures of an asset catalog and the alphabets of
    // docs/design/skin.md. Of the project it imports `DesignSystem` only, and only its own test
    // target imports it (ADR-0002, rule 2; ADR-0006). Spec: docs/specs/E-05-retro-design-and-ui-kit.md,
    // "Modules" and "The retro skin".
    .target(
      name: "SkinRetro",
      dependencies: ["DesignSystem"],
      resources: [.process("Resources")],
      swiftSettings: strictSettings
    ),
    .testTarget(
      name: "SkinRetroTests",
      dependencies: ["SkinRetro", "DesignSystem"],
      swiftSettings: strictSettings
    ),
    // The kit gallery: the boards of docs/design/screens/kit.html, built from the pieces of
    // `DesignSystem`. Of the project it imports `DesignSystem` and `Localization` only, so a skin
    // reaches it through the environment and `import SkinRetro` does not compile here (ADR-0002,
    // rule 2; ADR-0006). Spec: docs/specs/E-05-retro-design-and-ui-kit.md, "Modules" and "The
    // gallery and the assembly".
    .target(
      name: "FeatureKitGallery",
      dependencies: ["DesignSystem", "Localization"],
      swiftSettings: strictSettings
    ),
    .testTarget(
      name: "FeatureKitGalleryTests",
      dependencies: ["FeatureKitGallery", "DesignSystem", "Localization"],
      swiftSettings: strictSettings
    ),
    .target(
      name: "FeatureAbout",
      dependencies: ["Localization"],
      swiftSettings: strictSettings
    ),
    .testTarget(
      name: "FeatureAboutTests",
      dependencies: ["FeatureAbout"],
      swiftSettings: strictSettings
    ),
    // The declarations of the source contract, docs/architecture/CONTRACTS.md. Spec:
    // docs/specs/E-02-source-contract.md, "Modules".
    .target(
      name: "SourceAPI",
      swiftSettings: strictSettings
    ),
    .testTarget(
      name: "SourceAPITests",
      dependencies: ["SourceAPI"],
      swiftSettings: strictSettings
    ),
    // The contract suite: the cases every source has to pass, and the fixture a source's test
    // target hands them. Only test targets depend on it (ADR-0002, rule 7). Its own tests run the
    // cases on sources that each break one rule. Spec: docs/specs/E-02-source-contract.md,
    // "Modules" and "The contract suite"; docs/architecture/CONTRACTS.md, "The contract suite".
    .target(
      name: "ContractSuite",
      dependencies: ["SourceAPI"],
      swiftSettings: strictSettings
    ),
    .testTarget(
      name: "ContractSuiteTests",
      dependencies: ["ContractSuite", "SourceAPI", "SourceFake"],
      swiftSettings: strictSettings
    ),
    // The fake source over its catalog, and the test sound it serves, copied byte for byte. Only
    // the app target and test targets depend on it (ADR-0002, rule 1). Spec:
    // docs/specs/E-02-source-contract.md, "Modules", "The test sound" and "The fake source".
    .target(
      name: "SourceFake",
      dependencies: ["SourceAPI"],
      resources: [.copy("Resources/scale.mp3")],
      swiftSettings: strictSettings
    ),
    .testTarget(
      name: "SourceFakeTests",
      dependencies: ["SourceFake", "ContractSuite"],
      swiftSettings: strictSettings
    ),
    // The player: for now the stream adapter, which feeds `AVPlayer` from a `MediaStream`. Of the
    // project it imports `SourceAPI` only (ADR-0002, the Core layer); its tests use the fake
    // source (ADR-0002, rule 1). Spec: docs/specs/E-02-source-contract.md, "Modules" and "The
    // first part of the player".
    .target(
      name: "PlayerCore",
      dependencies: ["SourceAPI"],
      swiftSettings: strictSettings
    ),
    .testTarget(
      name: "PlayerCoreTests",
      dependencies: ["PlayerCore", "SourceAPI", "SourceFake"],
      swiftSettings: strictSettings
    ),
    // The library: the books, the chapters, their order and the search. Of the project it imports
    // `SourceAPI` only (ADR-0002, the Core layer); its tests use the fake source (ADR-0002, rule
    // 1). Spec: docs/specs/E-07-library-screen.md, "Modules" and "The library".
    .target(
      name: "LibraryCore",
      dependencies: ["SourceAPI"],
      swiftSettings: strictSettings
    ),
    .testTarget(
      name: "LibraryCoreTests",
      dependencies: ["LibraryCore", "SourceAPI", "SourceFake"],
      swiftSettings: strictSettings
    ),
    // The list window: for now its model, of the books and the chapters. Its texts are
    // `LibraryStrings` of `Localization`. It imports no source; its tests use the fake source
    // (ADR-0002, rule 1). Spec: docs/specs/E-07-library-screen.md, "Modules" and "The screen".
    .target(
      name: "FeatureLibrary",
      dependencies: ["LibraryCore", "SourceAPI", "DesignSystem", "Localization"],
      swiftSettings: strictSettings
    ),
    .testTarget(
      name: "FeatureLibraryTests",
      dependencies: ["FeatureLibrary", "LibraryCore", "SourceAPI", "SourceFake"],
      swiftSettings: strictSettings
    ),
    // The stub of stage 1 that plays the test sound: the model and the view of the one button and
    // its line. It imports no source; its tests use the fake source (ADR-0002, rule 1). Spec:
    // docs/specs/E-02-source-contract.md, "Modules" and "The sound check screen".
    .target(
      name: "FeatureSoundCheck",
      dependencies: ["PlayerCore", "SourceAPI", "Localization"],
      swiftSettings: strictSettings
    ),
    .testTarget(
      name: "FeatureSoundCheckTests",
      dependencies: ["FeatureSoundCheck", "PlayerCore", "SourceAPI", "SourceFake"],
      swiftSettings: strictSettings
    ),
    // The car scene, the stub of stage 1: the list of books and the tap that plays one, as CarPlay
    // templates. It imports no source; its tests use the fake source (ADR-0002, rule 1). Spec:
    // docs/specs/E-09-car-screen-probe.md, "Modules" and "The car scene".
    .target(
      name: "CarPlayUI",
      dependencies: ["PlayerCore", "SourceAPI", "Localization"],
      swiftSettings: strictSettings
    ),
    .testTarget(
      name: "CarPlayUITests",
      dependencies: ["CarPlayUI", "PlayerCore", "SourceAPI", "SourceFake"],
      swiftSettings: strictSettings
    ),
  ],
  swiftLanguageModes: [.v6]
)
