import Foundation
import Testing

@testable import ClamChecksCore

extension ForbiddenFile: CustomTestStringConvertible {
  public var testDescription: String { pattern }
}

/// C3 and C5 of the spec of E-03: `tracked-files`, part 1 (the paths and the size of the checked
/// set) and part 2 (the `.gitignore` in the root).
@Suite struct TrackedFilesTests {
  private static let table = ForbiddenFiles.table
  private static let mebibyte = 1_048_576

  /// The `.gitignore` the repository is meant to have: every line of the table.
  private static var fullGitignore: String {
    ForbiddenFiles.gitignoreLines.joined(separator: "\n") + "\n"
  }

  /// The lines of part 1 for one path.
  private func lines(for path: String, in outcome: TemporaryRepository.Outcome) -> [String] {
    outcome.lines.filter { $0.hasPrefix("\(path): tracked-files: ") }
  }

  private func part2Lines(_ outcome: TemporaryRepository.Outcome) -> [String] {
    outcome.lines.filter { $0.hasPrefix(".gitignore: tracked-files: ") }
  }

  // MARK: Part 1, the table

  @Test(arguments: table)
  func anUntrackedFileThatIsNotIgnoredFails(_ entry: ForbiddenFile) throws {
    let repository = try TemporaryRepository()
    try repository.write(entry.sample, "x\n")
    let outcome = repository.run(["tracked-files"])
    #expect(outcome.status == 1)
    let found = lines(for: entry.sample, in: outcome)
    #expect(found.contains { $0.contains("matches the pattern \(entry.pattern) (") })
  }

  @Test(arguments: table)
  func aTrackedFileFailsWhetherOrNotGitIgnoresIt(_ entry: ForbiddenFile) throws {
    let repository = try TemporaryRepository()
    try repository.write(".gitignore", Self.fullGitignore)
    try repository.write(entry.sample, "x\n")
    try repository.git("add", "--force", "--", entry.sample)
    let outcome = repository.run(["tracked-files"])
    #expect(outcome.status == 1)
    #expect(outcome.lines.count == 1)
    #expect(lines(for: entry.sample, in: outcome).count == 1)
  }

  @Test func everyPatternPassesWhenGitIgnoresIt() throws {
    let repository = try TemporaryRepository()
    try repository.write(".gitignore", Self.fullGitignore)
    for entry in Self.table {
      try repository.write(entry.sample, "x\n")
    }
    let outcome = repository.run(["tracked-files"])
    #expect(outcome.status == 0)
    #expect(outcome.standardOutput == "")
  }

  @Test(arguments: table)
  func aPatternPassesWhenOnlyTheLocalExcludeFileIgnoresIt(_ entry: ForbiddenFile) throws {
    // The file is ignored, so it is not in the set; part 2 reads only `.gitignore`.
    let repository = try TemporaryRepository()
    try repository.write(".git/info/exclude", entry.pattern + "\n")
    try repository.write(entry.sample, "x\n")
    let outcome = repository.run(["tracked-files"])
    #expect(lines(for: entry.sample, in: outcome) == [])
  }

  @Test func theExampleOfTheLocalEnvironmentFilePasses() throws {
    let repository = try TemporaryRepository()
    try repository.write(".env.example", "x\n")
    try repository.write("sub/.env.example", "x\n")
    try repository.write("sub/.env.production", "x\n")
    let outcome = repository.run(["tracked-files"])
    #expect(lines(for: ".env.example", in: outcome) == [])
    #expect(lines(for: "sub/.env.example", in: outcome) == [])
    #expect(lines(for: "sub/.env.production", in: outcome).count == 1)
  }

  @Test func theExampleOfTheLocalEnvironmentFilePassesWhenTracked() throws {
    let repository = try TemporaryRepository()
    try repository.write(".gitignore", Self.fullGitignore)
    try repository.write(".env.example", "x\n")
    try repository.add(".gitignore", ".env.example")
    #expect(repository.run(["tracked-files"]).status == 0)
  }

  @Test func theUnanchoredPatternsMatchAtAnyDepth() throws {
    let repository = try TemporaryRepository()
    let paths = [
      "a/b/c/sample.p12", "a/secrets/x.txt", "deep/er/.DS_Store", "x/.build/y/z.txt",
      "m/n/#sample#", "q/.env",
    ]
    for path in paths {
      try repository.write(path, "x\n")
    }
    let outcome = repository.run(["tracked-files"])
    for path in paths {
      #expect(lines(for: path, in: outcome).count == 1, "\(path)")
    }
  }

