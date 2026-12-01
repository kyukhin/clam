// swift-tools-version: 6.0

import PackageDescription

// A fixture of the check `boundaries` (BoundariesCheckTests): the manifest of ClamKit names another
// package of `Packages/`, which rule 7 of ADR-0002 forbids.
let package = Package(
  name: "ClamKit",
  products: [.library(name: "SourceAPI", targets: ["SourceAPI"])],
  dependencies: [.package(path: "../SourceTelegram")],
  targets: [
    .target(name: "SourceAPI")
  ]
)
