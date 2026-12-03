// swift-tools-version: 6.0

import PackageDescription

// A fixture of the check `boundaries` (BoundariesCheckTests): a module in every row of the layer table
// and the tests that the rules allow. Nothing is built.
let package = Package(
  name: "ClamKit",
  products: [
    .library(name: "SourceAPI", targets: ["SourceAPI"]),
    .library(name: "ContractSuite", targets: ["ContractSuite"]),
  ],
  targets: [
    .target(name: "SourceAPI"),
    .target(name: "ContractSuite", dependencies: ["SourceAPI"]),
    .target(name: "SourceFake", dependencies: ["SourceAPI"]),
    .target(name: "LibraryCore", dependencies: ["SourceAPI"]),
    .target(name: "ListeningCore", dependencies: ["SourceAPI", "LibraryCore"]),
    .target(name: "Localization"),
    .target(name: "DesignSystem"),
    .target(name: "SkinRetro", dependencies: ["DesignSystem"]),
    .target(
      name: "FeatureAbout",
      dependencies: ["SourceAPI", "ListeningCore", "DesignSystem", "Localization"]),
    .target(name: "CarPlayUI", dependencies: ["SourceAPI", "ListeningCore", "Localization"]),
    // The row of a source imports only `SourceAPI`; the mark lets its test target use the suite.
    .testTarget(name: "SourceFakeTests", dependencies: ["SourceFake", "ContractSuite"]),
    .testTarget(name: "LibraryCoreTests", dependencies: ["LibraryCore", "SourceFake"]),
    .testTarget(name: "SkinRetroTests", dependencies: ["SkinRetro"]),
    .testTarget(name: "FeatureAboutTests", dependencies: ["FeatureAbout"]),
  ]
)
