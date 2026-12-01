import Foundation
import Testing

@testable import ClamChecksCore

/// C6 of the spec of E-03, C7 and C5 of the spec of E-01: `make lint` runs every command of the
/// tool but the release guard (C10 of the spec of E-01).
@Suite struct LintCommandTests {
  private static let commands = [
    "language", "whitespace", "tracked-files", "secrets", "dependencies", "boundaries",
    "release-guard",
  ]

  @Test func theToolHasTheCommandsOfTheSpec() {
    #expect(CommandLineTool.commandNames == Self.commands)
  }

  @Test func theMakefileRunsEveryCommandOfTheToolButTheReleaseGuard() throws {
    let makefile = try RepositoryFile.read("Makefile")
    let line = try #require(makefile.split(separator: "\n").first { $0.hasPrefix("CHECKS :=") })
    let listed = line.dropFirst("CHECKS :=".count).split(separator: " ").map(String.init)
    #expect(listed == CommandLineTool.checks.map(\.name))
    #expect(listed == Self.commands.filter { $0 != "release-guard" })
  }

  @Test func theUsageMessageListsTheCommands() throws {
    let repository = try TemporaryRepository()
    let outcome = repository.run(["unknown"])
    #expect(outcome.status == 2)
    #expect(outcome.standardError.contains("commands: " + Self.commands.joined(separator: ", ")))
  }

  @Test func aCheckOnlyReportsItsOwnViolations() throws {
    // One violation of each check in one repository: each command prints only its own line.
    let repository = try TemporaryRepository()
    try repository.write(".gitignore", ForbiddenFiles.gitignoreLines.joined(separator: "\n") + "\n")
    try repository.write("ws.txt", "x \n")
    try repository.write("lang.txt", Letters.scalar(0x0416) + "\n")
    try repository.write("big.bin", [UInt8](repeating: 0x61, count: 1_048_576) + [0x0A])
    let hashName = "api" + "_" + "hash"
    try repository.write("secret.txt", hashName + " = " + String(repeating: "ab", count: 16) + "\n")
    try repository.write(
      "Packages/Z/Package.swift",
      "// swift-tools-version: 6.0\n\nimport PackageDescription\n\nlet package = Package(\n"
        + "  name: \"Z\",\n  dependencies: [.package(url: \"https://example.com/z.git\", from: \"1.0.0\")]\n)\n"
    )
    try repository.write("App/ClamApp.swift", "@_exported import Foundation\n")
    for (command, path) in [
      ("whitespace", "ws.txt"), ("language", "lang.txt"), ("tracked-files", "big.bin"),
      ("secrets", "secret.txt"), ("dependencies", "Packages/Z/Package.swift"),
      ("boundaries", "App/ClamApp.swift"),
    ] {
      let outcome = repository.run([command])
      #expect(outcome.status == 1, "\(command)")
      #expect(outcome.lines.count == 1, "\(command)")
      #expect(outcome.lines.first?.hasPrefix(path) == true, "\(command)")
      #expect(outcome.lines.first?.contains(": \(command): ") == true, "\(command)")
    }
  }
}