  @Test func thePatternsWithAFolderMatchFromTheRootOnly() throws {
    let repository = try TemporaryRepository()
    let paths = [
      "sub/Config/Local.xcconfig", "sub/.claude/settings.local.json",
      "Config/Local.xcconfig.example",
    ]
    for path in paths {
      try repository.write(path, "x\n")
    }
    let outcome = repository.run(["tracked-files"])
    #expect(outcome.lines.filter { !$0.hasPrefix(".gitignore:") } == [])
  }

  @Test func namesThatOnlyResembleAPatternPass() throws {
    let repository = try TemporaryRepository()
    let paths = [
      "sample.p12x", "p12", "sample.p1", "notes.pem.txt", "keys.txt", "xsecrets/a.txt",
      "secrets.txt", "mytdlib/a.txt", "tdlib.txt", "env", ".envrc", "sample.db2", "a.dbx",
      "DerivedData.txt", "my.build/x.txt", "build/x.txt", "sample.ipad", "plain.swift",
      "#notclosed", "closed#", "x.#y",
    ]
    for path in paths {
      try repository.write(path, "x\n")
    }
    let outcome = repository.run(["tracked-files"])
    #expect(outcome.lines.filter { !$0.hasPrefix(".gitignore:") } == [])
  }

  @Test func aFileNamedLikeAFolderPatternPasses() throws {
    let repository = try TemporaryRepository()
    try repository.write("secrets", "x\n")
    try repository.write("sub/tdlib", "x\n")
    let outcome = repository.run(["tracked-files"])
    #expect(outcome.lines.filter { !$0.hasPrefix(".gitignore:") } == [])
  }

  @Test func theMatchIsCaseSensitive() throws {
    let repository = try TemporaryRepository()
    try repository.write("sample.P12", "x\n")
    let outcome = repository.run(["tracked-files"])
    #expect(lines(for: "sample.P12", in: outcome) == [])
  }

  @Test func aFileThatMatchesTwoPatternsHasALineForEach() throws {
    let repository = try TemporaryRepository()
    try repository.write("secrets/sample.pem", "x\n")
    let outcome = repository.run(["tracked-files"])
    #expect(lines(for: "secrets/sample.pem", in: outcome).count == 2)
  }

  // MARK: Part 1, the size

  private func bytes(_ count: Int) -> [UInt8] {
    [UInt8](repeating: UInt8(ascii: "a"), count: count)
  }

  @Test func aFileOfExactlyOneMebibytePasses() throws {
    let repository = try TemporaryRepository()
    try repository.write("exact.txt", bytes(Self.mebibyte))
    let outcome = repository.run(["tracked-files"])
    #expect(lines(for: "exact.txt", in: outcome) == [])
  }

  @Test func oneByteMoreFailsAndTheMessageSaysHowLarge() throws {
    let repository = try TemporaryRepository()
    try repository.write(".gitignore", Self.fullGitignore)
    try repository.write("big.txt", bytes(Self.mebibyte + 1))
    let outcome = repository.run(["tracked-files"])
    #expect(outcome.status == 1)
    #expect(outcome.lines == ["big.txt: tracked-files: larger than 1 MiB (1048577 bytes)"])
  }

  @Test func aTrackedFileThatIsTooLargeFails() throws {
    let repository = try TemporaryRepository()
    try repository.write("big.txt", bytes(Self.mebibyte + 1))
    try repository.add("big.txt")
    #expect(repository.run(["tracked-files"]).status == 1)
  }

  @Test func aBinaryFileIsCheckedByItsSize() throws {
    let repository = try TemporaryRepository()
    try repository.write("big.dat", [0x00] + bytes(Self.mebibyte))
    try repository.write("exact.dat", [0x00] + bytes(Self.mebibyte - 1))
    let outcome = repository.run(["tracked-files"])
    #expect(lines(for: "big.dat", in: outcome).count == 1)
    #expect(lines(for: "exact.dat", in: outcome) == [])
  }

