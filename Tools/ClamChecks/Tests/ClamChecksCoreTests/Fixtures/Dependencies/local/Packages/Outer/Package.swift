// swift-tools-version: 6.0

import PackageDescription

// A fixture of the check `dependencies` (DependenciesCheckTests): a package of the repository
// that names another one by a path inside the repository. That is no dependency.
let package = Package(
  name: "Outer",
  dependencies: [
    .package(path: "../Inner"),
    .package(path: "../../Packages/Inner"),
  ]
)
