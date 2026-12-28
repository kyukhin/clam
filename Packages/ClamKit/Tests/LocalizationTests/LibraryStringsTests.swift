import Foundation
import Testing

@testable import Localization

/// The texts of the list window are those of spec E-07, "Texts", and the VoiceOver words of
/// `library.html`. Each is a key of the String Catalog with an English text and no other language,
/// in letters of Basic Latin (spec E-07, C8). A key that the catalog lacks comes back as the key,
/// so each test asserts the English text.
@Suite struct LibraryStringsTests {
  @Test func theTextsOfTheBooksAreThoseOfTheSpec() {
    #expect(LibraryStrings.searchPrompt == "Search")
    #expect(LibraryStrings.loadingBooks == "Loading the books...")
    #expect(LibraryStrings.noBook == "No book is here yet.")
    #expect(LibraryStrings.booksFailed == "Cannot read the list of books.")
    #expect(LibraryStrings.noMatch("zzz") == "No book has \"zzz\" in its title.")
    #expect(LibraryStrings.removePrompt == "Tap a book")
  }

  @Test func theConfirmationHasItsTitleItsTextAndItsTwoActions() {
    #expect(LibraryStrings.confirmTitle == "Remove the book?")
    #expect(
      LibraryStrings.confirmText("Treasure Island")
        == "Treasure Island leaves Clam. Nothing changes in the source.")
    #expect(LibraryStrings.cancel == "Cancel")
    #expect(LibraryStrings.remove == "Remove")
  }

  @Test func theTextsOfTheChaptersAreThoseOfTheSpec() {
    #expect(LibraryStrings.loadingChapters == "Loading the chapters...")
    #expect(LibraryStrings.noChapter == "This book has no chapter.")
    #expect(LibraryStrings.chaptersFailed == "Cannot read the chapters.")
  }

  @Test func theActionAndTheReasonsOfAFailureAreThoseOfTheSpec() {
    #expect(LibraryStrings.tryAgain == "Try again")
    #expect(LibraryStrings.reasonNetwork == "No network.")
    #expect(LibraryStrings.reasonOther == "The source did not answer.")
  }

  /// A text that the user typed, or a title, stays as it is: a sign of a format in it is no format.
  @Test func aTextOfTheUserOrATitleStaysAsItIs() {
    #expect(LibraryStrings.noMatch("%@ 100% %d") == "No book has \"%@ 100% %d\" in its title.")
    #expect(
      LibraryStrings.confirmText("%@ 50%")
        == "%@ 50% leaves Clam. Nothing changes in the source.")
    #expect(LibraryStrings.noMatch("  sea ") == "No book has \"  sea \" in its title.")
  }

  @Test func theCountOfChaptersHasTheTwoFormsOfEnglish() {
    #expect(LibraryStrings.chapterCount(1) == "1 chapter")
    #expect(LibraryStrings.chapterCount(0) == "0 chapters")
    #expect(LibraryStrings.chapterCount(2) == "2 chapters")
    #expect(LibraryStrings.chapterCount(80) == "80 chapters")
    #expect(LibraryStrings.chapterCount(135) == "135 chapters")
    #expect(LibraryStrings.chapterCount(1_001) == "1001 chapters")
  }

  @Test func theEndTextOfABookIsTheWholePercent() {
    #expect(LibraryStrings.percent(0) == "0%")
    #expect(LibraryStrings.percent(37) == "37%")
    #expect(LibraryStrings.percent(100) == "100%")
  }

  @Test func theNumberOfAChapterRowHasADot() {
    #expect(LibraryStrings.chapterNumber(1) == "1.")
    #expect(LibraryStrings.chapterNumber(135) == "135.")
  }

  /// Minutes have no zero before them, and hours come from one hour.
  @Test(arguments: [
    (0, "0:00"), (59, "0:59"), (303, "5:03"), (1_267, "21:07"), (3_599, "59:59"),
    (3_600, "1:00:00"), (3_903, "1:05:03"), (43_200, "12:00:00"), (360_000, "100:00:00"),
    (-5, "0:00"),
  ])
  func theDurationIsMinutesAndSecondsWithHoursFromOneHour(seconds: Int, text: String) {
    #expect(LibraryStrings.duration(seconds: seconds) == text)
  }

  @Test func theLabelsOfTheControlsAreTheWordsOfThePage() {
    #expect(LibraryStrings.booksHeading == "Books")
    #expect(LibraryStrings.chaptersHeading == "Chapters")
    #expect(LibraryStrings.searchLabel == "Search")
    #expect(LibraryStrings.clearLabel == "Clear the text")
    #expect(LibraryStrings.removeBookLabel == "Remove a book")
    #expect(LibraryStrings.backLabel == "Back to the books")
    #expect(LibraryStrings.sortLabel == "Order by file name")
    #expect(LibraryStrings.removeAction == "Remove")
  }

  @Test func theLabelOfABookRowHasItsTitleItsCountAndItsPercent() {
    #expect(
      LibraryStrings.bookLabel(
        title: "Treasure Island", chapterCount: 80, percent: 37, inPlayer: false)
        == "Treasure Island, 80 chapters, 37 percent")
    #expect(
      LibraryStrings.bookLabel(title: "Twelve hours", chapterCount: 1, percent: 0, inPlayer: true)
        == "Twelve hours, 1 chapter, 0 percent, in the player")
    #expect(
      LibraryStrings.bookLabel(title: "No count", chapterCount: nil, percent: 1, inPlayer: false)
        == "No count, 1 percent")
  }

  @Test func theLabelOfAChapterRowHasItsNumberItsTitleAndItsDurationInWords() {
    #expect(
      LibraryStrings.chapterLabel(
        number: 3, title: "A Shifting Reef", seconds: 2_530, inPlayer: false)
        == "3, A Shifting Reef, 42 minutes 10 seconds")
    #expect(
      LibraryStrings.chapterLabel(number: 1, title: "Twelve hours", seconds: 43_200, inPlayer: true)
        == "1, Twelve hours, 12 hours 0 minutes 0 seconds, in the player")
    #expect(
      LibraryStrings.chapterLabel(number: 2, title: "No length", seconds: nil, inPlayer: false)
        == "2, No length")
  }

  @Test func aDurationInWordsHasTheFormsOfEnglish() {
    #expect(LibraryStrings.durationWords(seconds: 61) == "1 minute 1 second")
    #expect(LibraryStrings.durationWords(seconds: 3_661) == "1 hour 1 minute 1 second")
    #expect(LibraryStrings.durationWords(seconds: 7_322) == "2 hours 2 minutes 2 seconds")
    #expect(LibraryStrings.durationWords(seconds: 0) == "0 minutes 0 seconds")
  }

  // MARK: The catalog

  /// The keys of the list window: each has an English text and no other language, and a count has
  /// the two plural forms of English.
  @Test func eachKeyOfTheListWindowHasAnEnglishTextAndNoOtherLanguage() throws {
    let texts = try StringCatalogFile.englishTexts().filter { $0.key.hasPrefix("library.") }
    #expect(texts.count == 32)
    for (key, forms) in texts {
      for text in forms {
        #expect(!text.isEmpty, "\(key)")
        #expect(text != key, "\(key)")
      }
    }
    let plurals = try StringCatalogFile.pluralForms().filter { $0.key.hasPrefix("library.") }
    #expect(
      plurals == [
        "library.book.chapters": ["one": "%lld chapter", "other": "%lld chapters"],
        "library.voice.hours": ["one": "%lld hour", "other": "%lld hours"],
        "library.voice.minutes": ["one": "%lld minute", "other": "%lld minutes"],
        "library.voice.seconds": ["one": "%lld second", "other": "%lld seconds"],
      ])
  }

  /// Each character of each text of the list window is in Basic Latin, U+0020 to U+007E: the dots
  /// of `Loading the books...` too.
  @Test func eachTextOfTheListWindowIsInBasicLatin() throws {
    let texts = try StringCatalogFile.englishTexts().filter { $0.key.hasPrefix("library.") }
    for (key, forms) in texts {
      for text in forms {
        #expect(
          text.unicodeScalars.allSatisfy { (0x20...0x7E).contains($0.value) },
          "\(key): \(text)")
      }
    }
  }

  @Test func theCatalogStillOffersEnglishOnly() {
    #expect(Bundle.module.localizations == ["en"])
    #expect(Bundle.module.developmentLocalization == "en")
  }
}
