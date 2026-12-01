import Foundation
import Testing

@testable import ClamChecksCore

/// A temporary repository with everything a delivery needs, all made up: a settings file with the
/// four values, a key file in a home of its own, and an `xcodebuild` of its own first in `PATH`.
/// Each test breaks one thing, or several.
final class GuardFixture {
  // Made-up values: none is a team, a profile, a key or an issuer of anybody.
  static let teamID = "TEAMID0000"
  static let profile = "Example Profile"
  static let keyID = "KEYID00000"
  static let issuerID = "00000000-0000-4000-8000-000000000000"
  static let values = [teamID, profile, keyID, issuerID]
  /// The content of the key file of a test: no key, and no text shaped like one.
  static let keyFileContent = "made-up content of a test, no key\n"

  static let settingsLines: [(key: String, line: String)] = [
    ("CLAM_TEAM_ID", "CLAM_TEAM_ID = \(teamID)"),
    ("CLAM_RELEASE_PROFILE", "CLAM_RELEASE_PROFILE = \(profile)"),
    ("CLAM_ASC_KEY_ID", "CLAM_ASC_KEY_ID = \(keyID)"),
    ("CLAM_ASC_ISSUER_ID", "CLAM_ASC_ISSUER_ID = \(issuerID)"),
  ]
  static let keys = settingsLines.map(\.key)

  /// The settings file with the line of `key` replaced by `lines` (none: the key is missing).
  static func settings(replacing key: String? = nil, with lines: [String] = []) -> String {
    var text = "// The local settings of a test.\n"
    for entry in settingsLines {
      text += (entry.key == key ? lines : [entry.line]).map { $0 + "\n" }.joined()
    }
    return text
  }

  let repository: TemporaryRepository
  var environment: [String: String]
  let bin: String
  let temporary: String

  /// With `committed`, the files of the fixture are in a first commit; without it the repository
  /// has no commit and no index.
  init(committed: Bool = true) throws {
    repository = try TemporaryRepository()
    bin = try repository.outsideDirectory("bin")
    temporary = try repository.outsideDirectory("tmp")
    environment = repository.environment
    environment["PATH"] = bin + ":" + (environment["PATH"] ?? "/usr/bin:/bin")
    environment["TMPDIR"] = temporary
    try repository.write(".gitignore", "Config/Local.xcconfig\n")
    try repository.write("README.md", "Example\n")
    if committed {
      try repository.git("add", "-A")
      try repository.commit()
    }
    try setXcode("Xcode 27.2")
    try writeSettings(Self.settings())
    try writeKeyFile(mode: 0o600)
  }

  /// An `xcodebuild` that prints `firstLine` and a second line and exits with `status`; with no
  /// line it prints nothing.
  func setXcode(_ firstLine: String?, status: Int32 = 0) throws {
    var script = "#!/bin/sh\n"
    if let firstLine {
      script += "printf '%s\\n' '\(firstLine)' 'Build version 27B52'\n"
    }
    script += "exit \(status)\n"
    let path = bin + "/xcodebuild"
    try Data(script.utf8).write(to: URL(fileURLWithPath: path))
    try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: path)
  }

  func writeSettings(_ text: String) throws {
    try repository.write(ReleaseGuard.settingsPath, text)
  }

  var keyFolder: String { repository.home + "/.appstoreconnect/private_keys" }
  var keyFile: String { keyFolder + "/AuthKey_\(Self.keyID).p8" }

  func writeKeyFile(mode: Int) throws {
    try FileManager.default.createDirectory(atPath: keyFolder, withIntermediateDirectories: true)
    try? FileManager.default.removeItem(atPath: keyFile)
    try Data(Self.keyFileContent.utf8).write(to: URL(fileURLWithPath: keyFile))
    try FileManager.default.setAttributes([.posixPermissions: mode], ofItemAtPath: keyFile)
  }

  func run(_ arguments: String...) -> TemporaryRepository.Outcome {
    repository.run([ReleaseGuard.name] + arguments, environment: environment)
  }

  /// The id that the report form prints.
  func snapshotID() throws -> String {
    let outcome = run()
    let line = try #require(outcome.lines.first { $0.hasPrefix("Snapshot id: ") })
    return String(line.dropFirst("Snapshot id: ".count))
  }
}

/// C10 of the spec of E-01, the part of T8: the snapshot id of a tree.
@Suite struct SnapshotIDTests {
  private func isTreeID(_ text: String) -> Bool {
    text.count == 40 && text.allSatisfy { "0123456789abcdef".contains($0) }
  }

