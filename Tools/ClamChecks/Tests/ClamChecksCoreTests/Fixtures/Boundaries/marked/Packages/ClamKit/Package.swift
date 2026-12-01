// swift-tools-version: 6.0

import PackageDescription

// A fixture of the check `boundaries` (BoundariesCheckTests), read with a table that marks `SupportKit` as
// made for tests: the targets that use it, and the ones that may.
let package = Package(
  name: "ClamKit",
  products: [.library(name: "SourceAPI", targets: ["SourceAPI"])],
  targets: [
    .target(name: "SourceAPI"),
    .target(name: "SupportKit", dependencies: ["SourceAPI"]),
    // A library that depends on the marked module, and one that does so through the first.
    .target(name: "FeatureUser", dependencies: ["SupportKit"]),
    .target(name: "FeatureViaUser", dependencies: ["FeatureUser"]),
    // Test targets that depend on it, whatever the row of their own module says.
    .testTarget(name: "SourceAPITests", dependencies: ["SourceAPI", "SupportKit"]),
    .testTarget(name: "FeatureUserTests", dependencies: ["FeatureUser", "SupportKit"]),
    .testTarget(name: "SupportKitTests", dependencies: ["SupportKit"]),
  ]
)
