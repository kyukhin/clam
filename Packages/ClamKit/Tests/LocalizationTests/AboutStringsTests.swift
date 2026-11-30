import Foundation
import Testing

@testable import Localization

/// A key that the catalog lacks comes back as the key, so each test asserts the English text.
@Suite struct AboutStringsTests {
  @Test func titleIsTheNameOfTheApp() {
    #expect(AboutStrings.title == "Clam")
  }

  @Test func versionPutsTheValueAfterTheWordVersion() {
    #expect(AboutStrings.version("0.1.0") == "Version 0.1.0")
  }

  @Test func versionKeepsTheValueAsItIs() {
    #expect(AboutStrings.version("%@ 100%") == "Version %@ 100%")
  }

  @Test func buildPutsTheValueAfterTheWordBuild() {
    #expect(AboutStrings.build("202612011530") == "Build 202612011530")
  }

  @Test func unknownIsAWord() {
    #expect(AboutStrings.unknown == "unknown")
  }

  @Test func theCatalogOffersEnglishOnly() {
    #expect(Bundle.module.localizations == ["en"])
    #expect(Bundle.module.developmentLocalization == "en")
  }
}
