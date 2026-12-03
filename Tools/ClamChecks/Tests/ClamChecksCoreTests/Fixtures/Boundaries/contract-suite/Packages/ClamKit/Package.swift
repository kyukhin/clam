// swift-tools-version: 6.0

import PackageDescription

// A fixture of the check `boundaries` (BoundariesCheckTests), read with the table of the repository,
// whose row of `ContractSuite` is made for tests: the targets that use it, and the ones that may.
let package = Package(
  name: "ClamKit",
  products: [
    .library(name: "SourceAPI", targets: ["SourceAPI"]),
    .library(name: "ContractSuite", targets: ["ContractSuite"]),
  ],
  targets: [
    .target(name: "SourceAPI"),
    .target(name: "ContractSuite", dependencies: ["SourceAPI"]),
    // A library that depends on the suite, and one that does so through the first.
    .target(name: "FeatureSuite", dependencies: ["ContractSuite"]),
    .target(name: "FeatureViaSuite", dependencies: ["FeatureSuite"]),
    // A library that does not name the suite in its manifest, and whose source imports it.
    .target(name: "LibraryCore", dependencies: ["SourceAPI"]),
    // Test targets that depend on the suite and import it, whatever the row of their own module
    // says: the row of the contract imports nothing.
    .testTarget(name: "SourceAPITests", dependencies: ["SourceAPI", "ContractSuite"]),
    .testTarget(name: "ContractSuiteTests", dependencies: ["ContractSuite"]),
  ]
)
