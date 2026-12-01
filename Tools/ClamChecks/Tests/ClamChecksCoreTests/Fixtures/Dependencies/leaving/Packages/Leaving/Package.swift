// swift-tools-version: 6.0

import PackageDescription

// A fixture of the check `dependencies` (DependenciesCheckTests): a package that names two
// packages by paths that lead outside the repository, the second one through a folder of the
// repository first. The repository is two folders up from here.
let package = Package(
  name: "Leaving",
  dependencies: [
    .package(path: "../../../Outside"),
    .package(path: "../Inner/../../../Sneaky"),
  ]
)