  @Test func theSameFilesGiveTheSameIdInRepositoriesWithDifferentHistories() throws {
    let first = try GuardFixture()
    try first.repository.write("a.txt", "one\n")
    try first.repository.write("b/c.txt", "two\n")
    try first.repository.git("add", "-A")
    try first.repository.commit()

    let second = try GuardFixture()
    try second.repository.write("a.txt", "an older content\n")
    try second.repository.git("add", "-A")
    try second.repository.commit("Another history")
    try second.repository.write("a.txt", "one\n")
    try second.repository.git("add", "-A")
    try second.repository.commit("And one more commit")
    // The same file, here not committed.
    try second.repository.write("b/c.txt", "two\n")

    let id = try first.snapshotID()
    #expect(isTreeID(id))
    #expect(try second.snapshotID() == id)
    // It is the tree that a commit of the working tree holds.
    #expect(try first.repository.gitOutput("rev-parse", "HEAD^{tree}") == id)
  }

  @Test func theIdChangesWithTheContentOfATrackedFile() throws {
    let fixture = try GuardFixture()
    let before = try fixture.snapshotID()
    try fixture.repository.write("README.md", "Example, changed\n")
    #expect(try fixture.snapshotID() != before)
  }

  @Test func theIdChangesWithANewFileThatGitDoesNotIgnore() throws {
    let fixture = try GuardFixture()
    let before = try fixture.snapshotID()
    try fixture.repository.write("new.txt", "x\n")
    let after = try fixture.snapshotID()
    #expect(after != before)
    try fixture.repository.remove("new.txt")
    #expect(try fixture.snapshotID() == before)
  }

  @Test func theIdChangesWithADeletedTrackedFile() throws {
    let fixture = try GuardFixture()
    let before = try fixture.snapshotID()
    try fixture.repository.remove("README.md")
    #expect(try fixture.snapshotID() != before)
  }

  @Test func theIdChangesWithTheExecutableBit() throws {
    let fixture = try GuardFixture()
    let before = try fixture.snapshotID()
    let path = fixture.repository.root + "/README.md"
    try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: path)
    #expect(try fixture.snapshotID() != before)
  }

  @Test func anIgnoredFileDoesNotChangeTheId() throws {
    let fixture = try GuardFixture()
    let before = try fixture.snapshotID()
    // The settings file is ignored by the .gitignore of the fixture; so is this one.
    try fixture.repository.write(".gitignore", "Config/Local.xcconfig\n*.log\n")
    let withPattern = try fixture.snapshotID()
    #expect(withPattern != before)
    try fixture.repository.write("debug.log", "x\n")
    try fixture.repository.write("Config/Local.xcconfig", GuardFixture.settings() + "// more\n")
    #expect(try fixture.snapshotID() == withPattern)
  }

  @Test func whatIsStagedDoesNotChangeTheId() throws {
    let fixture = try GuardFixture()
    let before = try fixture.snapshotID()
    // Another content in the index, the old one on disk.
    try fixture.repository.write("README.md", "staged\n")
    try fixture.repository.add("README.md")
    try fixture.repository.write("README.md", "Example\n")
    // A new file in the index that is gone from disk.
    try fixture.repository.write("staged.txt", "x\n")
    try fixture.repository.add("staged.txt")
    try fixture.repository.remove("staged.txt")
    #expect(try fixture.snapshotID() == before)
  }

  @Test func theCommandLeavesTheWorkingTreeTheIndexAndGitAsTheyWere() throws {
    let fixture = try GuardFixture()
    try fixture.repository.write("README.md", "staged\n")
    try fixture.repository.add("README.md")
    try fixture.repository.write("README.md", "on disk\n")
    try fixture.repository.write("new.txt", "x\n")
    try fixture.repository.write("debug.log", "x\n")
    let before = try FolderState.read(fixture.repository.root)
    #expect(before.keys.contains(".git/index"))
    _ = try fixture.snapshotID()
    #expect(fixture.run("0").status == 1)
    let after = try FolderState.read(fixture.repository.root)
    // Every path is there as before, with its kind, permissions and content, and every path but
    // a loose object with its modification time. When `git add` meets an object that the real
    // folder already holds, git refreshes the modification time of that file and writes nothing
    // (`scripts/clean-copy.sh` runs the same commands).
    let changed = Set(before.keys).union(after.keys).filter { path in
      guard let old = before[path], let new = after[path] else {
        return true
      }
      return path.hasPrefix(".git/objects/")
        ? old.mode != new.mode || old.content != new.content : old != new
    }
    #expect(changed.isEmpty, "changed: \(changed.sorted())")
  }

  @Test func theIdIsTheIdOfTheCleanCopy() throws {
    let fixture = try GuardFixture()
    let repository = fixture.repository
    try repository.write(".gitignore", "Config/Local.xcconfig\n*.log\n")
    try repository.write("tracked.log", "tracked although ignored\n")
    try repository.git("add", "-f", "tracked.log")
    try repository.write("gone.txt", "deleted later\n")
    try repository.write("a name with spaces.txt", "x\n")
    try repository.write("staged.txt", "one\n")
    try repository.git("add", "-A")
    try repository.commit()
    try repository.remove("gone.txt")
    try repository.write("staged.txt", "two\n")
    try repository.add("staged.txt")
    try repository.write("staged.txt", "three\n")
    try repository.write("run.sh", "#!/bin/sh\n")
    try FileManager.default.setAttributes(
      [.posixPermissions: 0o755], ofItemAtPath: repository.root + "/run.sh")
    try repository.makeSymbolicLink("link", to: "README.md")
    try repository.write("untracked.txt", "x\n")
    try repository.write("ignored.log", "x\n")

    // The script is a file of the tree like any other: it is put there before either id is made.
    let script = try CleanCopy.install(into: repository)
    let id = try fixture.snapshotID()
    #expect(
      id == (try CleanCopy.snapshotID(script, of: repository, environment: fixture.environment)))
  }

  @Test func theIdIsTheIdOfTheCleanCopyInARepositoryWithoutACommit() throws {
    let fixture = try GuardFixture(committed: false)
    #expect(!FileManager.default.fileExists(atPath: fixture.repository.root + "/.git/index"))
    let script = try CleanCopy.install(into: fixture.repository)
    let id = try fixture.snapshotID()
    #expect(
      id
        == (try CleanCopy.snapshotID(
          script, of: fixture.repository, environment: fixture.environment)))
  }

  @Test func aNestedRepositoryGivesStatus2InBothForms() throws {
    let fixture = try GuardFixture()
    let inner = try fixture.repository.directory("inner")
    try fixture.repository.git("init", "--quiet", in: inner)
    try fixture.repository.write("inner/a.txt", "x\n")
    try fixture.repository.git("add", "-A", in: inner)
    try fixture.repository.git(
      "-c", "user.name=Example", "-c", "user.email=example@invalid", "commit", "--quiet", "-m",
      "inner", in: inner)

    let report = fixture.run()
    #expect(report.status == 2)
    #expect(report.standardError.contains("submodule or a nested git repository"))
    #expect(!report.standardOutput.contains("Snapshot id"))
    let guarded = fixture.run(String(repeating: "0", count: 40))
    #expect(guarded.status == 2)
    #expect(guarded.standardError.contains("submodule or a nested git repository"))
  }

  @Test func outsideARepositoryTheGuardGivesStatus2() throws {
    let repository = try TemporaryRepository(initialized: false)
    let outcome = repository.run(["release-guard"])
    #expect(outcome.status == 2)
    #expect(outcome.standardOutput == "")
    #expect(outcome.standardError.contains("not inside a git working tree"))
  }

  @Test func theScratchFolderIsMadeUnderTheTemporaryFolderOfTheCallerAndRemoved() throws {
    let fixture = try GuardFixture()
    try fixture.repository.write("new.txt", "x\n")
    _ = try fixture.snapshotID()
    #expect(fixture.run("0").status == 1)
    #expect(try FileManager.default.contentsOfDirectory(atPath: fixture.temporary) == [])
  }
}

