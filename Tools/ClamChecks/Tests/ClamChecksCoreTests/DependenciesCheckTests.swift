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

// MARK: Which manifests are read (T11)

/// A manifest, a project file and the other texts that the tests of the walk build. They hold
/// reserved `example.com` names and nothing that is built.
extension DependenciesCheckTests {
  private static let smuggledURL = "https://example.com/smuggled.git"
  private static let otherURL = "https://example.com/other.git"

  private static func byPath(_ path: String) -> String {
    ".package(path: \"\(path)\")"
  }

  private static func byURL(_ url: String) -> String {
    ".package(url: \"\(url)\", from: \"1.0.0\")"
  }

  private static func manifest(dependencies: [String] = [], targets: [String] = []) -> String {
    var text =
      "// swift-tools-version: 6.0\n\nimport PackageDescription\n\nlet package = Package(\n"
      + "  name: \"Probe\""
    if !dependencies.isEmpty {
      text += ",\n  dependencies: [\n" + dependencies.map { "    \($0)," }.joined(separator: "\n")
      text += "\n  ]"
    }
    if !targets.isEmpty {
      text += ",\n  targets: [\n" + targets.map { "    \($0)," }.joined(separator: "\n")
      text += "\n  ]"
    }
    return text + "\n)\n"
  }

  /// A project file in the old text form that names the packages by paths and by URLs.
  private static func projectFile(local: [String] = [], remote: [String] = []) -> String {
    var objects = ""
    for (index, path) in local.enumerated() {
      objects +=
        "    L\(index) = {\n      isa = XCLocalSwiftPackageReference;\n"
        + "      relativePath = \"\(path)\";\n    };\n"
    }
    for (index, url) in remote.enumerated() {
      objects +=
        "    R\(index) = {\n      isa = XCRemoteSwiftPackageReference;\n"
        + "      repositoryURL = \"\(url)\";\n    };\n"
    }
    return "// !$*UTF8*$!\n{\n  objects = {\n" + objects + "  };\n}\n"
  }

  /// What the check evaluated, run without the output format. A walk that does not end stops
  /// after `maximumEvaluations` manifests with a problem, which fails the test: it does not hang.
  private func evaluated(in repository: TemporaryRepository, maximumEvaluations: Int = 50) throws
    -> [String]
  {
    let git = try GitRepository.locate(from: repository.root, environment: repository.environment)
    let inspection = try DependenciesCheck().inspect(git, maximumEvaluations: maximumEvaluations)
    try #require(inspection.problems.isEmpty, "\(inspection.problems)")
    return inspection.evaluated
  }

  // MARK: AC1: the walk

  @Test func aPackageOfTheRepositoryThatAManifestNamesByAPathIsReadToo() throws {
    // The probe of QA (docs/qa/0056.md, N2): both packages lie inside the repository.
    let repository = try TemporaryRepository()
    try repository.write(
      "Packages/Kit/Package.swift",
      Self.manifest(dependencies: [Self.byPath("../../Vendor/X"), Self.byPath("Nested/Sub")]))
    try repository.write(
      "Vendor/X/Package.swift", Self.manifest(dependencies: [Self.byURL(Self.smuggledURL)]))
    try repository.write(
      "Packages/Kit/Nested/Sub/Package.swift",
      Self.manifest(dependencies: [Self.byURL(Self.smuggledURL)]))
    let outcome = repository.run(["dependencies"])
    #expect(outcome.status == 1)
    #expect(outcome.standardError == "")
    #expect(outcome.lines.count == 2)
    for path in ["Vendor/X/Package.swift", "Packages/Kit/Nested/Sub/Package.swift"] {
      let found = lines(outcome, of: path)
      #expect(found.count == 1, "\(path)")
      #expect(found.first?.contains("package \(Self.smuggledURL) is not listed") == true)
    }

    try repository.write(Self.listPath, Self.smuggledURL + "\n")
    let listed = repository.run(["dependencies"])
    #expect(listed.status == 0)
    #expect(listed.standardOutput == "")
    #expect(listed.standardError == "")
  }

