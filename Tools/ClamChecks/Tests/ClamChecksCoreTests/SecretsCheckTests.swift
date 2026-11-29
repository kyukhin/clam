import Foundation
import Testing

@testable import ClamChecksCore

/// C4 of the spec of E-03: `secrets`, the rules S1 to S3. Every name and every value is put
/// together at run time from parts, so that no line of this file is such a line.
@Suite struct SecretsCheckTests {
  /// The spellings of a name made of two words: any case, with `_`, `-`, a space or nothing
  /// between the words.
  private static func spellings(_ first: String, _ second: String) -> [String] {
    let separators = ["_", "-", " ", ""]
    let cases: [(String) -> String] = [
      { $0.lowercased() }, { $0.uppercased() }, { $0.capitalized },
    ]
    var names: [String] = []
    for separator in separators {
      for style in cases {
        names.append(style(first) + separator + style(second))
      }
    }
    names.append(first.lowercased() + second.capitalized)
    return names
  }

  private static let hashNames = spellings("api", "hash")
  private static let idNames = spellings("api", "id")

  private static func hex(_ count: Int) -> String {
    String(repeating: "ab", count: (count + 1) / 2).prefix(count).description
  }

  private static func digits(_ count: Int) -> String {
    String(String(repeating: "1234567890", count: 4).prefix(count))
  }

  private func findings(
    _ text: String, path: String = "f.txt"
  ) throws -> TemporaryRepository.Outcome {
    let repository = try TemporaryRepository()
    try repository.write(path, text)
    return repository.run(["secrets"])
  }

  // MARK: S1

  @Test(arguments: hashNames)
  func s1EverySpellingOfTheNameFailsWithAValue(_ name: String) throws {
    let outcome = try findings("\(name) = \(Self.hex(32))\n")
    #expect(outcome.status == 1)
    #expect(outcome.lines.count == 1)
    #expect(outcome.lines.first?.hasPrefix("f.txt:1:") == true)
    #expect(outcome.lines.first?.contains(": secrets: S1 ") == true)
  }

  @Test func s1TheColumnIsTheStartOfTheValue() throws {
    let outcome = try findings("x = \"" + Self.hashNames[0] + "\": \"" + Self.hex(32) + "\"\n")
    let column = 5 + 1 + Self.hashNames[0].count + 4
    #expect(outcome.lines.first?.hasPrefix("f.txt:1:\(column): secrets: S1 ") == true)
  }

  @Test func s1UppercaseAndMixedHexDigitsFail() throws {
    let name = Self.hashNames[0]
    #expect(try findings("\(name)=" + Self.hex(32).uppercased() + "\n").status == 1)
    #expect(try findings("\(name)=" + "aB09" + Self.hex(28) + "\n").status == 1)
  }

  @Test func s1ADecimalRunOfThirtyTwoDigitsIsAlsoAHexRun() throws {
    #expect(try findings("\(Self.hashNames[0]) \(Self.digits(32))\n").status == 1)
  }

  @Test func s1TheValueMayComeBeforeTheName() throws {
    #expect(try findings("\(Self.hex(32)) is the \(Self.hashNames[0])\n").status == 1)
  }

  @Test func s1TheNameMayBeInsideAWord() throws {
    #expect(try findings("telegram\(Self.hashNames[4])Value: \(Self.hex(32))\n").status == 1)
  }

  @Test func s1ARunNextToAnOtherLetterIsStillARunOfTheHexDigits() throws {
    #expect(try findings("\(Self.hashNames[0]) = g\(Self.hex(32))g\n").status == 1)
  }

  @Test func s1ARunOfThirtyOneOrThirtyThreeDigitsPasses() throws {
    for count in [31, 33, 40, 64, 1, 16] {
      let outcome = try findings("\(Self.hashNames[0]) = \(Self.hex(count))\n")
      #expect(outcome.status == 0, "\(count) digits")
    }
  }

  @Test func s1TwoRunsThatAreNotThirtyTwoEachPass() throws {
    let text = "\(Self.hashNames[0]) \(Self.hex(16)) \(Self.hex(16))\n"
    #expect(try findings(text).status == 0)
  }

  @Test func s1ANameWithoutAValuePasses() throws {
    for name in Self.hashNames {
      #expect(try findings("The \(name) is read from the local file.\n").status == 0)
    }
  }

  @Test func s1ThePlaceholdersPass() throws {
    for name in Self.hashNames {
      #expect(try findings("\(name) = 0\n").status == 0)
      #expect(try findings("\(name) = <\(name)>\n").status == 0)
      #expect(try findings("\(name): \"<\(name)>\"\n").status == 0)
    }
  }