  @Test func aBinaryFileIsCheckedByItsName() throws {
    let repository = try TemporaryRepository()
    try repository.write("sample.pem", [0x00, 0x01, 0x02])
    let outcome = repository.run(["tracked-files"])
    #expect(lines(for: "sample.pem", in: outcome).count == 1)
  }

  @Test func aFileThatIsTooLargeAndHasAForbiddenNameHasBothLines() throws {
    let repository = try TemporaryRepository()
    try repository.write("big.p12", bytes(Self.mebibyte + 1))
    #expect(lines(for: "big.p12", in: repository.run(["tracked-files"])).count == 2)
  }

  @Test func aLargeFileThatGitIgnoresPasses() throws {
    let repository = try TemporaryRepository()
    try repository.write(".gitignore", "big.txt\n")
    try repository.write("big.txt", bytes(Self.mebibyte + 1))
    let outcome = repository.run(["tracked-files"])
    #expect(lines(for: "big.txt", in: outcome) == [])
  }

  // MARK: Part 1, links

  @Test func aLinkWithAForbiddenNameFails() throws {
    let repository = try TemporaryRepository()
    try repository.makeSymbolicLink("link.pem", to: "nowhere")
    let outcome = repository.run(["tracked-files"])
    #expect(lines(for: "link.pem", in: outcome).count == 1)
  }

  @Test func aLinkToAFileLargerThanOneMebibytePasses() throws {
    let repository = try TemporaryRepository()
    let target = try repository.write("../big.txt", bytes(Self.mebibyte + 1))
    try repository.makeSymbolicLink("link.txt", to: target)
    let inside = try repository.write("inside-big.txt", bytes(Self.mebibyte + 1))
    try repository.makeSymbolicLink("inside-link.txt", to: inside)
    let outcome = repository.run(["tracked-files"])
    #expect(lines(for: "link.txt", in: outcome) == [])
    #expect(lines(for: "inside-link.txt", in: outcome) == [])
    #expect(lines(for: "inside-big.txt", in: outcome).count == 1)
  }

  @Test func aLinkToAFolderWithAForbiddenNameFailsByItsOwnName() throws {
    let repository = try TemporaryRepository()
    _ = try repository.directory("real")
    try repository.makeSymbolicLink("sample.key", to: "real")
    #expect(lines(for: "sample.key", in: repository.run(["tracked-files"])).count == 1)
  }

  // MARK: Part 2

