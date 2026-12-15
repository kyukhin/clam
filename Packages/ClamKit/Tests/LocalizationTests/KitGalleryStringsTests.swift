import Foundation
import Testing

@testable import Localization

/// The texts of the kit gallery are English only, and no text of the interface has a letter outside
/// Basic Latin (spec E-05, C5 and C12). A key that the catalog lacks comes back as the key, so each
/// test asserts the English text.
@Suite struct KitGalleryStringsTests {
  @Test func theCaptionsAreTheCaptionsOfThePage() {
    #expect(KitGalleryStrings.captionPanel == "K1. Panel")
    #expect(KitGalleryStrings.captionTitleBar == "K2. Title bar")
    #expect(KitGalleryStrings.captionButton == "K6. Button")
    #expect(KitGalleryStrings.captionLettersDisplay == "K12. Letters: the small lit alphabet")
    #expect(KitGalleryStrings.captionLettersList == "K13. Letters: the alphabet of a list")
    #expect(KitGalleryStrings.captionLettersTitle == "K14. Letters: the alphabet of a title")
    #expect(KitGalleryStrings.captionTextField == "K8. Text field")
    #expect(KitGalleryStrings.captionMessage == "K9. Message")
    #expect(KitGalleryStrings.captionConfirmation == "K10. Confirmation")
    #expect(KitGalleryStrings.captionProgressMark == "K11. Progress mark")
    #expect(KitGalleryStrings.captionTaskWindow == "K17. Task window")
  }

