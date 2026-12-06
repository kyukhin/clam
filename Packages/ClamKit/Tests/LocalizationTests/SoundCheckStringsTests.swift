import Foundation
import Testing

@testable import Localization

/// The five texts of the sound check are English only (spec E-02, C14). A key that the catalog
/// lacks comes back as the key, so each test asserts the English text.
@Suite struct SoundCheckStringsTests {
  @Test func theButtonSaysPlayTestSound() {
    #expect(SoundCheckStrings.play == "Play test sound")
  }

  @Test func theButtonSaysStopWhileItPlays() {
    #expect(SoundCheckStrings.stop == "Stop")
  }

  @Test func theLineSaysLoadingWithTheEllipsisCharacter() {
    #expect(SoundCheckStrings.loading == "Loading\u{2026}")
    #expect(!SoundCheckStrings.loading.hasSuffix("..."))
  }

  @Test func theLineSaysPlaying() {
    #expect(SoundCheckStrings.playing == "Playing")
  }

  @Test func theFailureLinePutsTheWordAfterTheColon() {
    #expect(SoundCheckStrings.failed("notFound") == "The test sound did not play: notFound")
  }

  @Test func theFailureLineKeepsTheWordAsItIs() {
    #expect(SoundCheckStrings.failed("%@ 100%") == "The test sound did not play: %@ 100%")
  }

  @Test func theCatalogStillOffersEnglishOnly() {
    #expect(Bundle.module.localizations == ["en"])
    #expect(Bundle.module.developmentLocalization == "en")
  }
}