  @Test func aChainOfThreePackagesIsFollowedToItsEnd() throws {
    let repository = try TemporaryRepository()
    try repository.write(
      "Packages/First/Package.swift",
      Self.manifest(dependencies: [Self.byPath("../../Libs/Second")])
    )
    try repository.write(
      "Libs/Second/Package.swift", Self.manifest(dependencies: [Self.byPath("../Third")]))
    try repository.write(
      "Libs/Third/Package.swift",
      Self.manifest(
        dependencies: [Self.byURL(Self.smuggledURL)],
        targets: [".binaryTarget(name: \"Blob\", path: \"Blob.xcframework\")"]))
    let outcome = repository.run(["dependencies"])
    #expect(outcome.status == 1)
    #expect(outcome.lines.count == 2)
    let found = lines(outcome, of: "Libs/Third/Package.swift")
    #expect(found.count == 2)
    #expect(found.contains { $0.contains("package \(Self.smuggledURL) is not listed") })
    #expect(found.contains { $0.contains("binary target Blob at the path Blob.xcframework") })
  }

  @Test func aPackageThatOnlyTheProjectFileNamesByAPathIsRead() throws {
    let repository = try TemporaryRepository()
    try repository.write(Self.projectPath, Self.projectFile(local: ["Libs/Only"]))
    try repository.write(
      "Libs/Only/Package.swift", Self.manifest(dependencies: [Self.byURL(Self.smuggledURL)]))
    let outcome = repository.run(["dependencies"])
    #expect(outcome.status == 1)
    #expect(outcome.lines.count == 1)
    #expect(lines(outcome, of: "Libs/Only/Package.swift").first?.contains(Self.smuggledURL) == true)
  }

  @Test func aPackageThatTheProjectAndAFolderOfPackagesBothNameIsReadOnce() throws {
    let repository = try TemporaryRepository()
    try repository.write(Self.projectPath, Self.projectFile(local: ["Packages/Zed"]))
    try repository.write(
      "Packages/Zed/Package.swift", Self.manifest(dependencies: [Self.byURL(Self.smuggledURL)]))
    let outcome = repository.run(["dependencies"])
    #expect(outcome.status == 1)
    #expect(lines(outcome, of: "Packages/Zed/Package.swift").count == 1)
    #expect(outcome.lines.count == 1)
    #expect(try evaluated(in: repository) == ["Packages/Zed"])
  }

  @Test func aPackageAtTheRootOfTheRepositoryThatTheProjectNamesIsRead() throws {
    let repository = try TemporaryRepository()
    try repository.write(Self.projectPath, Self.projectFile(local: ["."]))
    try repository.write("Package.swift", Self.manifest(dependencies: [Self.byURL(Self.otherURL)]))
    let outcome = repository.run(["dependencies"])
    #expect(outcome.status == 1)
    #expect(outcome.lines.count == 1)
    #expect(lines(outcome, of: "Package.swift").first?.contains(Self.otherURL) == true)
  }

