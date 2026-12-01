// swift-tools-version: 6.0

import PackageDescription

// A fixture of the check `dependencies` (DependenciesCheckTests): one package by a URL, one by a
// registry identity, and two binary targets, one by a URL and one by a path. Nothing is built.
let package = Package(
  name: "Declared",
  dependencies: [
    .package(url: "https://example.com/remote-package.git", from: "1.0.0"),
    .package(id: "example.registry-package", from: "1.0.0"),
  ],
  targets: [
    .binaryTarget(
      name: "RemoteBinary", url: "https://example.com/RemoteBinary.zip", checksum: "fixture"),
    .binaryTarget(name: "LocalBinary", path: "Binaries/LocalBinary.xcframework"),
  ]
)