/// C10 of the spec of E-01, the part of T8: the two forms of the command and the four conditions.
@Suite struct ReleaseGuardTests {
  private static let idRefusal =
    "release-guard: the confirmed id is not the snapshot id of the tree as it is now"
  private static let settingsPrefix = "Config/Local.xcconfig: release-guard: "
  private static let keyFilePrefix =
    "release-guard: the key file ~/.appstoreconnect/private_keys/AuthKey_<CLAM_ASC_KEY_ID>.p8 "

  /// Runs the guard form with the right id and expects status 1 and exactly this one line.
  private func expectOneRefusal(
    _ fixture: GuardFixture, _ line: String, sourceLocation: SourceLocation = #_sourceLocation
  ) throws {
    let outcome = fixture.run(try fixture.snapshotID())
    #expect(outcome.status == 1, sourceLocation: sourceLocation)
    #expect(outcome.lines == [line], sourceLocation: sourceLocation)
    #expect(outcome.standardError == "", sourceLocation: sourceLocation)
  }

  // MARK: The two forms

  @Test func withAllFourConditionsTheGuardPrintsNothingAndExitsWithZero() throws {
    let fixture = try GuardFixture()
    let outcome = fixture.run(try fixture.snapshotID())
    #expect(outcome.standardOutput == "")
    #expect(outcome.standardError == "")
    #expect(outcome.status == 0)
  }

