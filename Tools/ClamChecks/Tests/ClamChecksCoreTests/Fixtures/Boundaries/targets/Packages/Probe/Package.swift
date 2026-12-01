// swift-tools-version: 6.0

import PackageDescription

// A fixture of the check `boundaries`: test targets of other modules that use the Telegram stand-in and
// a skin, and one that uses `SourceFake`, which is fine.
let package = Package(
  name: "Probe",
  dependencies: [
    .package(path: "../ClamKit"),
    .package(path: "../SourceTelegram"),
  ],
  targets: [
    .testTarget(
      name: "FeatureTelegramTests",
      dependencies: [.product(name: "SourceTelegram", package: "SourceTelegram")]),
    .testTarget(
      name: "FeatureSkinTests",
      dependencies: [.product(name: "SkinRetro", package: "ClamKit")]),
    .testTarget(
      name: "FeatureFineTests",
      dependencies: [.product(name: "SourceFake", package: "ClamKit")]),
  ]
)
