import Foundation
import Testing

@testable import ClamChecksCore

/// The matcher of the table is compared with git itself: for every row, a `.gitignore` in the
/// root that holds the row decides the same paths as `GitIgnorePattern`.
@Suite struct GitIgnorePatternTests {
  /// Paths that do not need to exist: git answers for a path that ends with a slash as for a
  /// directory, and for a path below a name as for something inside a directory.
  private static let probes = [
    "sample.p12", "a/sample.p12", "a/b/c/sample.p12", "sample.p12x", "p12", ".p12", "x.p12/inner",
    "Config/Local.xcconfig", "sub/Config/Local.xcconfig", "Config/Local.xcconfig.example",
    "Config/", "Config/Local.xcconfig/inner",
    ".env", ".env.local", ".env.example", "sub/.env.example", "sub/.env.local", ".envrc", "env",
    ".env.example/inner", ".env.",
    "secrets", "secrets/", "secrets/sample.txt", "a/secrets/b.txt", "a/secrets", "a/secrets/",
    "xsecrets/a.txt", "secrets.txt",
    ".claude/settings.local.json", "sub/.claude/settings.local.json", ".claude/",
    "tdlib/", "tdlib/x", "tdlib-db/x", "a/tdlib/x", "tdlib", "sample.db", "sample.db-journal",
    "sample.db2", "sample.binlog", "sample.tdlib",
    "DerivedData/x", "a/DerivedData/x", ".build/x", "a/.build/x", "my.build/x", ".swiftpm/x",
    "xcuserdata/x", "a/b.xcodeproj/xcuserdata/u.xcuserdatad/x", "sample.xcresult",
    "sample.xcarchive", "sample.ipa", "sample.ipad",
    "sample.txt~", "~", "a/~", "#sample#", "a/#sample#", "#sample", "sample#", "##", "#",
    ".#sample", "a/.#sample", ".#", "x.#y", "sample.swp", "sample.orig", "sample.rej",
    ".DS_Store", "a/.DS_Store", ".DS_Store/inner", "sample.DS_Store",
    "sample.P12", "SECRETS/x", "docs/plan/#ROADMAP.md#", "docs/plan/.#ROADMAP.md",
    "plain.swift", "README.md", "a/b/c.txt",
  ]

  @Test(arguments: ForbiddenFiles.table)
  func theMatcherAgreesWithGitForTheRow(_ entry: ForbiddenFile) throws {
    let repository = try TemporaryRepository()
    let lines = [entry.pattern] + (entry.exception.map { ["!" + $0] } ?? [])
    try repository.write(".gitignore", lines.joined(separator: "\n") + "\n")
    let git = try GitRepository.locate(from: repository.root, environment: repository.environment)
    let decisions = try git.ignoreDecisions(for: Self.probes)
    for probe in Self.probes {
      let decision = try #require(decisions[probe], "git said nothing about \(probe)")
      #expect(
        entry.matches(path: probe) == decision.isIgnoredByRootFile,
        "pattern \(entry.pattern), path \(probe)")
    }
  }

  @Test func theWholeTableTogetherAgreesWithGit() throws {
    let repository = try TemporaryRepository()
    try repository.write(".gitignore", ForbiddenFiles.gitignoreLines.joined(separator: "\n") + "\n")
    let git = try GitRepository.locate(from: repository.root, environment: repository.environment)
    let decisions = try git.ignoreDecisions(for: Self.probes)
    for probe in Self.probes {
      let any = ForbiddenFiles.table.contains { $0.matches(path: probe) }
      #expect(any == decisions[probe]?.isIgnoredByRootFile, "path \(probe)")
    }
  }

  @Test func theBuiltInSyntaxOfGit() {
    #expect(GitIgnorePattern("*.log").matches(path: "a/b.log"))
    #expect(!GitIgnorePattern("*.log").matches(path: "a/b.logs"))
    #expect(GitIgnorePattern("a?c").matches(path: "abc"))
    #expect(!GitIgnorePattern("a?c").matches(path: "ac"))
    #expect(GitIgnorePattern("/top").matches(path: "top/x"))
    #expect(!GitIgnorePattern("/top").matches(path: "a/top"))
    #expect(GitIgnorePattern("d/").matches(path: "x/d/f"))
    #expect(!GitIgnorePattern("d/").matches(path: "x/d"))
    #expect(GitIgnorePattern("d/").matches(path: "x/d/"))
    #expect(GitIgnorePattern("a/b").matches(path: "a/b"))
    #expect(!GitIgnorePattern("a/b").matches(path: "x/a/b"))
    #expect(GitIgnorePattern("\\#x").matches(path: "#x"))
    #expect(GitIgnorePattern("a*b*c").matches(path: "aXXbYYc"))
    #expect(!GitIgnorePattern("a*b*c").matches(path: "aXXbYY"))
    #expect(!GitIgnorePattern("x").matches(path: ""))
  }
}
