import Testing

@testable import ClamChecksCore

/// AC4 of #75 and C5 of the spec of E-01: the scan of import declarations reads each form that
/// Swift allows and reads nothing in a comment, in a string literal or in a name.
@Suite struct ImportScannerTests {
  private func declaration(
    _ module: String, line: Int = 1, column: Int = 8, exported: Bool = false
  ) -> ImportDeclaration {
    ImportDeclaration(module: module, line: line, column: column, isExported: exported)
  }

  private func modules(_ source: String) -> [String] {
    ImportScanner.scan(source).map(\.module)
  }

  // MARK: The eight forms of a declaration

  @Test func form1APlainImportIsRead() {
    #expect(ImportScanner.scan("import A\n") == [declaration("A")])
    #expect(ImportScanner.scan("import A") == [declaration("A")])
  }

  @Test func form2APathCountsAsItsFirstComponent() {
    #expect(ImportScanner.scan("import A.B\n") == [declaration("A")])
    #expect(ImportScanner.scan("import A.B.C\n") == [declaration("A")])
  }

  @Test(arguments: [
    "typealias", "struct", "class", "enum", "protocol", "let", "var", "func",
  ])
  func form3AKindBeforeThePathIsSkipped(kind: String) {
    #expect(
      ImportScanner.scan("import \(kind) A.B\n")
        == [declaration("A", column: 8 + kind.utf8.count + 1)])
  }

  @Test(arguments: ["public", "package", "internal", "fileprivate", "private"])
  func form4AnAccessModifierBeforeImportIsSkipped(modifier: String) {
    #expect(
      ImportScanner.scan("\(modifier) import A\n") == [
        declaration("A", column: 8 + modifier.utf8.count + 1)
      ])
    #expect(!ImportScanner.scan("\(modifier) import A\n")[0].isExported)
  }

  @Test(arguments: ["@testable", "@preconcurrency", "@_implementationOnly", "@_exported"])
  func form5AnAttributeWithoutArgumentsIsSkipped(attribute: String) {
    let exported = attribute == "@_exported"
    let offset = attribute.utf8.count + 1
    // On the line of `import`.
    #expect(
      ImportScanner.scan("\(attribute) import A\n")
        == [declaration("A", column: 8 + offset, exported: exported)])
    // On a line of its own above it.
    #expect(
      ImportScanner.scan("\(attribute)\nimport A\n")
        == [declaration("A", line: 2, exported: exported)])
    // With a blank line and a comment between.
    #expect(
      ImportScanner.scan("\(attribute)\n\n// text\nimport A\n")
        == [declaration("A", line: 4, exported: exported)])
  }

  @Test func form5AnAttributeWithArgumentsInParenthesesIsSkipped() {
    #expect(ImportScanner.scan("@_spi(Name) import A\n") == [declaration("A", column: 20)])
    #expect(ImportScanner.scan("@_spi(Name)\nimport A\n") == [declaration("A", line: 2)])
    #expect(
      ImportScanner.scan("@_spi(Name, Other) @testable import A\n") == [
        declaration("A", column: 37)
      ])
    #expect(
      ImportScanner.scan("@available(iOS 26, *)\nimport A\n") == [declaration("A", line: 2)])
  }

  @Test func form5AnExportedAttributeNextToAnAttributeWithArgumentsIsStillRead() {
    // The group of arguments is skipped as a whole, so the attribute before it is not lost.
    #expect(
      ImportScanner.scan("@_exported @_spi(Name) import A\n")
        == [declaration("A", column: 31, exported: true)])
    #expect(
      ImportScanner.scan("@_spi(Name) @_exported import A\n")
        == [declaration("A", column: 31, exported: true)])
    #expect(
      ImportScanner.scan("@_exported\n@_spi(Name, Other)\npublic import A\n")
        == [declaration("A", line: 3, column: 15, exported: true)])
  }

  @Test func form5SeveralAttributesAndModifiersAreSkipped() {
    #expect(
      ImportScanner.scan("@testable @_spi(Name) public import A.B\n")
        == [declaration("A", column: 37)])
    #expect(
      ImportScanner.scan("@testable\n@preconcurrency\nprivate import struct A.B\n")
        == [declaration("A", line: 3, column: 23)])
    #expect(
      ImportScanner.scan("@testable\n@_exported\npublic import A\n")
        == [declaration("A", line: 3, column: 15, exported: true)])
    #expect(
      ImportScanner.scan("public @_exported import A\n")
        == [declaration("A", column: 26, exported: true)])
  }

  @Test func form6SeveralDeclarationsOnOneLineAreAllRead() {
    #expect(
      ImportScanner.scan("import A; import B\n") == [
        declaration("A"), declaration("B", column: 18),
      ])
    #expect(
      ImportScanner.scan("import A.X; @testable import B; import struct C.D\n")
        == [
          declaration("A"), declaration("B", column: 30), declaration("C", column: 47),
        ])
  }

  @Test func form6AnAttributeBelongsToTheDeclarationItStandsBefore() {
    #expect(
      ImportScanner.scan("import A; @_exported import B\n")
        == [declaration("A"), declaration("B", column: 29, exported: true)])
    #expect(
      ImportScanner.scan("@_exported import A; import B\n")
        == [declaration("A", column: 19, exported: true), declaration("B", column: 29)])
  }

  @Test func form7ADeclarationInsideIfIsReadInEveryBranch() {
    let source = """
      #if canImport(UIKit) && !targetEnvironment(macCatalyst)
      import A
      #elseif os(macOS)
      import B
      #else
      import C
      #endif
      """
    #expect(
      ImportScanner.scan(source)
        == [declaration("A", line: 2), declaration("B", line: 4), declaration("C", line: 6)])
  }

  @Test func form7ABranchWhoseConditionIsNeverTrueIsStillRead() {
    let source = "#if false\n@_exported import Hidden\n#endif\n"
    #expect(
      ImportScanner.scan(source) == [declaration("Hidden", line: 2, column: 19, exported: true)])
  }

  @Test func form7ADeclarationInsideABlockIsRead() {
    #expect(modules("#if DEBUG\n  #if TESTING\n    import A\n  #endif\n#endif\n") == ["A"])
    #expect(
      ImportScanner.scan("enum E {\n  import A\n}\n") == [declaration("A", line: 2, column: 10)])
  }

  @Test func form8ACommentAfterADeclarationDoesNotMatter() {
    #expect(ImportScanner.scan("import A // import B\n") == [declaration("A")])
    #expect(ImportScanner.scan("import A /* import B */\n") == [declaration("A")])
    #expect(ImportScanner.scan("import A.B /* c */ // d\n") == [declaration("A")])
    #expect(
      ImportScanner.scan("import A /* c\n import B */\nimport C\n") == [
        declaration("A"), declaration("C", line: 3),
      ])
  }

  @Test func indentationDoesNotMatter() {
    #expect(ImportScanner.scan("    import A\n") == [declaration("A", column: 12)])
    #expect(ImportScanner.scan("\timport A\n") == [declaration("A", column: 9)])
  }

  @Test func theColumnCountsBytes() {
    // `é` is two bytes in UTF-8.
    let source = "let name = \"\u{E9}\"; import A\n"
    #expect(ImportScanner.scan(source) == [declaration("A", column: 25)])
  }

  @Test func aModuleNameInBackticksIsRead() {
    #expect(ImportScanner.scan("import `A`\n") == [declaration("A", column: 9)])
  }

  // MARK: @_exported

  @Test func onlyTheDeclarationAfterTheAttributeIsExported() {
    let source = "@_exported import A\n@testable import B\nimport C\n"
    #expect(
      ImportScanner.scan(source).map(\.isExported) == [true, false, false])
  }

  @Test func theAttributeIsNotCarriedOverAnotherStatement() {
    #expect(ImportScanner.scan("@_exported\nlet x = 1\nimport A\n").map(\.isExported) == [false])
  }

  @Test func anExportedAttributeInACommentOrAStringIsNotRead() {
    #expect(ImportScanner.scan("// @_exported\nimport A\n").map(\.isExported) == [false])
    #expect(ImportScanner.scan("/* @_exported */ import A\n").map(\.isExported) == [false])
    #expect(ImportScanner.scan("let s = \"@_exported\"; import A\n").map(\.isExported) == [false])
  }

  // MARK: What is no declaration

  @Test func textInALineCommentIsNotRead() {
    #expect(modules("// import UIKit\n") == [])
    #expect(modules("/// import UIKit\n") == [])
    #expect(modules("let x = 1 // import UIKit\nlet y = 2\n") == [])
  }

  @Test func textInABlockCommentIsNotRead() {
    #expect(modules("/* import UIKit */\n") == [])
    #expect(modules("let x = 1 /* import UIKit */ + 2\n") == [])
  }

  @Test func textInANestedBlockCommentIsNotRead() {
    #expect(modules("/* a /* import UIKit */ import SwiftUI */\n") == [])
    #expect(modules("/* /* /* import A */ */ import B */ import C\n") == ["C"])
  }

  @Test func textInABlockCommentOverSeveralLinesIsNotRead() {
    #expect(modules("/*\nimport UIKit\n  import SwiftUI\n*/\n") == [])
    #expect(
      ImportScanner.scan("/*\n\n*/ import A\n") == [declaration("A", line: 3, column: 11)])
  }

  @Test func aLineCommentSignInsideABlockCommentDoesNotEndIt() {
    #expect(modules("/* // */ import A\n") == ["A"])
    #expect(modules("/* // \n import B */ import A\n") == ["A"])
  }

  @Test func textInAStringLiteralIsNotRead() {
    #expect(modules("let s = \"import UIKit\"\n") == [])
    #expect(modules("let s = \"say \\\"hi\\\" import UIKit\"\n") == [])
    #expect(modules("let s = \"\"\n") == [])
  }

  @Test func textInAStringWithInterpolationIsNotRead() {
    #expect(modules("let s = \"\\(a) import UIKit\"\n") == [])
    #expect(modules("let s = \"\\(\"import UIKit\") import SwiftUI\"\n") == [])
    #expect(modules("let s = \"\\(f(\"a)\")) import UIKit\"\n") == [])
  }

  @Test func textInAMultiLineStringLiteralIsNotRead() {
    #expect(modules("let s = \"\"\"\n  import UIKit\n  \"\"\"\n") == [])
    #expect(
      modules("let s = \"\"\"\n  a \"quote\" and \"\"\n  import UIKit\n  \"\"\"\nimport A\n") == [
        "A"
      ])
    #expect(modules("let s = \"\"\"\n  \\(\"\"\"\n  import UIKit\n  \"\"\")\n  \"\"\"\n") == [])
  }

  @Test func textInARawStringLiteralIsNotRead() {
    #expect(modules("let s = #\"import UIKit\"#\n") == [])
    #expect(modules("let s = #\"a \"quote\" import UIKit\"#\n") == [])
    #expect(modules("let s = ##\"\"\"\nimport UIKit\n\"\"\"##\nimport A\n") == ["A"])
    #expect(modules("let s = ##\"\"\"\n\"\"\"# import B\n\"\"\"##\n") == [])
    #expect(modules("let s = #\"\\#(\"import UIKit\") \"#\n") == [])
  }

  @Test func aRawStringIsNotEndedByAQuoteWithTooFewHashes() {
    #expect(modules("let s = ##\"a\"# import B\"##; import A\n") == ["A"])
  }

  @Test func aCommentSignInAStringDoesNotStartAComment() {
    #expect(modules("let u = \"http://x\"; import A\n") == ["A"])
    #expect(modules("let s = \"/*\"\nimport A\n") == ["A"])
  }

  @Test func aStringSignInACommentDoesNotStartAString() {
    #expect(modules("// \"\nimport A\n") == ["A"])
    #expect(modules("/* \"\"\" */\nimport A\n") == ["A"])
  }

  @Test func anUnterminatedStringEndsAtTheEndOfItsLine() {
    #expect(ImportScanner.scan("let r = \"oops\nimport A\n") == [declaration("A", line: 2)])
  }

  @Test func theWordImportAfterADotIsAName() {
    #expect(modules("let a = thing.import\n") == [])
    #expect(modules("let a = thing?.import UIKit\n") == [])
    #expect(modules("case .import:\n") == [])
  }

  @Test func theWordImportBeforeAColonIsAName() {
    #expect(modules("f(import: 1)\n") == [])
    #expect(modules("func f(import path: String) {}\n") == [])
    #expect(modules("let d = [import: 1]\n") == [])
  }

  @Test func theWordImportInBackticksIsAName() {
    #expect(modules("let `import` = 1\n") == [])
    #expect(modules("let a = thing.`import`\n") == [])
    #expect(modules("`import` UIKit\n") == [])
  }

  @Test func aNameThatContainsTheWordImportIsNoDeclaration() {
    #expect(modules("reimport A\n") == [])
    #expect(modules("important A\n") == [])
    #expect(modules("import_ A\n") == [])
  }

  @Test func aDeclarationAfterANameIsStillRead() {
    #expect(ImportScanner.scan("let a = thing.import\nimport A\n") == [declaration("A", line: 2)])
    #expect(ImportScanner.scan("f(import: 1)\nimport A\n") == [declaration("A", line: 2)])
  }

  @Test func aDeclarationWithoutAModuleIsNotRead() {
    #expect(modules("import\n") == [])
    #expect(modules("import 5\n") == [])
    #expect(modules("import;\n") == [])
  }

  @Test func aFileWithoutImportsHasNone() {
    #expect(ImportScanner.scan("") == [])
    #expect(modules("struct S {\n  var x = 1\n}\n") == [])
  }
}
