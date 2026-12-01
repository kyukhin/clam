import Foundation
import Testing

@testable import ClamChecksCore

/// C7 of the spec of E-01: `dependencies` fails on a dependency that `Config/allowed-dependencies.txt`
/// does not list. The stored fixtures are under `Fixtures/Dependencies`: each folder is a small
/// repository tree that a test copies into a temporary git repository.
@Suite struct DependenciesCheckTests {
  private static let listPath = "Config/allowed-dependencies.txt"
  private static let declaredManifest = "Packages/Declared/Package.swift"
  private static let projectPath = "Clam.xcodeproj/project.pbxproj"

  // The four declarations of the fixture `declared`, and the text that tells each message apart.
  private static let packageURL = "https://example.com/remote-package.git"
  private static let registryIdentity = "example.registry-package"
  private static let binaryURL = "https://example.com/RemoteBinary.zip"
  private static let binaryName = "LocalBinary"
  private static let binaryPath = "Binaries/LocalBinary.xcframework"

  struct Declaration: Sendable, CustomTestStringConvertible {
    let title: String
    /// The line of the list that allows it.
    let entry: String
    /// Text that is in its message and in no other message of the fixture.
    let marker: String

    var testDescription: String { title }
  }

  private static let declarations = [
    Declaration(title: "a package by a URL", entry: packageURL, marker: "package \(packageURL)"),
    Declaration(
      title: "a package by a registry identity", entry: registryIdentity,
      marker: "package \(registryIdentity)"),
    Declaration(
      title: "a binary target by a URL", entry: binaryURL, marker: "RemoteBinary at \(binaryURL)"),
    Declaration(
      title: "a binary target by a path", entry: binaryName,
      marker: "the path \(binaryPath)"),
  ]

  private func lines(_ outcome: TemporaryRepository.Outcome, of path: String) -> [String] {
    outcome.lines.filter { $0.hasPrefix("\(path): dependencies: ") }
  }

  private func makeRepository(with fixtures: String..., list: [String]? = nil) throws
    -> TemporaryRepository
  {
    let repository = try TemporaryRepository()
    for fixture in fixtures {
      try DependencyFixtures.install(fixture, into: repository)
    }
    if let list {
      try repository.write(Self.listPath, list.joined(separator: "\n") + "\n")
    }
    return repository
  }

  // MARK: What fails

