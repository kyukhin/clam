// swift-tools-version: 6.0

import PackageDescription

// A fixture of the check `boundaries`: the stand-in for the Telegram package, which names ClamKit by a
// path inside the fixture.
let package = Package(
  name: "SourceTelegram",
  products: [.library(name: "SourceTelegram", targets: ["SourceTelegram"])],
  dependencies: [.package(path: "../ClamKit")],
  targets: [
    .target(
      name: "SourceTelegram",
      dependencies: [.product(name: "SourceAPI", package: "ClamKit")]),
    .testTarget(name: "SourceTelegramTests", dependencies: ["SourceTelegram"]),
  ]
)