  @Test func theReportPrintsTheIdAndThreeLinesThatHold() throws {
    let fixture = try GuardFixture()
    let outcome = fixture.run()
    #expect(outcome.status == 0)
    #expect(outcome.standardError == "")
    let id = try #require(outcome.lines.first).dropFirst("Snapshot id: ".count)
    #expect(
      outcome.lines == [
        "Snapshot id: \(id)",
        "The selected Xcode is 27.x: yes",
        "Config/Local.xcconfig gives the four values: yes",
        "The key file is in place and private: yes",
      ])
    #expect(id.count == 40)
    #expect(try fixture.repository.gitOutput("rev-parse", "HEAD^{tree}") == String(id))
  }

  @Test func theReportSaysWhyAConditionDoesNotHoldAndStillExitsWithZero() throws {
    let fixture = try GuardFixture()
    try fixture.setXcode("Xcode 26.4")
    try fixture.writeSettings(
      GuardFixture.settings(replacing: "CLAM_TEAM_ID", with: ["CLAM_TEAM_ID ="]))
    try fixture.writeKeyFile(mode: 0o640)
    let outcome = fixture.run()
    #expect(outcome.status == 0)
    #expect(outcome.standardError == "")
    #expect(outcome.lines.count == 4)
    #expect(outcome.lines.first?.hasPrefix("Snapshot id: ") == true)
    #expect(
      Array(outcome.lines.dropFirst()) == [
        "The selected Xcode is 27.x: no: xcodebuild -version says \"Xcode 26.4\"",
        "Config/Local.xcconfig gives the four values: no: CLAM_TEAM_ID has no value",
        "The key file is in place and private: no: the key file "
          + "~/.appstoreconnect/private_keys/AuthKey_<CLAM_ASC_KEY_ID>.p8 gives permissions to "
          + "its group (chmod 600)",
      ])
  }

  @Test func onlyTheReleaseGuardTakesAnArgument() throws {
    let fixture = try GuardFixture()
    let tooMany = fixture.run("a", "b")
    #expect(tooMany.status == 2)
    #expect(tooMany.standardOutput == "")
    #expect(tooMany.standardError.contains("too many arguments"))
    #expect(fixture.repository.run(["whitespace", "x"]).status == 2)
  }

  // MARK: Condition 1, the id

  @Test func anIdThatIsNotTheIdOfTheTreeIsRefused() throws {
    let fixture = try GuardFixture()
    let outcome = fixture.run(String(repeating: "0", count: 40))
    #expect(outcome.status == 1)
    #expect(outcome.lines == [Self.idRefusal])
  }

  @Test func aPrefixOfTheIdIsRefused() throws {
    let fixture = try GuardFixture()
    let id = try fixture.snapshotID()
    for length in [7, 12, 39] {
      let outcome = fixture.run(String(id.prefix(length)))
      #expect(outcome.status == 1, "\(length)")
      #expect(outcome.lines == [Self.idRefusal], "\(length)")
    }
  }

  @Test func theIdWithAnythingMoreOrInCapitalLettersOrEmptyIsRefused() throws {
    let fixture = try GuardFixture()
    let id = try fixture.snapshotID()
    for confirmed in [id + "0", id + "\n", " " + id, id.uppercased(), ""] {
      let outcome = fixture.run(confirmed)
      #expect(outcome.status == 1, "\(confirmed)")
      #expect(outcome.lines == [Self.idRefusal], "\(confirmed)")
    }
  }

  @Test func theRightIdAfterAFileChangedIsRefused() throws {
    let fixture = try GuardFixture()
    let id = try fixture.snapshotID()
    #expect(fixture.run(id).status == 0)
    try fixture.repository.write("README.md", "Example, changed after the plan\n")
    let outcome = fixture.run(id)
    #expect(outcome.status == 1)
    #expect(outcome.lines == [Self.idRefusal])
  }

  // MARK: Condition 2, the Xcode

  @Test(arguments: [
    "Xcode 26.4", "Xcode 28.0", "Xcode 27", "Xcode 27.", "Xcode 270.1", "Xcode 127.2",
    "Xcode 27.x", "Xcode 27.2 beta", "Xcode 27.2.", " Xcode 27.2", "xcode 27.2",
  ])
  func anXcodeThatIsNot27IsRefused(firstLine: String) throws {
    let fixture = try GuardFixture()
    try fixture.setXcode(firstLine)
    try expectOneRefusal(
      fixture,
      "release-guard: the selected Xcode is not 27.x: xcodebuild -version says \"\(firstLine)\"")
  }

  @Test(arguments: ["Xcode 27.0", "Xcode 27.2", "Xcode 27.10.1"])
  func everyXcode27IsAccepted(firstLine: String) throws {
    let fixture = try GuardFixture()
    try fixture.setXcode(firstLine)
    let outcome = fixture.run(try fixture.snapshotID())
    #expect(outcome.status == 0)
    #expect(outcome.standardOutput == "")
  }

  @Test func anXcodebuildThatFailsOrPrintsNothingIsRefused() throws {
    let fixture = try GuardFixture()
    try fixture.setXcode("Xcode 27.2", status: 1)
    try expectOneRefusal(
      fixture,
      "release-guard: the selected Xcode is not 27.x: xcodebuild -version exited with "
        + "status 1")
    try fixture.setXcode(nil)
    try expectOneRefusal(
      fixture, "release-guard: the selected Xcode is not 27.x: xcodebuild -version printed nothing"
    )
  }

  @Test func anXcodebuildThatCannotBeRunGivesStatus2() throws {
    let fixture = try GuardFixture()
    let id = try fixture.snapshotID()
    // A PATH with git and without xcodebuild.
    let tools = try fixture.repository.outsideDirectory("tools")
    let git = tools + "/git"
    try Data("#!/bin/sh\nexec /usr/bin/git \"$@\"\n".utf8).write(to: URL(fileURLWithPath: git))
    try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: git)
    fixture.environment["PATH"] = tools

    let guarded = fixture.run(id)
    #expect(guarded.status == 2)
    #expect(guarded.standardOutput == "")
    #expect(guarded.standardError.contains("xcodebuild cannot be run"))
    let report = fixture.run()
    #expect(report.status == 2)
    #expect(report.lines.contains("Snapshot id: \(id)"))
    #expect(report.lines.contains("The selected Xcode is 27.x: unknown"))
  }

  // MARK: Condition 3, the local settings

  @Test func noSettingsFileIsRefusedAndTheKeyFileWithIt() throws {
    let fixture = try GuardFixture()
    try fixture.repository.remove(ReleaseGuard.settingsPath)
    let outcome = fixture.run(try fixture.snapshotID())
    #expect(outcome.status == 1)
    #expect(
      outcome.lines == [
        Self.settingsPrefix + "the file does not exist; copy Config/Local.xcconfig.example to it "
          + "and fill in the four values",
        "release-guard: there is no key id, so no key file: Config/Local.xcconfig does not give "
          + "CLAM_ASC_KEY_ID",
      ])
  }

  @Test func aSettingsFileThatIsAFolderIsRefused() throws {
    let fixture = try GuardFixture()
    try fixture.repository.remove(ReleaseGuard.settingsPath)
    _ = try fixture.repository.directory(ReleaseGuard.settingsPath)
    let outcome = fixture.run(try fixture.snapshotID())
    #expect(outcome.status == 1)
    #expect(outcome.lines.first?.hasPrefix(Self.settingsPrefix) == true)
    #expect(outcome.lines.count == 2)
  }

  /// The target stands for the key file: a temporary file that holds valid settings, so that a
  /// guard that followed the link would see all four values and pass condition 3. Its mode is 0, so
  /// that opening it would fail with another reason than the one of the link. A guard that opened
  /// the target would get a different line, and a value of it could reach the output.
  @Test func aSettingsFileThatIsASymbolicLinkIsRefusedAndNotOpened() throws {
    let fixture = try GuardFixture()
    let target = try fixture.repository.outsideDirectory("stands-for-the-key") + "/target"
    let secret = "NeverPrinted-0a1b2c"
    try Data((GuardFixture.settings() + "// \(secret)\n").utf8).write(
      to: URL(fileURLWithPath: target))
    try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: target)
    let link = fixture.repository.root + "/" + ReleaseGuard.settingsPath
    try fixture.repository.remove(ReleaseGuard.settingsPath)
    try FileManager.default.createSymbolicLink(atPath: link, withDestinationPath: target)

    let outcome = fixture.run(try fixture.snapshotID())
    #expect(outcome.status == 1)
    #expect(
      outcome.lines == [
        Self.settingsPrefix + "it is a symbolic link; put the file itself there",
        "release-guard: there is no key id, so no key file: Config/Local.xcconfig does not give "
          + "CLAM_ASC_KEY_ID",
      ])
    #expect(!outcome.standardOutput.contains(secret))
    #expect(!outcome.standardError.contains(secret))
    // The report form says the same.
    let report = fixture.run()
    #expect(report.status == 0)
    #expect(
      report.lines.contains(
        "Config/Local.xcconfig gives the four values: no: it is a symbolic link; put the file "
          + "itself there"))
    // A link to nothing is a link too.
    try FileManager.default.removeItem(atPath: link)
    try FileManager.default.createSymbolicLink(
      atPath: link, withDestinationPath: target + "-missing")
    #expect(
      fixture.run(try fixture.snapshotID()).lines.first
        == Self.settingsPrefix + "it is a symbolic link; put the file itself there")
  }

  /// The refusal of a broken key, and the refusal of the key file when the broken key is the key
  /// id: condition 4 has no key id then.
  private func expectKeyRefusal(
    _ key: String, _ lines: [String], _ reason: String,
    sourceLocation: SourceLocation = #_sourceLocation
  ) throws {
    let fixture = try GuardFixture()
    try fixture.writeSettings(GuardFixture.settings(replacing: key, with: lines))
    var expected = [Self.settingsPrefix + reason]
    if key == ReleaseGuard.keyIDKey {
      expected.append(
        "release-guard: there is no key id, so no key file: Config/Local.xcconfig does not give "
          + "CLAM_ASC_KEY_ID")
    }
    let outcome = fixture.run(try fixture.snapshotID())
    #expect(outcome.status == 1, sourceLocation: sourceLocation)
    #expect(outcome.lines == expected, sourceLocation: sourceLocation)
    let report = fixture.run()
    #expect(report.status == 0, sourceLocation: sourceLocation)
    #expect(
      report.lines.contains("Config/Local.xcconfig gives the four values: no: " + reason),
      sourceLocation: sourceLocation)
  }

  @Test(arguments: GuardFixture.keys)
  func aKeyThatIsMissingIsRefused(key: String) throws {
    try expectKeyRefusal(key, [], "\(key) is missing")
    // A line that comments the key out does not give it.
    try expectKeyRefusal(key, ["// \(key) = VALUE00000"], "\(key) is missing")
  }

  @Test(arguments: GuardFixture.keys)
  func aKeyWithoutAValueIsRefused(key: String) throws {
    try expectKeyRefusal(key, ["\(key) ="], "\(key) has no value")
    try expectKeyRefusal(key, ["\(key) =  \t "], "\(key) has no value")
  }

  @Test(arguments: GuardFixture.keys)
  func aKeyWrittenTwiceIsRefused(key: String) throws {
    try expectKeyRefusal(
      key, ["\(key) = VALUE00000", "\(key) = VALUE00000"], "\(key) is written on 2 lines")
    try expectKeyRefusal(
      key, ["\(key) = VALUE00000", "\(key)[sdk=iphoneos*] = VALUE00000"],
      "\(key) is written on 2 lines")
  }

  @Test(arguments: GuardFixture.keys)
  func aKeyWithAConditionIsRefused(key: String) throws {
    try expectKeyRefusal(
      key, ["\(key)[sdk=iphoneos*] = VALUE00000"], "\(key) has a condition in brackets")
    try expectKeyRefusal(
      key, ["\(key) [config=Release] = VALUE00000"], "\(key) has a condition in brackets")
  }

  @Test(arguments: GuardFixture.keys)
  func aKeyWithAReferenceIsRefused(key: String) throws {
    let reason = "\(key) refers to another setting with $(...) or ${...}"
    try expectKeyRefusal(key, ["\(key) = $(OTHER_SETTING)"], reason)
    try expectKeyRefusal(key, ["\(key) = PREFIX${OTHER_SETTING}"], reason)
  }

  @Test(arguments: GuardFixture.keys)
  func aKeyThatIsNoPlainLineIsRefused(key: String) throws {
    try expectKeyRefusal(key, ["\(key) VALUE00000"], "\(key) is not written as KEY = value")
    try expectKeyRefusal(key, ["\(key)"], "\(key) is not written as KEY = value")
    try expectKeyRefusal(
      key, ["\(key) = VALUE00000 // a comment"], "\(key) has a // comment after its value")
    try expectKeyRefusal(
      key, ["\(key) = VALUE00000\r"], "the line of \(key) holds a control character")
  }

  @Test func commentsEmptyLinesAndOtherKeysDoNotMatter() throws {
    let fixture = try GuardFixture()
    try fixture.writeSettings(
      """
      // A comment, then an empty line.

      // CLAM_TEAM_ID = A commented-out line
        // CLAM_TEAM_ID[sdk=iphoneos*] = Another one
      CLAM_BUNDLE_ID = com.example.Clam
      CLAM_TEAM_IDS = Another key
      CLAM_TEAM_ID_OLD = Another key
      #include? "Other.xcconfig"
      CLAM_TEAM_ID=\(GuardFixture.teamID)
      \tCLAM_RELEASE_PROFILE   =   \(GuardFixture.profile)\t
        CLAM_ASC_KEY_ID = \(GuardFixture.keyID)
      CLAM_ASC_ISSUER_ID = \(GuardFixture.issuerID)
      """)
    let outcome = fixture.run(try fixture.snapshotID())
    #expect(outcome.standardOutput == "")
    #expect(outcome.status == 0)
  }

  @Test func theValuesAreReadAsTheScriptReadsThem() {
    let reading = LocalSettings.judge(
      Array(
        (GuardFixture.settings(
          replacing: "CLAM_RELEASE_PROFILE",
          with: [
            "  CLAM_RELEASE_PROFILE\t=  Example Profile \t"
          ])).utf8))
    #expect(reading.reasons == [])
    #expect(
      reading.values == [
        "CLAM_TEAM_ID": GuardFixture.teamID, "CLAM_RELEASE_PROFILE": GuardFixture.profile,
        "CLAM_ASC_KEY_ID": GuardFixture.keyID, "CLAM_ASC_ISSUER_ID": GuardFixture.issuerID,
      ])
  }

  @Test func theExampleFileIsRefusedForEachOfTheFourKeys() throws {
    let fixture = try GuardFixture()
    try fixture.writeSettings(try RepositoryFile.read("Config/Local.xcconfig.example"))
    let outcome = fixture.run(try fixture.snapshotID())
    #expect(outcome.status == 1)
    #expect(
      outcome.lines == [
        Self.settingsPrefix + "CLAM_TEAM_ID has no value; CLAM_RELEASE_PROFILE has no value; "
          + "CLAM_ASC_KEY_ID has no value; CLAM_ASC_ISSUER_ID has no value",
        "release-guard: there is no key id, so no key file: Config/Local.xcconfig does not give "
          + "CLAM_ASC_KEY_ID",
      ])
  }

  // MARK: Condition 4, the key file

  @Test func noKeyFileIsRefused() throws {
    let fixture = try GuardFixture()
    try FileManager.default.removeItem(atPath: fixture.keyFile)
    try expectOneRefusal(fixture, Self.keyFilePrefix + "does not exist")
    try FileManager.default.removeItem(atPath: fixture.repository.home + "/.appstoreconnect")
    try expectOneRefusal(fixture, Self.keyFilePrefix + "does not exist")
  }

  @Test func aKeyFileThatTheGroupCanUseIsRefused() throws {
    let fixture = try GuardFixture()
    for mode in [0o640, 0o620, 0o610] {
      try fixture.writeKeyFile(mode: mode)
      try expectOneRefusal(
        fixture, Self.keyFilePrefix + "gives permissions to its group (chmod 600)")
    }
  }

  @Test func aKeyFileThatOthersCanUseIsRefused() throws {
    let fixture = try GuardFixture()
    for mode in [0o604, 0o602, 0o601] {
      try fixture.writeKeyFile(mode: mode)
      try expectOneRefusal(fixture, Self.keyFilePrefix + "gives permissions to others (chmod 600)")
    }
  }

  @Test func aKeyFileThatIsASymbolicLinkIsRefused() throws {
    let fixture = try GuardFixture()
    // The target is a private file of the right kind: only the link is wrong.
    let target = fixture.repository.home + "/elsewhere.p8"
    try FileManager.default.moveItem(atPath: fixture.keyFile, toPath: target)
    try FileManager.default.createSymbolicLink(
      atPath: fixture.keyFile, withDestinationPath: target)
    try expectOneRefusal(
      fixture, Self.keyFilePrefix + "is a symbolic link; put the file itself there")
  }

  @Test func aKeyFileThatItsOwnerCannotReadIsRefused() throws {
    let fixture = try GuardFixture()
    try fixture.writeKeyFile(mode: 0o200)
    try expectOneRefusal(fixture, Self.keyFilePrefix + "cannot be read by its owner")
  }

  @Test func aKeyFileThatIsAFolderIsRefused() throws {
    let fixture = try GuardFixture()
    try FileManager.default.removeItem(atPath: fixture.keyFile)
    try FileManager.default.createDirectory(
      atPath: fixture.keyFile, withIntermediateDirectories: false)
    try expectOneRefusal(fixture, Self.keyFilePrefix + "is not a regular file")
  }

  @Test func aKeyFileThatOnlyItsOwnerCanReadPasses() throws {
    let fixture = try GuardFixture()
    for mode in [0o400, 0o600, 0o700] {
      try fixture.writeKeyFile(mode: mode)
      let outcome = fixture.run(try fixture.snapshotID())
      #expect(outcome.status == 0, "\(mode)")
      #expect(outcome.standardOutput == "", "\(mode)")
    }
  }

  @Test func theKeyFileIsLookedForInTheHomeOfTheCaller() throws {
    let fixture = try GuardFixture()
    fixture.environment["HOME"] = try fixture.repository.outsideDirectory("another-home")
    try expectOneRefusal(fixture, Self.keyFilePrefix + "does not exist")
    fixture.environment["HOME"] = nil
    try expectOneRefusal(
      fixture,
      "release-guard: HOME is not set, so the key file "
        + "~/.appstoreconnect/private_keys/AuthKey_<CLAM_ASC_KEY_ID>.p8 cannot be found")
  }

  @Test func aKeyIDWithASlashIsRefused() throws {
    let fixture = try GuardFixture()
    try fixture.writeSettings(
      GuardFixture.settings(replacing: "CLAM_ASC_KEY_ID", with: ["CLAM_ASC_KEY_ID = ../KEYID"]))
    try expectOneRefusal(
      fixture,
      "release-guard: CLAM_ASC_KEY_ID holds a slash, so it names no file in "
        + "~/.appstoreconnect/private_keys")
  }

  // MARK: Several reasons, and what is never printed

  @Test func severalReasonsAreAllPrinted() throws {
    let fixture = try GuardFixture()
    try fixture.setXcode("Xcode 26.4")
    try fixture.writeSettings(
      GuardFixture.settings(replacing: "CLAM_TEAM_ID")
        .replacingOccurrences(of: GuardFixture.profile, with: ""))
    try fixture.writeKeyFile(mode: 0o644)
    let outcome = fixture.run(String(repeating: "0", count: 40))
    #expect(outcome.status == 1)
    #expect(
      outcome.lines == [
        Self.idRefusal,
        "release-guard: the selected Xcode is not 27.x: xcodebuild -version says \"Xcode 26.4\"",
        Self.settingsPrefix + "CLAM_TEAM_ID is missing; CLAM_RELEASE_PROFILE has no value",
        Self.keyFilePrefix + "gives permissions to its group (chmod 600); "
          + "the key file ~/.appstoreconnect/private_keys/AuthKey_<CLAM_ASC_KEY_ID>.p8 gives "
          + "permissions to others (chmod 600)",
      ])
  }

  @Test func noOutputHoldsAValueOfTheSettingsFileOrOfTheKeyFile() throws {
    let fixture = try GuardFixture()
    let id = try fixture.snapshotID()
    var setups: [(String, () throws -> Void)] = [
      (
        "everything wrong at once",
        {
          try fixture.setXcode("Xcode 26.4")
          try fixture.writeKeyFile(mode: 0o644)
        }
      ),
      ("no key file", { try FileManager.default.removeItem(atPath: fixture.keyFile) }),
    ]
    for (key, line) in GuardFixture.settingsLines {
      let value = String(line.split(separator: "=", maxSplits: 1)[1].dropFirst())
      setups.append(
        (
          "\(key) broken in several ways",
          {
            try fixture.writeSettings(
              GuardFixture.settings(replacing: key, with: [line, "\(key)[sdk=*] = \(value)"]))
          }
        ))
      setups.append(
        (
          "\(key) with a comment",
          {
            try fixture.writeSettings(
              GuardFixture.settings(replacing: key, with: [line + " // \(value)"]))
          }
        ))
      setups.append(
        (
          "\(key) with a reference",
          {
            try fixture.writeSettings(
              GuardFixture.settings(replacing: key, with: [line + "$(X)"]))
          }
        ))
    }
    for (title, setup) in setups {
      try fixture.writeSettings(GuardFixture.settings())
      try fixture.writeKeyFile(mode: 0o600)
      try setup()
      for outcome in [fixture.run(), fixture.run(id), fixture.run("0")] {
        let printed = outcome.standardOutput + outcome.standardError
        #expect(printed != "", "\(title)")
        for value in GuardFixture.values + [GuardFixture.keyFileContent] {
          #expect(!printed.contains(value), "\(title): \(value)")
        }
      }
    }
  }
}