  @Test func everyKindOfDependencyOfAManifestFailsWhenNoListExists() throws {
    let repository = try makeRepository(with: "declared")
    let outcome = repository.run(["dependencies"])
    #expect(outcome.status == 1)
    #expect(outcome.standardError == "")
    let found = lines(outcome, of: Self.declaredManifest)
    #expect(found.count == 4)
    #expect(outcome.lines.count == 4)
    for declaration in Self.declarations {
      #expect(
        found.filter { $0.contains(declaration.marker) }.count == 1, "\(declaration.title)")
    }
  }

  @Test func theMessageNamesTheDependencyAsItIsDeclared() throws {
    let repository = try makeRepository(with: "declared")
    let outcome = repository.run(["dependencies"])
    let sorted = lines(outcome, of: Self.declaredManifest)
    #expect(
      sorted.contains {
        $0.hasSuffix("package \(Self.packageURL) is not listed in " + Self.listPath)
      })
    #expect(
      sorted.contains { $0.contains("package \(Self.registryIdentity) (a registry identity)") })
    #expect(
      sorted.contains { $0.contains("binary target RemoteBinary at \(Self.binaryURL): the URL") })
    #expect(
      sorted.contains {
        $0.contains(
          "binary target \(Self.binaryName) at the path \(Self.binaryPath): the name \(Self.binaryName)"
        )
      })
  }

  @Test func aPackageByAURLInTheProjectFileFails() throws {
    let repository = try makeRepository(with: "project")
    let outcome = repository.run(["dependencies"])
    #expect(outcome.status == 1)
    let found = lines(outcome, of: Self.projectPath)
    #expect(found.contains { $0.contains("package \(Self.packageURL) is not listed") })
    #expect(
      found.allSatisfy { !$0.contains("Packages/Inside") },
      "a package of the repository is no dependency")
  }

  @Test func aListedPackageByAURLInTheProjectFilePasses() throws {
    let repository = try makeRepository(with: "project", list: [Self.packageURL, "../Outside"])
    let outcome = repository.run(["dependencies"])
    let found = lines(outcome, of: Self.projectPath)
    #expect(found.allSatisfy { !$0.contains(Self.packageURL) })
    #expect(found.count == 1, "only the package that leads outside is left")
  }

  // MARK: What the list allows

  @Test func aDependencyPassesWhenTheListHoldsItsLine() throws {
    let repository = try makeRepository(with: "declared")
    for declaration in Self.declarations {
      try repository.write(Self.listPath, declaration.entry + "\n")
      let outcome = repository.run(["dependencies"])
      let found = lines(outcome, of: Self.declaredManifest)
      #expect(found.count == 3, "\(declaration.title)")
      #expect(found.allSatisfy { !$0.contains(declaration.marker) }, "\(declaration.title)")
    }
  }

  @Test func theWholeListPassesAndTheOrderAndTheCommentsDoNotMatter() throws {
    let repository = try makeRepository(
      with: "declared",
      list: [
        "# the third-party code", Self.binaryName, "", Self.binaryURL, "#", Self.registryIdentity,
        Self.packageURL,
      ])
    let outcome = repository.run(["dependencies"])
    #expect(outcome.status == 0)
    #expect(outcome.standardOutput == "")
    #expect(outcome.standardError == "")
  }

  @Test func anEmptyLineAndACommentAreNoEntries() throws {
    let comments =
      Self.declarations.map { "# " + $0.entry } + Self.declarations.map { "#" + $0.entry }
    let repository = try makeRepository(with: "declared", list: comments + ["", "", "#"])
    let outcome = repository.run(["dependencies"])
    #expect(outcome.status == 1)
    #expect(lines(outcome, of: Self.declaredManifest).count == 4)
  }

  @Test func aLineThatDiffersFromTheDeclarationDoesNotAllowIt() throws {
    let wrong: [(Declaration, [String])] = [
      (
        Self.declarations[0],
        [
          "https://example.org/remote-package.git", "https://example.com/remote-package",
          Self.packageURL + ".git", Self.packageURL + " ", " " + Self.packageURL,
          Self.packageURL.uppercased(), "http://example.com/remote-package.git",
        ]
      ),
      (
        Self.declarations[1],
        ["Example.Registry-Package", "example.registry-package.git", "example.registry"]
      ),
      (
        Self.declarations[2],
        [
          "https://example.com/RemoteBinary", Self.binaryURL + ".git",
          "https://example.org/RemoteBinary.zip", "RemoteBinary",
        ]
      ),
      (Self.declarations[3], [Self.binaryPath, "localbinary", "LocalBinary.xcframework"]),
    ]
    let repository = try makeRepository(with: "declared")
    for (declaration, entries) in wrong {
      for entry in entries {
        try repository.write(Self.listPath, entry + "\n")
        let outcome = repository.run(["dependencies"])
        let found = lines(outcome, of: Self.declaredManifest)
        #expect(
          found.filter { $0.contains(declaration.marker) }.count == 1,
          "\(declaration.title), the line '\(entry)'")
      }
    }
  }

  @Test func aMissingListIsAListWithoutAnEntry() throws {
    let repository = try makeRepository(with: "declared")
    #expect(!FileManager.default.fileExists(atPath: repository.root + "/" + Self.listPath))
    let outcome = repository.run(["dependencies"])
    #expect(outcome.status == 1)
    #expect(outcome.standardError == "")
  }

  // MARK: Paths

  @Test func aPackageNamedByAPathThatLeadsOutsideFailsAndCannotBeListed() throws {
    let repository = try makeRepository(with: "leaving")
    let outside = URL(fileURLWithPath: repository.root).deletingLastPathComponent().path
    let entries = [
      "../../../Outside", "../../../Sneaky", "../Inner/../../../Sneaky", "../../Outside",
      "Outside", outside + "/Outside", outside + "/Sneaky",
    ]
    for list in [[], entries] {
      try repository.write(Self.listPath, list.joined(separator: "\n") + "\n")
      let outcome = repository.run(["dependencies"])
      #expect(outcome.status == 1)
      let found = lines(outcome, of: "Packages/Leaving/Package.swift")
      #expect(found.count == 2, "the list holds \(list.count) lines")
      for path in ["../../../Outside", "../../../Sneaky"] {
        #expect(
          found.contains {
            $0.contains("package at the path \(path) leads outside the repository")
          },
          "\(path), the list holds \(list.count) lines")
      }
    }
  }

  @Test func aPackageNamedByAPathInsideTheRepositoryIsNoDependency() throws {
    // The project names a local package, and that package names another one by two paths.
    let repository = try makeRepository(with: "local")
    let outcome = repository.run(["dependencies"])
    #expect(outcome.status == 0)
    #expect(outcome.standardOutput == "")
    #expect(outcome.standardError == "")
  }

  @Test func theLocalPackageOfTheProjectThatLeadsOutsideFailsEvenWhenListed() throws {
    let repository = try makeRepository(
      with: "project",
      list: [Self.packageURL, "../Outside", "Packages/Inside", "../../Outside"])
    let outcome = repository.run(["dependencies"])
    #expect(outcome.status == 1)
    let found = lines(outcome, of: Self.projectPath)
    #expect(found.count == 1)
    #expect(found.first?.contains("package at the path ../Outside leads outside") == true)
  }

  // MARK: What is read

  @Test func theManifestOfTheToolAndEveryPackageUnderPackagesAreRead() throws {
    let repository = try TemporaryRepository()
    let other = "https://example.com/other-package.git"
    for (path, url) in [
      ("Tools/ClamChecks/Package.swift", Self.packageURL), ("Packages/Zed/Package.swift", other),
    ] {
      try repository.write(
        path,
        """
        // swift-tools-version: 6.0

        import PackageDescription

        let package = Package(
          name: "Zed",
          dependencies: [.package(url: "\(url)", from: "1.0.0")]
        )

        """)
    }
    let outcome = repository.run(["dependencies"])
    #expect(outcome.status == 1)
    #expect(outcome.lines.count == 2)
    #expect(
      lines(outcome, of: "Tools/ClamChecks/Package.swift").first?.contains(Self.packageURL) == true)
    #expect(lines(outcome, of: "Packages/Zed/Package.swift").first?.contains(other) == true)
  }

  @Test func aDependencyNamedByARelativeURLThatLeadsOutsideFails() throws {
    let repository = try TemporaryRepository()
    try repository.write(
      "Packages/Zed/Package.swift",
      """
      // swift-tools-version: 6.0

      import PackageDescription

      let package = Package(
        name: "Zed",
        dependencies: [.package(url: "../../../Elsewhere", from: "1.0.0")]
      )

      """)
    let outcome = repository.run(["dependencies"])
    #expect(outcome.status == 1)
    #expect(
      outcome.lines.count == 1
        && outcome.lines[0].contains("package at the path ../../../Elsewhere leads outside"))
  }

  @Test func theFixturesUnderTheTestsOfTheToolAndOtherFilesAreNotRead() throws {
    let repository = try TemporaryRepository()
    // The manifest of the tool is clean. Every stored fixture lies where the tests keep them, and
    // a manifest with every kind of dependency lies in places the check does not read.
    try repository.write(
      "Tools/ClamChecks/Package.swift",
      "// swift-tools-version: 6.0\n\nimport PackageDescription\n\nlet package = Package(name: \"T\")\n"
    )
    let directory = "Tools/ClamChecks/Tests/ClamChecksCoreTests/Fixtures/Dependencies"
    for fixture in ["declared", "local", "leaving", "project"] {
      try DependencyFixtures.install(fixture, into: repository, below: directory + "/" + fixture)
    }
    let declared = try repository.read(
      directory + "/declared/" + Self.declaredManifest)
    for path in [
      "Packages/Nested/Deeper/Package.swift", "Packages/Package.swift", "Package.swift",
      "Sub/Package.swift", "App/Package.swift", "Tools/Package.swift",
      "Tools/Other/Package.swift", "Tools/ClamChecks/Sub/Package.swift",
    ] {
      try repository.write(path, declared)
    }
    let project = try repository.read(directory + "/project/" + Self.projectPath)
    for path in ["Other.xcodeproj/project.pbxproj", "Sub/Clam.xcodeproj/project.pbxproj"] {
      try repository.write(path, project)
    }
    let outcome = repository.run(["dependencies"])
    #expect(outcome.standardOutput == "")
    #expect(outcome.standardError == "")
    #expect(outcome.status == 0)
  }

  @Test func aRepositoryWithoutAProjectFileAndWithoutPackagesHasNothingToReport() throws {
    let repository = try TemporaryRepository()
    try repository.write("README.md", "text\n")
    let outcome = repository.run(["dependencies"])
    #expect(outcome.status == 0)
    #expect(outcome.standardOutput == "")
    #expect(outcome.standardError == "")
  }

  // MARK: Errors and the tree

  @Test func aManifestThatCannotBeEvaluatedGivesStatus2AndTheOtherFilesAreStillChecked() throws {
    let repository = try makeRepository(with: "project")
    try repository.write("Packages/Broken/Package.swift", "this is not a manifest\n")
    let outcome = repository.run(["dependencies"])
    #expect(outcome.status == 2)
    #expect(
      outcome.standardError.contains(
        "clam-checks: Packages/Broken/Package.swift: the manifest cannot be evaluated"))
    #expect(lines(outcome, of: Self.projectPath).contains { $0.contains(Self.packageURL) })
    #expect(lines(outcome, of: "Packages/Broken/Package.swift") == [])
  }

  @Test func aBinaryTargetWhoseNameStartsWithAHashIsNotAllowedByACommentLine() throws {
    // A comment line can equal a declaration only when the declaration starts with a hash sign.
    let repository = try TemporaryRepository()
    try repository.write(
      "Packages/Zed/Package.swift",
      """
      // swift-tools-version: 6.0

      import PackageDescription

      let package = Package(
        name: "Zed",
        targets: [.binaryTarget(name: "#Hash", path: "Binaries/Hash.xcframework")]
      )

      """)
    try repository.write(Self.listPath, "#Hash\n")
    let outcome = repository.run(["dependencies"])
    #expect(outcome.status == 1)
    #expect(outcome.lines.count == 1)
    #expect(outcome.lines.first?.contains("binary target #Hash at the path") == true)
  }

  @Test func aPackageNamedByAnAbsolutePathIsShownAsDeclared() throws {
    let repository = try TemporaryRepository()
    try repository.write(
      "Packages/Zed/Package.swift",
      """
      // swift-tools-version: 6.0

      import PackageDescription

      let package = Package(
        name: "Zed",
        dependencies: [
          .package(path: "/abs/elsewhere"),
          .package(url: "file:///etc/outside", from: "1.0.0"),
        ]
      )

      """)
    let outcome = repository.run(["dependencies"])
    #expect(outcome.status == 1)
    #expect(outcome.lines.count == 2)
    #expect(
      outcome.lines.contains {
        $0.hasSuffix(
          "package at the path /abs/elsewhere leads outside the repository and cannot be listed")
      })
    #expect(
      outcome.lines.contains { $0.contains("package at the path /etc/outside leads outside") })
  }

  @Test func aProjectFileThatIsNoPropertyListGivesStatus2() throws {
    let repository = try makeRepository(with: "declared")
    try repository.write(Self.projectPath, "{ objects = ( \n")
    let outcome = repository.run(["dependencies"])
    #expect(outcome.status == 2)
    #expect(
      outcome.standardError.contains(
        "clam-checks: \(Self.projectPath): cannot be read as a property list"))
    #expect(lines(outcome, of: Self.declaredManifest).count == 4)
  }

  @Test func theCheckWritesNothingIntoTheTree() throws {
    let repository = try makeRepository(with: "declared", "local", "project")
    try repository.write(Self.listPath, "# nothing\n")
    let before = try snapshot(of: repository)
    let outcome = repository.run(["dependencies"])
    #expect(outcome.status == 1)
    let after = try snapshot(of: repository)
    #expect(after == before)
    for name in [".build", ".swiftpm", "Package.resolved"] {
      #expect(!after.keys.contains { $0.contains(name) }, "\(name)")
    }
  }

  @Test func theScratchFolderIsMadeUnderTheTemporaryFolderOfTheCallerAndRemoved() throws {
    let repository = try makeRepository(with: "declared")
    // A temporary folder that only this test uses, so that no other test is counted.
    let temporary = URL(fileURLWithPath: NSTemporaryDirectory())
      .appendingPathComponent("clam-checks-tmpdir-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: temporary, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: temporary) }
    var environment = repository.environment
    environment["TMPDIR"] = temporary.path
    let outcome = repository.run(["dependencies"], environment: environment)
    #expect(outcome.status == 1)
    #expect(lines(outcome, of: Self.declaredManifest).count == 4)
    // Nothing is left: not the scratch folder, and not what `swift package` makes in its own
    // temporary folder (a lock file and a folder for each manifest).
    #expect(try FileManager.default.contentsOfDirectory(atPath: temporary.path) == [])
  }

  /// Every file and folder below the root except what git keeps, with the content of the files.
  private func snapshot(of repository: TemporaryRepository) throws -> [String: Data] {
    var found: [String: Data] = [:]
    let enumerator = try #require(FileManager.default.enumerator(atPath: repository.root))
    for case let path as String in enumerator where path != ".git" && !path.hasPrefix(".git/") {
      let full = repository.root + "/" + path
      var isDirectory: ObjCBool = false
      FileManager.default.fileExists(atPath: full, isDirectory: &isDirectory)
      found[isDirectory.boolValue ? path + "/" : path] =
        isDirectory.boolValue ? Data() : try Data(contentsOf: URL(fileURLWithPath: full))
    }
    return found
  }

  // MARK: The repository

  @Test func theListOfTheRepositoryHasNoEntry() throws {
    let text = try RepositoryFile.read(Self.listPath)
    let entries = text.split(separator: "\n", omittingEmptySubsequences: true)
      .filter { !$0.hasPrefix("#") }
    #expect(entries.isEmpty)
    #expect(text.hasPrefix("# "), "the file says what it is for")
    #expect(text.contains("docs/architecture/adr/0001-native-swift-stack.md"))
  }

  @Test func theRepositoryPasses() throws {
    var root = URL(fileURLWithPath: #filePath)
    for _ in 0..<5 {
      root.deleteLastPathComponent()
    }
    nonisolated(unsafe) var standardOutput = ""
    nonisolated(unsafe) var standardError = ""
    let status = CommandLineTool.run(
      arguments: ["dependencies"], currentDirectory: root.path,
      environment: ProcessInfo.processInfo.environment,
      output: OutputStreams(
        standardOutput: { standardOutput += $0 }, standardError: { standardError += $0 }))
    #expect(standardOutput == "")
    #expect(standardError == "")
    #expect(status == 0)
  }
}

/// The path helpers that decide where a package named by a path lies.
@Suite struct LexicalPathTests {
  @Test func foldsDotsAndRepeatedSlashes() {
    #expect(LexicalPath.normalize("/a/./b//c/../d") == "/a/b/d")
    #expect(LexicalPath.normalize("/a/b/../../..") == "/")
    #expect(LexicalPath.normalize("/") == "/")
    #expect(LexicalPath.normalize("/a/b/") == "/a/b")
  }

  @Test func resolvesATextAgainstAFolder() {
    #expect(LexicalPath.resolve("../Outside", against: "/r/Packages/X") == "/r/Packages/Outside")
    #expect(LexicalPath.resolve("/abs/path", against: "/r") == "/abs/path")
    #expect(LexicalPath.resolve("A/../../B", against: "/r/x") == "/r/B")
  }

  @Test func insideMeansTheRootOrBelowIt() {
    #expect(LexicalPath.isInside("/r", root: "/r"))
    #expect(LexicalPath.isInside("/r/Packages/Y", root: "/r"))
    #expect(LexicalPath.isInside("/r/Packages/../Y", root: "/r"))
    #expect(!LexicalPath.isInside("/rr", root: "/r"))
    #expect(!LexicalPath.isInside("/r/../Y", root: "/r"))
    #expect(!LexicalPath.isInside("/", root: "/r"))
  }

  @Test func givesThePathFromOneFolderToAnother() {
    #expect(LexicalPath.relative(from: "/r/Packages/X", to: "/r/Outside") == "../../Outside")
    #expect(LexicalPath.relative(from: "/r/Packages/X", to: "/r/Packages/X") == ".")
    #expect(LexicalPath.relative(from: "/r", to: "/r/a/b") == "a/b")
    #expect(LexicalPath.relative(from: "/r/p", to: "/o/Outside") == "../../o/Outside")
  }
}

/// Copies a stored fixture of `Fixtures/Dependencies` into a temporary repository.
enum DependencyFixtures {
  static func install(
    _ name: String, into repository: TemporaryRepository, below prefix: String = "",
    file: String = #filePath
  ) throws {
    let base = URL(fileURLWithPath: file).deletingLastPathComponent()
      .appendingPathComponent("Fixtures/Dependencies/\(name)").path
    let enumerator = try #require(FileManager.default.enumerator(atPath: base))
    for case let path as String in enumerator {
      var isDirectory: ObjCBool = false
      FileManager.default.fileExists(atPath: base + "/" + path, isDirectory: &isDirectory)
      if isDirectory.boolValue {
        continue
      }
      let content = try Data(contentsOf: URL(fileURLWithPath: base + "/" + path))
      try repository.write(prefix.isEmpty ? path : prefix + "/" + path, Array(content))
    }
  }
}