  @Test func aNamedPackageThatCannotBeEvaluatedGivesStatus2AndTheOthersAreStillRead() throws {
    let repository = try TemporaryRepository()
    try repository.write(
      "Packages/Kit/Package.swift",
      Self.manifest(dependencies: [
        Self.byPath("../../Libs/Broken"), Self.byURL(Self.smuggledURL),
      ]))
    try repository.write("Libs/Broken/Package.swift", "this is not a manifest\n")
    let outcome = repository.run(["dependencies"])
    #expect(outcome.status == 2)
    #expect(
      outcome.standardError.contains(
        "clam-checks: Libs/Broken/Package.swift: the manifest cannot be evaluated"))
    #expect(lines(outcome, of: "Packages/Kit/Package.swift").count == 1)
  }

  // MARK: AC2: the end of the walk

  @Test func packagesThatNameEachOtherAndAPackageThatNamesItselfAreEachReadOnce() throws {
    let repository = try TemporaryRepository()
    try repository.write(
      "Packages/First/Package.swift",
      Self.manifest(dependencies: [
        Self.byPath("../../Libs/Second"), Self.byPath("."), Self.byURL(Self.smuggledURL),
      ]))
    try repository.write(
      "Libs/Second/Package.swift",
      Self.manifest(dependencies: [
        Self.byPath("../../Packages/First"), Self.byPath("."), Self.byURL(Self.otherURL),
      ]))
    // First, bounded: a walk that forgets what it read stops with a problem here, and the test
    // ends before the unbounded run below.
    #expect(try evaluated(in: repository).sorted() == ["Libs/Second", "Packages/First"])
    let outcome = repository.run(["dependencies"])
    #expect(outcome.status == 1)
    #expect(outcome.standardError == "")
    #expect(outcome.lines.count == 2)
    let first = lines(outcome, of: "Packages/First/Package.swift")
    let second = lines(outcome, of: "Libs/Second/Package.swift")
    #expect(first.count == 1 && first[0].contains(Self.smuggledURL))
    #expect(second.count == 1 && second[0].contains(Self.otherURL))
  }

  @Test func aWalkThatPassesTheCapOnEvaluationsStopsWithAProblem() throws {
    let repository = try TemporaryRepository()
    try repository.write(
      "Packages/First/Package.swift",
      Self.manifest(dependencies: [Self.byPath("../../Libs/Second")])
    )
    try repository.write("Libs/Second/Package.swift", Self.manifest())
    let located = try GitRepository.locate(
      from: repository.root, environment: repository.environment)
    let inspection = try DependenciesCheck().inspect(located, maximumEvaluations: 1)
    #expect(inspection.evaluated == ["Packages/First"])
    #expect(inspection.problems.count == 1)
    #expect("\(inspection.problems[0])".contains("did not end"))
  }

  @Test func aPathThatLeavesTheRepositoryFailsAsBeforeAndIsNotFollowed() throws {
    let repository = try makeRepository(with: "leaving")
    // The two packages that `Packages/Leaving` names lie in the folder that holds the repository.
    for folder in ["Outside", "Sneaky"] {
      try repository.writeOutside(
        folder + "/Package.swift", Self.manifest(dependencies: [Self.byURL(Self.smuggledURL)]))
    }
    let outcome = repository.run(["dependencies"])
    #expect(outcome.status == 1)
    #expect(outcome.lines.count == 2)
    #expect(outcome.lines.allSatisfy { $0.contains("leads outside the repository") })
    #expect(outcome.lines.allSatisfy { !$0.contains(Self.smuggledURL) })
  }

  @Test func aManifestThatNothingNamesIsNotRead() throws {
    let repository = try TemporaryRepository()
    try repository.write(
      "Packages/Kit/Package.swift", Self.manifest(dependencies: [Self.byPath("../../Libs/Named")]))
    try repository.write("Libs/Named/Package.swift", Self.manifest())
    for path in ["Libs/Orphan/Package.swift", "Packages/Kit/Nested/Package.swift"] {
      try repository.write(path, Self.manifest(dependencies: [Self.byURL(Self.smuggledURL)]))
    }
    let outcome = repository.run(["dependencies"])
    #expect(outcome.status == 0)
    #expect(outcome.standardOutput == "")
    #expect(try evaluated(in: repository).sorted() == ["Libs/Named", "Packages/Kit"])
  }

  // MARK: AC3: a package without a manifest in the checked set

  enum Gone: String, CaseIterable, Sendable, CustomTestStringConvertible {
    case folderMissing = "the folder is missing"
    case noManifest = "the folder holds no Package.swift"
    case ignoredByGitignore = "a .gitignore ignores the manifest"
    case ignoredByInfoExclude = "info/exclude ignores the manifest"
    case folderIsALink = "the folder is a symbolic link"

    var testDescription: String { rawValue }

    static let folder = "Libs/Gone"

    func prepare(_ repository: TemporaryRepository) throws {
      let manifest = "Libs/Gone/Package.swift"
      let declaring = DependenciesCheckTests.manifest(
        dependencies: [DependenciesCheckTests.byURL(DependenciesCheckTests.smuggledURL)])
      switch self {
      case .folderMissing:
        break
      case .noManifest:
        try repository.write("Libs/Gone/README.md", "text\n")
      case .ignoredByGitignore:
        try repository.write(manifest, declaring)
        try repository.write(".gitignore", manifest + "\n")
      case .ignoredByInfoExclude:
        try repository.write(manifest, declaring)
        try repository.write(".git/info/exclude", manifest + "\n")
      case .folderIsALink:
        let target = try repository.writeOutside("linked/Package.swift", declaring)
        try repository.makeSymbolicLink(
          Self.folder, to: URL(fileURLWithPath: target).deletingLastPathComponent().path)
      }
    }
  }

  @Test(arguments: Gone.allCases)
  func aPackageNamedByAManifestThatHasNoManifestInTheCheckedSetFailsOnTheManifest(_ reason: Gone)
    throws
  {
    let repository = try TemporaryRepository()
    try repository.write(
      "Packages/Kit/Package.swift", Self.manifest(dependencies: [Self.byPath("../../Libs/Gone")]))
    try reason.prepare(repository)
    let outcome = repository.run(["dependencies"])
    #expect(outcome.status == 1, "\(reason.rawValue)")
    #expect(outcome.standardError == "")
    #expect(outcome.lines.count == 1, "\(reason.rawValue): \(outcome.lines)")
    let found = lines(outcome, of: "Packages/Kit/Package.swift")
    #expect(found.count == 1)
    #expect(
      found.first?.contains("package at the path ../../Libs/Gone has no Package.swift") == true)
    #expect(outcome.lines.allSatisfy { !$0.contains(Self.smuggledURL) }, "never evaluated")
  }

  @Test(arguments: Gone.allCases)
  func aPackageNamedByTheProjectFileThatHasNoManifestInTheCheckedSetFailsOnTheProjectFile(
    _ reason: Gone
  ) throws {
    let repository = try TemporaryRepository()
    try repository.write(Self.projectPath, Self.projectFile(local: ["Libs/Gone"]))
    try reason.prepare(repository)
    let outcome = repository.run(["dependencies"])
    #expect(outcome.status == 1, "\(reason.rawValue)")
    #expect(outcome.lines.count == 1, "\(reason.rawValue): \(outcome.lines)")
    let found = lines(outcome, of: Self.projectPath)
    #expect(found.first?.contains("package at the path Libs/Gone has no Package.swift") == true)
    #expect(outcome.lines.allSatisfy { !$0.contains(Self.smuggledURL) }, "never evaluated")
  }

  @Test func aPackageNamedTwiceThatHasNoManifestIsOneViolationOnEachFileThatNamesIt() throws {
    let repository = try TemporaryRepository()
    try repository.write(
      "Packages/Kit/Package.swift",
      Self.manifest(dependencies: [Self.byPath("../../Libs/Gone"), Self.byPath("../../Libs/Gone/")])
    )
    try repository.write(Self.projectPath, Self.projectFile(local: ["Libs/Gone"]))
    let outcome = repository.run(["dependencies"])
    #expect(outcome.lines.count == 2)
    #expect(lines(outcome, of: "Packages/Kit/Package.swift").count == 1)
    #expect(lines(outcome, of: Self.projectPath).count == 1)
  }

  // MARK: AC4: a version-specific manifest

  enum Placement: String, CaseIterable, Sendable, CustomTestStringConvertible {
    case tracked = "tracked"
    case untracked = "untracked and not ignored"
    case ignored = "ignored by git"
    case link = "a symbolic link"

    var testDescription: String { rawValue }

    /// Puts the file `path` into the repository in this way.
    func place(_ path: String, in repository: TemporaryRepository) throws {
      switch self {
      case .tracked:
        try repository.write(path, DependenciesCheckTests.manifest())
        try repository.add(path)
      case .untracked:
        try repository.write(path, DependenciesCheckTests.manifest())
      case .ignored:
        try repository.write(path, DependenciesCheckTests.manifest())
        try repository.write(".git/info/exclude", path + "\n")
      case .link:
        let target = try repository.writeOutside(
          "linked/Package.swift", DependenciesCheckTests.manifest())
        try repository.makeSymbolicLink(path, to: target)
      }
    }
  }

  static let versionSpecificNames = [
    "Package@swift-6.swift", "Package@swift-5.9.swift", "Package@swift-6.4.2.swift",
    "Package@swift-7.swift", "package@SWIFT-6.swift",
  ]

  @Test(arguments: versionSpecificNames, Placement.allCases)
  func aVersionSpecificManifestFailsInEveryPlacement(_ name: String, _ placement: Placement) throws
  {
    let repository = try TemporaryRepository()
    try repository.write(
      "Packages/Zed/Package.swift", Self.manifest(dependencies: [Self.byURL(Self.smuggledURL)]))
    try placement.place("Packages/Zed/" + name, in: repository)
    let outcome = repository.run(["dependencies"])
    #expect(outcome.status == 1, "\(name), \(placement.rawValue)")
    #expect(outcome.standardError == "")
    #expect(outcome.lines.count == 1, "\(name), \(placement.rawValue): \(outcome.lines)")
    let found = lines(outcome, of: "Packages/Zed/" + name)
    #expect(found.count == 1)
    #expect(found.first?.contains("a version-specific manifest") == true)
    #expect(
      outcome.lines.allSatisfy { !$0.contains(Self.smuggledURL) }, "the folder is not evaluated")
  }

  enum Folder: String, CaseIterable, Sendable, CustomTestStringConvertible {
    case tool = "Tools/ClamChecks"
    case packages = "Packages/Zed"
    case namedByTheProjectFile = "Libs/ByProject"
    case namedByAManifest = "Libs/ByManifest"

    var testDescription: String { rawValue }

    /// Puts a manifest into the folder that declares a URL, and whatever names the folder.
    func prepare(_ repository: TemporaryRepository) throws {
      try repository.write(
        rawValue + "/Package.swift",
        DependenciesCheckTests.manifest(
          dependencies: [DependenciesCheckTests.byURL(DependenciesCheckTests.smuggledURL)]))
      switch self {
      case .namedByTheProjectFile:
        try repository.write(
          DependenciesCheckTests.projectPath,
          DependenciesCheckTests.projectFile(local: [rawValue]))
      case .namedByAManifest:
        try repository.write(
          "Packages/Kit/Package.swift",
          DependenciesCheckTests.manifest(dependencies: [
            DependenciesCheckTests.byPath("../../" + rawValue)
          ]))
      case .tool, .packages:
        break
      }
    }
  }

  @Test(arguments: Folder.allCases, Placement.allCases)
  func aVersionSpecificManifestFailsInEveryFolderThatIsRead(
    _ folder: Folder, _ placement: Placement
  ) throws {
    let repository = try TemporaryRepository()
    try folder.prepare(repository)
    try placement.place(folder.rawValue + "/Package@swift-6.swift", in: repository)
    let outcome = repository.run(["dependencies"])
    #expect(outcome.status == 1, "\(folder.rawValue), \(placement.rawValue)")
    #expect(outcome.lines.count == 1, "\(folder.rawValue), \(placement.rawValue): \(outcome.lines)")
    #expect(
      lines(outcome, of: folder.rawValue + "/Package@swift-6.swift").first?.contains(
        "a version-specific manifest") == true)
  }

  @Test(arguments: [
    "Package@swift.swift", "Package@swift-6.txt", "MyPackage@swift-6.swift",
    "Package@swift-6.swift.bak", "Package@swift_6.swift", "Package-swift-6.swift",
  ])
  func aNameThatIsNoVersionSpecificManifestNextToAReadManifestPasses(_ name: String) throws {
    let repository = try TemporaryRepository()
    try repository.write(
      "Packages/Zed/Package.swift", Self.manifest(dependencies: [Self.byURL(Self.smuggledURL)]))
    try repository.write("Packages/Zed/" + name, "text\n")
    let outcome = repository.run(["dependencies"])
    // The folder is evaluated: its URL is the only line.
    #expect(outcome.status == 1, "\(name)")
    #expect(outcome.lines.count == 1, "\(name): \(outcome.lines)")
    #expect(lines(outcome, of: "Packages/Zed/Package.swift").count == 1, "\(name)")
  }

  @Test func aVersionSpecificManifestInAFolderThatIsNotReadPasses() throws {
    let repository = try TemporaryRepository()
    for path in [
      "Libs/Orphan/Package.swift", "Libs/Orphan/Package@swift-6.swift",
      "Packages/Package@swift-6.swift", "Packages/Zed/Nested/Package@swift-6.swift",
      "Package@swift-6.swift",
    ] {
      try repository.write(path, Self.manifest(dependencies: [Self.byURL(Self.smuggledURL)]))
    }
    let outcome = repository.run(["dependencies"])
    #expect(outcome.status == 0)
    #expect(outcome.standardOutput == "")
    #expect(outcome.standardError == "")
  }

  @Test func everyVersionSpecificManifestOfAFolderIsReported() throws {
    let repository = try TemporaryRepository()
    try repository.write("Packages/Zed/Package.swift", Self.manifest())
    for name in ["Package@swift-6.swift", "Package@swift-abc.swift", "package@swift-5.swift"] {
      try repository.write("Packages/Zed/" + name, Self.manifest())
    }
    let outcome = repository.run(["dependencies"])
    #expect(outcome.status == 1)
    #expect(outcome.lines.count == 3)
  }

  // MARK: AC5: a link

  enum LinkedFile: String, CaseIterable, Sendable, CustomTestStringConvertible {
    case manifestUnderPackages = "Packages/Zed/Package.swift"
    case manifestOfTheTool = "Tools/ClamChecks/Package.swift"
    case manifestOfANamedPackage = "Libs/Named/Package.swift"
    case projectFile = "Clam.xcodeproj/project.pbxproj"
    case projectFolder = "Clam.xcodeproj"
    case toolFolder = "Tools/ClamChecks"

    var testDescription: String { rawValue }

    /// Makes the link at the path of the case, to a file or folder that declares a URL and lies
    /// outside the repository.
    func prepare(_ repository: TemporaryRepository) throws {
      let manifest = DependenciesCheckTests.manifest(
        dependencies: [DependenciesCheckTests.byURL(DependenciesCheckTests.smuggledURL)])
      let project = DependenciesCheckTests.projectFile(
        remote: [DependenciesCheckTests.smuggledURL])
      let target: String
      switch self {
      case .manifestUnderPackages, .manifestOfTheTool:
        target = try repository.writeOutside("linked/Package.swift", manifest)
      case .manifestOfANamedPackage:
        target = try repository.writeOutside("linked/Package.swift", manifest)
        try repository.write(
          DependenciesCheckTests.projectPath,
          DependenciesCheckTests.projectFile(local: ["Libs/Named"]))
      case .projectFile:
        target = try repository.writeOutside("linked/project.pbxproj", project)
      case .projectFolder:
        try repository.writeOutside("linked/Clam.xcodeproj/project.pbxproj", project)
        target =
          URL(fileURLWithPath: repository.root).deletingLastPathComponent().path
          + "/linked/Clam.xcodeproj"
      case .toolFolder:
        try repository.writeOutside("linked/Package.swift", manifest)
        target = URL(fileURLWithPath: repository.root).deletingLastPathComponent().path + "/linked"
      }
      try repository.makeSymbolicLink(rawValue, to: target)
    }
  }

  @Test(arguments: LinkedFile.allCases)
  func aLinkInsteadOfAManifestOrAProjectFileFailsOnTheLink(_ linked: LinkedFile) throws {
    let repository = try TemporaryRepository()
    try linked.prepare(repository)
    let outcome = repository.run(["dependencies"])
    #expect(outcome.status == 1, "\(linked.rawValue)")
    #expect(outcome.standardError == "")
    #expect(outcome.lines.count == 1, "\(linked.rawValue): \(outcome.lines)")
    let found = lines(outcome, of: linked.rawValue)
    #expect(found.first?.contains("a symbolic link") == true)
    #expect(outcome.lines.allSatisfy { !$0.contains(Self.smuggledURL) }, "the target is not read")
  }

  @Test func aLinkThatPointsToNothingFailsToo() throws {
    let repository = try TemporaryRepository()
    try repository.makeSymbolicLink("Packages/Zed/Package.swift", to: "/nonexistent/Package.swift")
    let outcome = repository.run(["dependencies"])
    #expect(outcome.status == 1)
    #expect(outcome.lines.count == 1)
    #expect(lines(outcome, of: "Packages/Zed/Package.swift").count == 1)
  }

  @Test func aVersionSpecificManifestIsAllThatIsSaidAboutAFolderWhoseManifestIsALink() throws {
    let repository = try TemporaryRepository()
    try LinkedFile.manifestUnderPackages.prepare(repository)
    try repository.write("Packages/Zed/Package@swift-6.swift", Self.manifest())
    let outcome = repository.run(["dependencies"])
    #expect(outcome.status == 1)
    #expect(outcome.lines.count == 1)
    #expect(lines(outcome, of: "Packages/Zed/Package@swift-6.swift").count == 1)
  }

  // MARK: AC6: names without case, and the repository

  @Test func aManifestWhoseNameDiffersOnlyByCaseIsReadAsTheManifest() throws {
    let repository = try TemporaryRepository()
    try repository.write(
      "Packages/Lower/package.swift", Self.manifest(dependencies: [Self.byURL(Self.smuggledURL)]))
    try repository.write(Self.projectPath, Self.projectFile(local: ["Libs/Upper"]))
    try repository.write(
      "Libs/Upper/PACKAGE.SWIFT", Self.manifest(dependencies: [Self.byURL(Self.otherURL)]))
    let outcome = repository.run(["dependencies"])
    #expect(outcome.status == 1)
    #expect(outcome.lines.count == 2)
    #expect(
      lines(outcome, of: "Packages/Lower/package.swift").first?.contains(Self.smuggledURL) == true)
    #expect(lines(outcome, of: "Libs/Upper/PACKAGE.SWIFT").first?.contains(Self.otherURL) == true)
  }

  @Test func aNameWithAnotherLetterThatFoldsToTheSameLowerCaseIsNoManifest() throws {
    // The Kelvin sign is lower case `k` in the full Unicode mapping and no letter A to Z.
    let kelvin = Letters.scalar(0x212A)
    let repository = try TemporaryRepository()
    try repository.write(
      "Packages/Zed/Pac\(kelvin)age.swift",
      Self.manifest(dependencies: [Self.byURL(Self.smuggledURL)]))
    let outcome = repository.run(["dependencies"])
    #expect(outcome.status == 0)
    #expect(outcome.standardOutput == "")
  }

  @Test func theRepositoryReadsClamKitOnceAndTheRunLeavesNothingBehind() throws {
    var root = URL(fileURLWithPath: #filePath)
    for _ in 0..<5 {
      root.deleteLastPathComponent()
    }
    let temporary = URL(fileURLWithPath: NSTemporaryDirectory())
      .appendingPathComponent("clam-checks-tmpdir-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: temporary, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: temporary) }
    var environment = ProcessInfo.processInfo.environment
    environment["TMPDIR"] = temporary.path
    let git = try GitRepository.locate(from: root.path, environment: environment)
    let tree = ["Packages", "Clam.xcodeproj", "App", "UITests", "Tools/ClamChecks/Package.swift"]
    func status() throws -> [UInt8] {
      try ProcessRunner.run(
        "git", ["status", "--porcelain", "--ignored", "--"] + tree, in: git.root,
        environment: environment
      ).standardOutput
    }
    let before = try status()
    let inspection = try DependenciesCheck().inspect(git)
    #expect(inspection.violations.isEmpty)
    #expect(inspection.problems.isEmpty)
    #expect(inspection.evaluated.filter { $0 == "Packages/ClamKit" }.count == 1)
    #expect(Set(inspection.evaluated).count == inspection.evaluated.count, "no folder twice")
    #expect(try status() == before, "nothing is written into the tree")
    #expect(try FileManager.default.contentsOfDirectory(atPath: temporary.path) == [])
  }
}

/// The names that the check takes for a manifest and for a version-specific manifest.
@Suite struct ManifestNameTests {
  @Test(arguments: ["Package.swift", "package.swift", "PACKAGE.SWIFT", "PacKage.sWifT"])
  func aManifestNameIsComparedWithoutCaseForTheLettersAToZ(_ name: String) {
    #expect(PackageManifest.isManifestName(name))
  }

  @Test(arguments: [
    "Package.swift.bak", "Package.swif", "MyPackage.swift", "Package .swift", "Packages.swift",
    "Package@swift-6.swift", "Pac\(Letters.scalar(0x212A))age.swift",
    "package.sw\(Letters.scalar(0x0131))ft",
  ])
  func aNameThatIsNoManifestNameIsNot(_ name: String) {
    #expect(!PackageManifest.isManifestName(name))
  }

  @Test(arguments: [
    "Package@swift-6.swift", "Package@swift-5.9.swift", "Package@swift-6.4.2.swift",
    "Package@swift-7.swift", "package@SWIFT-6.swift", "Package@swift-abc.swift",
    "Package@swift-.swift", "PACKAGE@SWIFT-6.SWIFT",
  ])
  func aVersionSpecificNameIsComparedWithoutCaseForTheLettersAToZ(_ name: String) {
    #expect(PackageManifest.isVersionSpecificName(name))
  }

  @Test(arguments: [
    "Package@swift.swift", "Package@swift-6.txt", "MyPackage@swift-6.swift", "Package@swift-6",
    "Package@swift-6.swift.bak", "Package@swift_6.swift", "Package@swift-.swif", "Package.swift",
    "Pac\(Letters.scalar(0x212A))age@swift-6.swift",
    "package@sw\(Letters.scalar(0x0131))ft-6.swift",
  ])
  func aNameThatIsNoVersionSpecificNameIsNot(_ name: String) {
    #expect(!PackageManifest.isVersionSpecificName(name))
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
