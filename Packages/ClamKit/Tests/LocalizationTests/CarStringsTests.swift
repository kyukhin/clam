import Foundation
import Testing

@testable import Localization

/// The six texts of the car scene are English only (spec E-09, C6). A key that the catalog lacks
/// comes back as the key, so each test asserts the English text.
@Suite struct CarStringsTests {
  @Test func theListIsTitledBooks() {
    #expect(CarStrings.booksTitle == "Books")
  }

  @Test func theLoadingTextUsesTheEllipsisCharacter() {
    #expect(CarStrings.loading == "Loading\u{2026}")
    #expect(!CarStrings.loading.hasSuffix("..."))
  }

  @Test func theEmptyListSaysNoBooks() {
    #expect(CarStrings.noBooks == "No books")
  }

  @Test func theListFailurePutsTheWordAfterTheColon() {
    #expect(CarStrings.booksFailed("notFound") == "The books did not load: notFound")
  }

  @Test func thePlayFailurePutsTheWordAfterTheColon() {
    #expect(CarStrings.playFailed("unplayable") == "The book did not play: unplayable")
  }

  @Test func theFailureTextsKeepTheWordAsItIs() {
    #expect(CarStrings.booksFailed("%@ 100%") == "The books did not load: %@ 100%")
    #expect(CarStrings.playFailed("%@ 100%") == "The book did not play: %@ 100%")
  }

  @Test func theAlertActionSaysOK() {
    #expect(CarStrings.ok == "OK")
  }

  @Test func theCatalogStillOffersEnglishOnly() {
    #expect(Bundle.module.localizations == ["en"])
    #expect(Bundle.module.developmentLocalization == "en")
  }
}