  @Test func s1AValueWithoutTheNamePasses() throws {
    #expect(try findings("checksum \(Self.hex(32))\n").status == 0)
  }

  @Test func s1TheNameAndTheValueOnDifferentLinesPass() throws {
    #expect(try findings("\(Self.hashNames[0]) =\n\(Self.hex(32))\n").status == 0)
  }

  @Test func s1OnlyOneSeparatorIsAllowedBetweenTheWords() throws {
    #expect(try findings("api__hash = \(Self.hex(32))\n").status == 0)
    #expect(try findings("api, hash = \(Self.hex(32))\n").status == 0)
  }

  // MARK: S2

  @Test(arguments: idNames)
  func s2EverySpellingOfTheNameFailsWithAValue(_ name: String) throws {
    let outcome = try findings("\(name) = \(Self.digits(7))\n")
    #expect(outcome.status == 1)
    #expect(outcome.lines.count == 1)
    #expect(outcome.lines.first?.contains(": secrets: S2 ") == true)
  }

  @Test func s2FiveAndTenDigitsFail() throws {
    #expect(try findings("\(Self.idNames[0]) = \(Self.digits(5))\n").status == 1)
    #expect(try findings("\(Self.idNames[0]) = \(Self.digits(10))\n").status == 1)
  }

  @Test func s2FourOrElevenDigitsPass() throws {
    #expect(try findings("\(Self.idNames[0]) = \(Self.digits(4))\n").status == 0)
    #expect(try findings("\(Self.idNames[0]) = \(Self.digits(11))\n").status == 0)
    #expect(try findings("\(Self.idNames[0]) = \(Self.digits(32))\n").status == 0)
  }

  @Test func s2TheColumnIsTheStartOfTheValue() throws {
    let name = Self.idNames[0]
    let outcome = try findings("\(name): \(Self.digits(6))\n")
    #expect(outcome.lines.first?.hasPrefix("f.txt:1:\(name.count + 3): secrets: S2 ") == true)
  }

  @Test func s2ANameWithoutAValueAndThePlaceholderPass() throws {
    for name in Self.idNames {
      #expect(try findings("The \(name) is read from the local file.\n").status == 0)
      #expect(try findings("\(name) = 0\n").status == 0)
      #expect(try findings("\(name) = <\(name)>\n").status == 0)
    }
  }

  @Test func s2ANumberWithoutTheNamePasses() throws {
    #expect(try findings("port \(Self.digits(8))\n").status == 0)
  }

  @Test func s2ARunBetweenLettersIsARunOfDigits() throws {
    #expect(try findings("\(Self.idNames[0]) = x\(Self.digits(6))x\n").status == 1)
  }

  // MARK: S3

  private static func header(_ words: String) -> String {
    let dashes = String(repeating: "-", count: 5)
    return dashes + "BEGIN" + words + "PRIVATE" + " " + "KEY" + dashes
  }

  @Test(arguments: [" ", " RSA ", " EC ", " OPENSSH ", " ENCRYPTED ", " DSA ", ""])
  func s3EveryHeaderOfAPrivateKeyBlockFails(_ words: String) throws {
    let outcome = try findings(Self.header(words) + "\nAAAA\n")
    #expect(outcome.status == 1)
    #expect(outcome.lines.count == 1)
    #expect(outcome.lines.first?.hasPrefix("f.txt:1:1: secrets: S3 ") == true)
  }

  @Test func s3TheHeaderMayStandInTheMiddleOfALine() throws {
    let outcome = try findings("key = \"" + Self.header(" RSA ") + "\"\n")
    #expect(outcome.lines.first?.hasPrefix("f.txt:1:8: secrets: S3 ") == true)
  }

  @Test func s3ThePublicPartsAndOtherHeadersPass() throws {
    let dashes = String(repeating: "-", count: 5)
    for text in [
      dashes + "BEGIN CERTIFICATE" + dashes,
      dashes + "BEGIN PUBLIC KEY" + dashes,
      dashes + "BEGIN RSA PUBLIC KEY" + dashes,
      dashes + "END " + "PRIVATE" + " KEY" + dashes,
      "PRIVATE" + " KEY" + dashes,
      dashes + "BEGIN " + "PRIVATE" + " KEY",
      dashes + "BEGIN rsa " + "PRIVATE" + " KEY" + dashes,
      dashes + "BEGIN RSA 2 " + "PRIVATE" + " KEY" + dashes,
      dashes + "BEGIN RSA\n" + "PRIVATE" + " KEY" + dashes,
      dashes + "BEGIN " + "PRIVATE" + " KEY " + dashes,
      "BEGIN " + "PRIVATE" + " KEY",
    ] {
      #expect(try findings(text + "\n").status == 0, "\(text)")
    }
  }

