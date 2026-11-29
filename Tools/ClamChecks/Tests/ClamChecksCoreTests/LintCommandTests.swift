import Foundation
import Testing

@testable import ClamChecksCore

/// C6 of the spec of E-03: `make lint` runs all four checks.
@Suite struct LintCommandTests {
  private static let commands = ["language", "whitespace", "tracked-files", "secrets"]

  @Test func theToolHasTheFourCommandsOfTheSpec() {
    #expect(CommandLineTool.checks.map(\.name) == Self.commands)
  }

  @Test func theMakefileRunsEveryCommandOfTheTool() throws {
    let makefile = try RepositoryFile.read("Makefile")
    let line = try #require(makefile.split(separator: "\n").first { $0.hasPrefix("CHECKS :=") })
    let listed = line.dropFirst("CHECKS :=".count).split(separator: " ").map(String.init)
    #expect(listed == CommandLineTool.checks.map(\.name))
  }

  @Test func theUsageMessageListsTheFourCommands() throws {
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
    for (command, path) in [
      ("whitespace", "ws.txt"), ("language", "lang.txt"), ("tracked-files", "big.bin"),
      ("secrets", "secret.txt"),
    ] {
      let outcome = repository.run([command])
      #expect(outcome.status == 1, "\(command)")
      #expect(outcome.lines.count == 1, "\(command)")
      #expect(outcome.lines.first?.hasPrefix(path) == true, "\(command)")
      #expect(outcome.lines.first?.contains(": \(command): ") == true, "\(command)")
    }
  }
}
