import Foundation

/// The texts of the kit gallery. Every text is a key of `Resources/Localizable.xcstrings`, English
/// only: the interface of `v0.1.0` is English only (spec E-05, "Decisions", 2026-12-12), which
/// replaces the translation rule of the developer's skill for these keys. A key that the catalog
/// lacks comes back as the key itself, so the tests assert the English text of each one.
///
/// The notes of a board are the texts that `docs/design/screens/kit.html` draws in the small lit
/// letters on the board; the gallery draws them in capital letters. A word is a text that a button
/// draws in the letters of the button, which can differ from its label: `REm` has the wide M.
public enum KitGalleryStrings {
  // MARK: Captions

  public static var captionPanel: String {
    String(localized: "kitgallery.caption.k1", bundle: .module)
  }
  public static var captionTitleBar: String {
    String(localized: "kitgallery.caption.k2", bundle: .module)
  }
  public static var captionButton: String {
    String(localized: "kitgallery.caption.k6", bundle: .module)
  }
  public static var captionLettersDisplay: String {
    String(localized: "kitgallery.caption.k12", bundle: .module)
  }
  public static var captionLettersList: String {
    String(localized: "kitgallery.caption.k13", bundle: .module)
  }
  public static var captionLettersTitle: String {
    String(localized: "kitgallery.caption.k14", bundle: .module)
  }

  // MARK: Notes of the boards

  public static var panelWindow: String {
    String(localized: "kitgallery.k1.window", bundle: .module)
  }
  public static var panelSunken: String {
    String(localized: "kitgallery.k1.sunken", bundle: .module)
  }
  public static var titleBarMain: String {
    String(localized: "kitgallery.k2.main", bundle: .module)
  }
  public static var titleBarList: String {
    String(localized: "kitgallery.k2.list", bundle: .module)
  }
  public static var buttonMainButtons: String {
    String(localized: "kitgallery.k6.mainButtons", bundle: .module)
  }
  public static var buttonWorking: String {
    String(localized: "kitgallery.k6.working", bundle: .module)
  }
  public static var buttonLamp: String { String(localized: "kitgallery.k6.lamp", bundle: .module) }
  public static var buttonUnderList: String {
    String(localized: "kitgallery.k6.underList", bundle: .module)
  }
  public static var buttonRemPressed: String {
    String(localized: "kitgallery.k6.remPressed", bundle: .module)
  }
  public static var buttonBackSort: String {
    String(localized: "kitgallery.k6.backSort", bundle: .module)
  }
  public static var buttonAction: String {
    String(localized: "kitgallery.k6.action", bundle: .module)
  }
  public static var buttonRemoves: String {
    String(localized: "kitgallery.k6.removes", bundle: .module)
  }
  public static var lettersLatin: String {
    String(localized: "kitgallery.letters.latin", bundle: .module)
  }
  public static var lettersRussian: String {
    String(localized: "kitgallery.letters.russian", bundle: .module)
  }
  public static var lettersGreek: String {
    String(localized: "kitgallery.letters.greek", bundle: .module)
  }

  // MARK: Headings of the title bars

  public static var headingMain: String {
    String(localized: "kitgallery.title.main", bundle: .module)
  }
  public static var headingList: String {
    String(localized: "kitgallery.title.list", bundle: .module)
  }

  // MARK: Labels and words of the buttons

  public static var play: String { String(localized: "kitgallery.button.play", bundle: .module) }
  public static var remove: String { String(localized: "kitgallery.button.rem", bundle: .module) }
  public static var removeWord: String {
    String(localized: "kitgallery.button.remWord", bundle: .module)
  }
  public static var back: String { String(localized: "kitgallery.button.back", bundle: .module) }
  public static var backWord: String {
    String(localized: "kitgallery.button.backWord", bundle: .module)
  }
  public static var sort: String { String(localized: "kitgallery.button.sort", bundle: .module) }
  public static var sortWord: String {
    String(localized: "kitgallery.button.sortWord", bundle: .module)
  }
  public static var tryAgain: String {
    String(localized: "kitgallery.button.tryAgain", bundle: .module)
  }
  public static var removesSomething: String {
    String(localized: "kitgallery.button.remove", bundle: .module)
  }
}