  // MARK: The output never repeats a value

  @Test func s1TheOutputDoesNotContainTheValue() throws {
    let value = Self.hex(32)
    let outcome = try findings("\(Self.hashNames[0]) = \(value)\n")
    #expect(outcome.status == 1)
    #expect(!outcome.standardOutput.contains(value))
    #expect(!outcome.standardOutput.lowercased().contains(value))
    #expect(!outcome.standardError.contains(value))
    #expect(outcome.standardOutput.contains("f.txt"))
  }

  @Test func s2TheOutputDoesNotContainTheValue() throws {
    let value = Self.digits(8)
    let outcome = try findings("\(Self.idNames[0]) = \(value)\n")
    #expect(outcome.status == 1)
    #expect(!outcome.standardOutput.contains(value))
    #expect(!outcome.standardError.contains(value))
  }

  @Test func s3TheOutputDoesNotContainTheMatchedHeader() throws {
    let matched = Self.header(" OPENSSH ")
    let outcome = try findings(matched + "\n")
    #expect(outcome.status == 1)
    #expect(!outcome.standardOutput.contains(matched))
    #expect(!outcome.standardOutput.contains("OPENSSH"))
    #expect(!outcome.standardError.contains("OPENSSH"))
  }

  // MARK: Lines and files

  @Test func oneViolationForEachRuleAndLine() throws {
    let name = Self.hashNames[0]
    let text =
      "\(name) \(Self.hex(32)) \(Self.hex(32))\nok\n\(name) \(Self.idNames[0]) \(Self.hex(32)) \(Self.digits(6))\n"
    let outcome = try findings(text)
    try #require(outcome.lines.count == 3)
    #expect(outcome.lines[0].hasPrefix("f.txt:1:"))
    #expect(outcome.lines[1].hasPrefix("f.txt:3:"))
    #expect(outcome.lines[2].hasPrefix("f.txt:3:"))
  }

  @Test func theLastLineWithoutALineFeedIsChecked() throws {
    #expect(try findings("ok\n\(Self.hashNames[0]) \(Self.hex(32))").lines.count == 1)
  }

  @Test func aCarriageReturnAtTheEndOfTheLineIsNoPartOfTheValue() throws {
    #expect(try findings("\(Self.hashNames[0]) \(Self.hex(32))\r\n").status == 1)
  }

  @Test func aFileThatIsNotUTF8IsStillRead() throws {
    let repository = try TemporaryRepository()
    let bytes: [UInt8] = [0xFF, 0xFE, 0x0A] + Array("\(Self.hashNames[0]) \(Self.hex(32))\n".utf8)
    try repository.write("f.txt", bytes)
    #expect(repository.run(["secrets"]).lines.first?.hasPrefix("f.txt:2:") == true)
  }

  @Test func aBinaryFileIsNotRead() throws {
    let repository = try TemporaryRepository()
    try repository.write(
      "f.dat", [0x00] + Array("\(Self.hashNames[0]) \(Self.hex(32))\n".utf8))
    #expect(repository.run(["secrets"]).status == 0)
  }

  @Test func aLinkIsNeverOpened() throws {
    let repository = try TemporaryRepository()
    let outside = try repository.write("../outside.txt", "\(Self.hashNames[0]) \(Self.hex(32))\n")
    try repository.makeSymbolicLink("link.txt", to: outside)
    #expect(repository.run(["secrets"]).status == 0)
  }

  @Test func aFileThatGitIgnoresIsNotChecked() throws {
    let repository = try TemporaryRepository()
    try repository.write(".gitignore", "ignored.txt\n")
    try repository.write("ignored.txt", "\(Self.hashNames[0]) \(Self.hex(32))\n")
    #expect(repository.run(["secrets"]).status == 0)
  }

  @Test func aTrackedFileIsCheckedWithTheContentItHasOnDiskNow() throws {
    let repository = try TemporaryRepository()
    try repository.write("t.txt", "clean\n")
    try repository.add("t.txt")
    try repository.write("t.txt", "\(Self.hashNames[0]) \(Self.hex(32))\n")
    #expect(repository.run(["secrets"]).status == 1)
  }

  @Test func theExampleFilePlaceholdersPass() throws {
    let text = "\(Self.hashNames[0]) = <\(Self.hashNames[0])>\n\(Self.idNames[0]) = 0\n"
    #expect(try findings(text, path: "Config/Local.xcconfig.example").status == 0)
  }
}