/// The snapshot id that `scripts/clean-copy.sh` of the repository prints for a temporary
/// repository: the script is copied into it and run there, and its copy is removed.
enum CleanCopy {
  /// Puts the script into the repository and returns its path.
  static func install(into repository: TemporaryRepository) throws -> String {
    let path = try repository.write(
      "scripts/clean-copy.sh", try RepositoryFile.read("scripts/clean-copy.sh"))
    try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: path)
    return path
  }

  static func snapshotID(
    _ script: String, of repository: TemporaryRepository, environment: [String: String]
  ) throws -> String {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/bin/bash")
    process.arguments = [script]
    process.currentDirectoryURL = URL(fileURLWithPath: repository.root)
    process.environment = environment
    let pipe = Pipe()
    process.standardOutput = pipe
    process.standardError = FileHandle.nullDevice
    try process.run()
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    let lines = String(decoding: data, as: UTF8.self).split(separator: "\n").map(String.init)
    guard process.terminationStatus == 0, lines.count == 2 else {
      throw FixtureError(
        description: "clean-copy.sh failed with status \(process.terminationStatus)")
    }
    try FileManager.default.removeItem(atPath: lines[0])
    return lines[1]
  }
}

/// Every file, folder and link below a folder, `.git` included: its kind, permissions, times and
/// content.
enum FolderState {
  struct Entry: Equatable {
    let mode: UInt16
    let modified: [Int]
    let content: Data
  }

  static func read(_ root: String) throws -> [String: Entry] {
    var found: [String: Entry] = [:]
    let enumerator = try #require(FileManager.default.enumerator(atPath: root))
    for case let path as String in enumerator {
      let full = root + "/" + path
      var status = stat()
      guard lstat(full, &status) == 0 else {
        throw FixtureError(description: "cannot look at \(path)")
      }
      let content: Data
      switch status.st_mode & S_IFMT {
      case S_IFREG:
        content = try Data(contentsOf: URL(fileURLWithPath: full))
      case S_IFLNK:
        content = Data(try FileManager.default.destinationOfSymbolicLink(atPath: full).utf8)
      default:
        content = Data()
      }
      found[path] = Entry(
        mode: status.st_mode,
        modified: [status.st_mtimespec.tv_sec, status.st_mtimespec.tv_nsec],
        content: content)
    }
    return found
  }
}