  @Test func theNotesOfTheBoardsAreThoseOfThePage() {
    #expect(KitGalleryStrings.panelWindow == "A window of the study with no content")
    #expect(KitGalleryStrings.panelSunken == "The sunken panel of that window")
    #expect(KitGalleryStrings.titleBarMain == "The main window")
    #expect(KitGalleryStrings.titleBarList == "The list window")
    #expect(
      KitGalleryStrings.buttonMainButtons
        == "The buttons of the main window, as the study draws them")
    #expect(
      KitGalleryStrings.buttonWorking == "A working button: plain, under the finger, disabled")
    #expect(KitGalleryStrings.buttonRemoves == "An action that removes something")
    #expect(KitGalleryStrings.lettersLatin == "Latin")
    #expect(KitGalleryStrings.lettersRussian == "Russian")
    #expect(KitGalleryStrings.lettersGreek == "Greek")
  }

  @Test func theButtonsHaveALabelAndAWordInTheLettersOfTheButton() {
    #expect(KitGalleryStrings.play == "Play")
    #expect(KitGalleryStrings.remove == "Remove books")
    #expect(KitGalleryStrings.removeWord == "REm")
    #expect(KitGalleryStrings.back == "Back")
    #expect(KitGalleryStrings.backWord == "BACK")
    #expect(KitGalleryStrings.sort == "Sort")
    #expect(KitGalleryStrings.sortWord == "SORT")
    #expect(KitGalleryStrings.tryAgain == "Try again")
    #expect(KitGalleryStrings.removesSomething == "Remove")
    #expect(KitGalleryStrings.headingMain == "Clam")
    #expect(KitGalleryStrings.headingList == "Playlist")
  }

  @Test func theNotesOfTheNewBoardsAreThoseOfThePage() {
    #expect(KitGalleryStrings.fieldEmpty == "Empty")
    #expect(KitGalleryStrings.fieldWithText == "With a text")
    #expect(KitGalleryStrings.fieldKeyboardEmpty == "With the keyboard, empty")
    #expect(KitGalleryStrings.fieldKeyboardText == "With the keyboard and a text")
    #expect(KitGalleryStrings.messageTextOnly == "The text only")
    #expect(KitGalleryStrings.messageWithAction == "With an action")
    #expect(KitGalleryStrings.messageBusy == "Busy")
    #expect(KitGalleryStrings.progressZero == "0 percent")
    #expect(KitGalleryStrings.progressPartial == "37 percent")
    #expect(KitGalleryStrings.progressFull == "100 percent")
    #expect(KitGalleryStrings.taskTops == "The tops of the three task windows")
    #expect(KitGalleryStrings.taskWrong == "A task window, with a line that says what is wrong")
    #expect(
      KitGalleryStrings.taskFields == "The field: empty, a text, hidden letters, no keyboard")
  }

  @Test func theFieldsHaveTheirLabelsTheirPromptsAndTheirSamples() {
    #expect(KitGalleryStrings.fieldPrompt == "Search")
    #expect(KitGalleryStrings.fieldSearchLabel == "Search")
    #expect(KitGalleryStrings.fieldClear == "Clear the text")
    #expect(KitGalleryStrings.fieldSample == "sea")
    #expect(KitGalleryStrings.fieldCode == "Code")
    #expect(KitGalleryStrings.fieldCodeSample == "12345")
    #expect(KitGalleryStrings.fieldPassword == "Password")
    #expect(KitGalleryStrings.fieldHiddenSample.count == 8)
    #expect(KitGalleryStrings.fieldLink == "Link")
    #expect(KitGalleryStrings.fieldLinkSample == "https://t.me/+AbCdEf123456")
  }

  @Test func theMessagesTheConfirmationsAndTheTaskWindowHaveTheTextsOfThePage() {
    #expect(KitGalleryStrings.messageNoBook == "No book has \"zzz\" in its title.")
    #expect(
      KitGalleryStrings.messageIntro
        == "Clam plays the audiobooks that you keep in a storage of your own. No book is here "
        + "yet. Add a book by its link.")
    #expect(KitGalleryStrings.messageAddBook == "Add a book")
    #expect(KitGalleryStrings.messageLoading == "Loading the books...")
    #expect(KitGalleryStrings.confirmRemoveTitle == "REMOVE THE BOOK?")
    #expect(
      KitGalleryStrings.confirmRemoveText
        == "Robert Louis Stevenson - Treasure Island leaves Clam. Nothing changes in the source.")
    #expect(KitGalleryStrings.confirmSampleTitle == "A TITLE")
    #expect(
      KitGalleryStrings.confirmSampleText
        == "The text of a confirmation, of one sentence or more.")
    #expect(KitGalleryStrings.cancel == "Cancel")
    #expect(KitGalleryStrings.no == "No")
    #expect(KitGalleryStrings.yes == "Yes")
    #expect(KitGalleryStrings.next == "Next")
    #expect(KitGalleryStrings.close == "Close")
    #expect(KitGalleryStrings.taskSignIn == "Sign in")
    #expect(KitGalleryStrings.taskAddBook == "Add a book")
    #expect(KitGalleryStrings.taskAbout == "About")
    #expect(KitGalleryStrings.taskLineSent == "Telegram sent a code to your Telegram app.")
    #expect(KitGalleryStrings.taskLineType == "Type the code.")
    #expect(KitGalleryStrings.taskLineWrong == "The code is wrong. Type it again.")
  }

  // MARK: The whole catalog

  /// The String Catalog of the module, read from the source tree: the build compiles it into other
  /// files.
  private func catalog(file: StaticString = #filePath) throws -> [String: Any] {
    let tests = URL(fileURLWithPath: "\(file)").deletingLastPathComponent()
    let url = tests.deletingLastPathComponent().deletingLastPathComponent()
      .appendingPathComponent("Sources/Localization/Resources/Localizable.xcstrings")
    let json = try JSONSerialization.jsonObject(with: Data(contentsOf: url))
    return try #require(json as? [String: Any])
  }

  /// The English text of each key of the catalog.
  private func englishTexts() throws -> [String: String] {
    let strings = try #require(try catalog()["strings"] as? [String: [String: Any]])
    var texts: [String: String] = [:]
    for (key, entry) in strings {
      let localizations = try #require(entry["localizations"] as? [String: [String: Any]])
      #expect(Set(localizations.keys) == ["en"], "\(key) has a language other than English")
      let unit = try #require(localizations["en"]?["stringUnit"] as? [String: Any])
      texts[key] = try #require(unit["value"] as? String)
    }
    return texts
  }

  @Test func eachKeyOfTheGalleryHasAnEnglishTextAndNoOtherLanguage() throws {
    let texts = try englishTexts()
    let gallery = texts.filter { $0.key.hasPrefix("kitgallery.") }
    #expect(gallery.count == 79)
    for (key, text) in gallery {
      #expect(!text.isEmpty, "\(key)")
      #expect(text != key, "\(key)")
    }
  }

  @Test func noTextOfTheInterfaceHasALetterOutsideBasicLatin() throws {
    for (key, text) in try englishTexts() {
      for scalar in text.unicodeScalars where scalar.properties.isAlphabetic {
        #expect(scalar.isASCII, "\(key) has the letter U+\(String(scalar.value, radix: 16))")
      }
    }
  }
}
