import Foundation
import Testing

@testable import ClamChecksCore

/// C1 of the spec of E-03: `language`, the script of a character in the content and in the path.
@Suite struct LanguageCheckTests {
  private let zhe = Letters.scalar(0x0416)
  private let omega = Letters.scalar(0x03A9)

  /// What `language` prints for one file in a new repository (the file stays untracked).
  private func outcome(_ path: String, _ content: [UInt8]) throws -> TemporaryRepository.Outcome {
    let repository = try TemporaryRepository()
    try repository.write(path, content)
    return repository.run(["language"])
  }

  private func outcome(_ path: String, _ content: String) throws -> TemporaryRepository.Outcome {
    try outcome(path, Array(content.utf8))
  }

  // MARK: Letters that fail

  @Test func aCyrillicLetterInTheContentFails() throws {
    let result = try outcome("a.txt", "ab\(zhe)\n")
    #expect(result.status == 1)
    #expect(
      result.lines == [
        "a.txt:1:3: language: content has the Cyrillic character U+0416 outside the localization paths"
      ])
  }

  @Test func aGreekLetterInTheContentFails() throws {
    let result = try outcome("a.txt", "\(omega)\n")
    #expect(result.status == 1)
    #expect(
      result.lines == [
        "a.txt:1:1: language: content has the Greek character U+03A9 outside the localization paths"
      ])
  }

  @Test(
    arguments: [
      // Cyrillic: the main block, Extended-A, Extended-B, Extended-C, the combining mark.
      0x0416, 0x2DF0, 0xA640, 0x1C80, 0x0483,
      // Greek: the main block in both cases, Greek Extended, the ohm sign (script Greek).
      0x03A9, 0x03C9, 0x1F00, 0x2126,
    ] as [UInt32])
  func aLetterOfEachBlockOfEachScriptFails(_ value: UInt32) throws {
    let result = try outcome("a.txt", "x\(Letters.scalar(value))\n")
    #expect(result.status == 1)
    #expect(result.lines.count == 1)
    #expect(result.lines.first?.hasPrefix("a.txt:1:2: language: ") == true)
  }

  @Test func theMessageNamesTheCodePointAndTheOutputIsAscii() throws {
    let result = try outcome("a.txt", "\(Letters.scalar(0xA640))\n\(omega)\n")
    #expect(result.standardOutput.utf8.allSatisfy { $0 < 0x80 })
    #expect(result.standardOutput.contains("U+A640"))
    #expect(result.standardOutput.contains("U+03A9"))
  }

  @Test func theColumnCountsBytesAndNotCharacters() throws {
    // Two bytes for U+00E9 and three for U+20AC come before the letter: it starts at byte 6.
    let result = try outcome("a.txt", Letters.latinEAcute + "\u{20AC}" + zhe + "\n")
    #expect(result.lines.first?.hasPrefix("a.txt:1:6: language: ") == true)
  }

  @Test func oneViolationForEachLineWithTheFirstLetterOfTheLine() throws {
    let result = try outcome("a.txt", "ok\n\(zhe)\(omega)\n\nx\(omega)\(zhe)\n")
    try #require(result.lines.count == 2)
    #expect(result.lines[0].hasPrefix("a.txt:2:1: language: content has the Cyrillic"))
    #expect(result.lines[1].hasPrefix("a.txt:4:2: language: content has the Greek"))
  }

  @Test func aLetterAfterBytesThatAreNotUTF8IsStillFound() throws {
    let bytes: [UInt8] = [0xFF, 0xFE] + Array(zhe.utf8) + [0x0A]
    let result = try outcome("a.txt", bytes)
    #expect(result.lines.first?.hasPrefix("a.txt:1:3: language: ") == true)
  }

  @Test func aLetterOnTheLastLineWithoutLineFeedFails() throws {
    let result = try outcome("a.txt", "x\n\(zhe)")
    #expect(result.lines.first?.hasPrefix("a.txt:2:1: language: ") == true)
  }

  // MARK: The path

  @Test func aLetterInTheNameOfAFileFails() throws {
    let result = try outcome("notes-\(zhe).txt", "clean\n")
    #expect(result.status == 1)
    #expect(
      result.lines == [
        "notes-\(zhe).txt: language: path has the Cyrillic character U+0416 outside the localization paths"
      ])
  }

  @Test func aLetterInTheNameOfAFolderFails() throws {
    let result = try outcome("docs-\(omega)/a.txt", "clean\n")
    #expect(result.lines.count == 1)
    #expect(
      result.lines.first?.hasPrefix("docs-\(omega)/a.txt: language: path has the Greek") == true)
  }

  @Test func theNameAndTheContentAreReportedSeparately() throws {
    let result = try outcome("\(zhe).txt", "\(omega)\n")
    try #require(result.lines.count == 2)
    #expect(result.lines[0].contains(": language: path has the Cyrillic"))
    #expect(result.lines[1].contains(":1:1: language: content has the Greek"))
  }

  @Test func aLetterInTheNameOfABinaryFileOrOfALinkFails() throws {
    let repository = try TemporaryRepository()
    try repository.write("bin-\(zhe).dat", [0x00, 0x01])
    try repository.makeSymbolicLink("link-\(omega)", to: "nowhere")
    let result = repository.run(["language"])
    #expect(result.status == 1)
    #expect(result.lines.count == 2)
  }

  // MARK: What passes

  @Test func latinTextDigitsAndPunctuationPass() throws {
    let result = try outcome(
      "a.txt", "Plain text, 0123456789 (and) [punctuation]: \"ok\"; ~!@#$%^&*-_=+\n")
    #expect(result.status == 0)
    #expect(result.standardOutput == "")
  }

  @Test(
    arguments: [
      // Common: the micro sign, the euro sign, an arrow, an em dash, a box drawing, a check mark.
      0x00B5, 0x20AC, 0x2192, 0x2014, 0x2500, 0x2713,
      // Latin with marks, and marks that are Inherited.
      0x00E9, 0x0301, 0x0342,
      // Other scripts: Han, Hebrew, Arabic, Hiragana, Armenian.
      0x4E2D, 0x05D0, 0x0627, 0x3042, 0x0531,
      // An emoji.
      0x1F600,
    ] as [UInt32])
  func aSymbolOrALetterOfAnotherScriptPasses(_ value: UInt32) throws {
    let character = Letters.scalar(value)
    let result = try outcome("\(character).txt", "x\(character)y\n")
    #expect(result.status == 0)
    #expect(result.standardOutput == "")
  }

  // MARK: The localization paths

  private static let exemptPaths = [
    "Packages/ClamKit/Sources/Localization/Resources/Localizable.xcstrings",
    "App/InfoPlist.xcstrings",
    "AppStore/metadata/ru/description.txt",
    "AppStore/metadata/ru/deep/er/name.txt",
    "AppStore/metadata/el/description.txt",
  ]

  @Test(arguments: exemptPaths)
  func theSameLettersPassUnderALocalizationPath(_ path: String) throws {
    let result = try outcome(
      path, "\(zhe) \(omega) \(Letters.scalar(0xA640)) \(Letters.scalar(0x1F00))\n")
    #expect(result.status == 0)
    #expect(result.standardOutput == "")
  }

  @Test func aPathIsExemptAsAWholeAlsoItsName() throws {
    let result = try outcome("AppStore/metadata/ru/\(zhe)-\(omega).txt", "clean\n")
    #expect(result.status == 0)
    #expect(result.standardOutput == "")
  }

  @Test(arguments: [
    "Other/App/InfoPlist.xcstrings",
    "App/InfoPlist.xcstrings.bak",
    "App/Sub/InfoPlist.xcstrings",
    "Localizable.xcstrings",
    "Packages/ClamKit/Sources/Localization/Localizable.xcstrings",
    "Packages/ClamKit/Sources/Localization/Resources/Localizable.xcstrings.old",
    "Other/Packages/ClamKit/Sources/Localization/Resources/Localizable.xcstrings",
    "AppStore/metadata/ru-extra/description.txt",
    "AppStore/metadata/russian/description.txt",
    "AppStore/metadata/de/description.txt",
    "AppStore/metadata/description.txt",
    "AppStore/metadata/ru",
    "AppStore/metadata/el.txt",
    "Other/AppStore/metadata/ru/description.txt",
  ])
  func aFileThatOnlyResemblesALocalizationPathFails(_ path: String) throws {
    let result = try outcome(path, "\(zhe)\n")
    #expect(result.status == 1)
    #expect(result.lines.count == 1)
    #expect(result.lines.first?.hasPrefix("\(path):1:1: language: ") == true)
  }

  @Test func theListOfExemptPathsIsTheRowLanguagesOfADR0001() throws {
    let adr = try RepositoryFile.read("docs/architecture/adr/0001-native-swift-stack.md")
    let row = try #require(adr.split(separator: "\n").first { $0.hasPrefix("| Languages |") })
    for path in LanguageCheck.exemptFiles + LanguageCheck.exemptDirectories {
      #expect(row.contains(path), "the row has no \(path)")
    }
    #expect(LanguageCheck.exemptFiles.count + LanguageCheck.exemptDirectories.count == 4)
  }

  // MARK: Which files are looked at

  @Test func aBinaryFileIsCheckedByItsNameAndNotByItsContent() throws {
    let repository = try TemporaryRepository()
    try repository.write("clean.dat", [0x00] + Array(zhe.utf8))
    let result = repository.run(["language"])
    #expect(result.status == 0)
  }

  @Test func aLinkIsNeverOpened() throws {
    let repository = try TemporaryRepository()
    let outside = try repository.write("../outside.txt", "\(zhe)\n")
    try repository.makeSymbolicLink("link.txt", to: outside)
    #expect(repository.run(["language"]).status == 0)
  }

  @Test func aFileThatGitIgnoresIsNotChecked() throws {
    let repository = try TemporaryRepository()
    try repository.write(".gitignore", "ignored.txt\n")
    try repository.write("ignored.txt", "\(zhe)\n")
    #expect(repository.run(["language"]).status == 0)
  }

  @Test func aTrackedFileIsCheckedWithTheContentItHasOnDiskNow() throws {
    let repository = try TemporaryRepository()
    try repository.write("t.txt", "clean\n")
    try repository.add("t.txt")
    try repository.write("t.txt", "\(zhe)\n")
    #expect(repository.run(["language"]).status == 1)
  }

  @Test func anEmptyRepositoryPasses() throws {
    let repository = try TemporaryRepository()
    #expect(repository.run(["language"]).status == 0)
  }
}
