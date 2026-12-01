// swift-tools-version: 6.0

import PackageDescription

// A fixture of the check `boundaries` (BoundariesCheckTests): one target for each case of rules 1 and 2
// and for a target that fits no row. Nothing is built.
let package = Package(
  name: "ClamKit",
  products: [
    .library(name: "SourceAPI", targets: ["SourceAPI"]),
    .library(name: "SourceFake", targets: ["SourceFake"]),
    .library(name: "SkinRetro", targets: ["SkinRetro"]),
  ],
  targets: [
    .target(name: "SourceAPI"),
    .target(name: "SourceFake", dependencies: ["SourceAPI"]),
    .target(name: "DesignSystem"),
    .target(name: "SkinRetro", dependencies: ["DesignSystem"]),
    .target(name: "FeatureAbout", dependencies: ["SourceAPI"]),
    .testTarget(name: "FeatureAboutTests", dependencies: ["FeatureAbout"]),
    // A library that depends on a concrete source, and one that does so through the first.
    .target(name: "FeatureDirect", dependencies: ["SourceAPI", "SourceFake"]),
    .target(name: "FeatureThrough", dependencies: ["FeatureDirect"]),
    // A library with a skin in its closure.
    .target(name: "FeatureSkin", dependencies: ["SkinRetro"]),
    // Its manifest lets it import `FeatureAbout`, and its source does.
    .target(name: "FeatureCloser", dependencies: ["FeatureAbout"]),
    // A target whose name fits no row.
    .target(name: "Mystery"),
  ]
)
