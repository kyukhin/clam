// swift-tools-version: 6.0

import PackageDescription

let package = Package(
  name: "ClamChecks",
  platforms: [.macOS(.v14)],
  products: [
    .executable(name: "clam-checks", targets: ["clam-checks"])
  ],
  targets: [
    .target(name: "ClamChecksCore"),
    .executableTarget(
      name: "clam-checks",
      dependencies: ["ClamChecksCore"]
    ),
    .testTarget(
      name: "ClamChecksCoreTests",
      dependencies: ["ClamChecksCore"],
      // Stored fixtures of the checks (small packages and a project file): data for the tests,
      // no sources of this target.
      exclude: ["Fixtures"]
    ),
  ],
  swiftLanguageModes: [.v6]
)