  @Test(arguments: table)
  func aLineRemovedFromTheGitignoreFails(_ entry: ForbiddenFile) throws {
    let repository = try TemporaryRepository()
    let kept = ForbiddenFiles.gitignoreLines.filter { $0 != entry.pattern }
    try repository.write(".gitignore", kept.joined(separator: "\n") + "\n")
    let outcome = repository.run(["tracked-files"])
    #expect(outcome.status == 1)
    #expect(
      outcome.lines == [
        ".gitignore: tracked-files: does not ignore \(entry.sample), a sample of the pattern \(entry.pattern)"
      ])
  }

  @Test(arguments: table)
  func aLineRemovedFromTheGitignoreFailsAlsoWhenAGlobalExcludesFileIgnoresTheSample(
    _ entry: ForbiddenFile
  ) throws {
    let repository = try TemporaryRepository()
    let kept = ForbiddenFiles.gitignoreLines.filter { $0 != entry.pattern }
    try repository.write(".gitignore", kept.joined(separator: "\n") + "\n")
    let excludes = try repository.write("../home/global-ignore", entry.pattern + "\n")
    let config = try repository.write("../home/gitconfig", "[core]\n  excludesFile = \(excludes)\n")
    var environment = repository.environment
    environment["GIT_CONFIG_GLOBAL"] = config
    let outcome = repository.run(["tracked-files"], environment: environment)
    #expect(outcome.status == 1)
    #expect(part2Lines(outcome).count == 1)
  }

  @Test(arguments: table)
  func aLineRemovedFromTheGitignoreFailsAlsoWhenTheLocalExcludeFileIgnoresTheSample(
    _ entry: ForbiddenFile
  ) throws {
    let repository = try TemporaryRepository()
    let kept = ForbiddenFiles.gitignoreLines.filter { $0 != entry.pattern }
    try repository.write(".gitignore", kept.joined(separator: "\n") + "\n")
    try repository.write(".git/info/exclude", entry.pattern + "\n")
    let outcome = repository.run(["tracked-files"])
    #expect(outcome.status == 1)
    #expect(part2Lines(outcome).count == 1)
  }

  @Test func aCompleteGitignorePassesEvenWithoutAGlobalExcludesFile() throws {
    let repository = try TemporaryRepository()
    try repository.write(".gitignore", Self.fullGitignore)
    let outcome = repository.run(["tracked-files"])
    #expect(outcome.status == 0)
    #expect(outcome.standardOutput == "")
  }

  @Test func aCompleteGitignorePassesWhenAGlobalExcludesFileExistsToo() throws {
    let repository = try TemporaryRepository()
    try repository.write(".gitignore", Self.fullGitignore)
    let excludes = try repository.write("../home/global-ignore", "*.txt\n")
    let config = try repository.write("../home/gitconfig", "[core]\n  excludesFile = \(excludes)\n")
    var environment = repository.environment
    environment["GIT_CONFIG_GLOBAL"] = config
    #expect(repository.run(["tracked-files"], environment: environment).status == 0)
  }

  @Test func withoutAGitignoreEverySampleFails() throws {
    let repository = try TemporaryRepository()
    let outcome = repository.run(["tracked-files"])
    #expect(outcome.status == 1)
    #expect(part2Lines(outcome).count == Self.table.count)
  }

  @Test func aGitignoreInAFolderDoesNotCount() throws {
    let repository = try TemporaryRepository()
    let kept = ForbiddenFiles.gitignoreLines.filter { $0 != "secrets/" }
    try repository.write(".gitignore", kept.joined(separator: "\n") + "\n")
    try repository.write("secrets/.gitignore", "*\n")
    let outcome = repository.run(["tracked-files"])
    #expect(part2Lines(outcome).count == 1)
    #expect(part2Lines(outcome).first?.contains("does not ignore secrets/sample.txt") == true)
  }

  @Test func aLineThatTakesTheSampleBackFails() throws {
    let repository = try TemporaryRepository()
    try repository.write(".gitignore", Self.fullGitignore + "!sample.p12\n")
    let outcome = repository.run(["tracked-files"])
    #expect(outcome.lines.count == 1)
    #expect(outcome.lines.first?.contains("does not ignore sample.p12") == true)
  }

  @Test func theGitignoreIsReadEvenWhenTheSamplesAreTracked() throws {
    let repository = try TemporaryRepository()
    try repository.write(".gitignore", "")
    try repository.write("sample.p12", "x\n")
    try repository.add("sample.p12")
    let outcome = repository.run(["tracked-files"])
    #expect(part2Lines(outcome).count == Self.table.count)
  }

  @Test func outsideAGitRepositoryTheExitStatusIsTwo() throws {
    let repository = try TemporaryRepository(initialized: false)
    let outcome = repository.run(["tracked-files"])
    #expect(outcome.status == 2)
    #expect(outcome.standardOutput == "")
  }

  // MARK: The repository itself

  @Test func theGitignoreOfTheRepositoryHoldsExactlyTheLinesOfTheTable() throws {
    let text = try RepositoryFile.read(".gitignore")
    let lines = text.split(separator: "\n", omittingEmptySubsequences: true)
    let patterns = lines.filter { !$0.hasPrefix("# ") }.map(String.init)
    #expect(patterns == ForbiddenFiles.gitignoreLines)
    for group in ForbiddenFile.Group.allCases {
      #expect(lines.contains("# \(group.title)"), "no comment line for \(group.title)")
    }
    for line in ["local.properties", "*.keystore", "*.jks", "build/", ".gradle/", ".idea/"] {
      #expect(!patterns.contains(line))
    }
    for line in ["*.iml", ".dart_tool/"] {
      #expect(!patterns.contains(line))
    }
  }

  @Test func theTableHasNoDuplicateAndEverySampleIsAMatchOfItsOwnRow() {
    #expect(Set(Self.table.map(\.pattern)).count == Self.table.count)
    #expect(Set(Self.table.map(\.sample)).count == Self.table.count)
    for entry in Self.table {
      #expect(entry.matches(path: entry.sample), "\(entry.sample)")
      #expect(!entry.pattern.contains("["), "\(entry.pattern)")
      #expect(!entry.pattern.contains("**"), "\(entry.pattern)")
    }
  }
}
