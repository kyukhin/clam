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
  public static var captionTextField: String {
    String(localized: "kitgallery.caption.k8", bundle: .module)
  }
  public static var captionMessage: String {
    String(localized: "kitgallery.caption.k9", bundle: .module)
  }
  public static var captionConfirmation: String {
    String(localized: "kitgallery.caption.k10", bundle: .module)
  }
  public static var captionProgressMark: String {
    String(localized: "kitgallery.caption.k11", bundle: .module)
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

  public static var captionTaskWindow: String {
    String(localized: "kitgallery.caption.k17", bundle: .module)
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
  public static var fieldEmpty: String {
    String(localized: "kitgallery.k8.empty", bundle: .module)
  }
  public static var fieldWithText: String {
    String(localized: "kitgallery.k8.withText", bundle: .module)
  }
  public static var fieldKeyboardEmpty: String {
    String(localized: "kitgallery.k8.keyboardEmpty", bundle: .module)
  }
  public static var fieldKeyboardText: String {
    String(localized: "kitgallery.k8.keyboardText", bundle: .module)
  }
  public static var messageTextOnly: String {
    String(localized: "kitgallery.k9.textOnly", bundle: .module)
  }
  public static var messageWithAction: String {
    String(localized: "kitgallery.k9.withAction", bundle: .module)
  }
  public static var messageBusy: String {
    String(localized: "kitgallery.k9.busy", bundle: .module)
  }
  public static var progressZero: String {
    String(localized: "kitgallery.k11.zero", bundle: .module)
  }
  public static var progressPartial: String {
    String(localized: "kitgallery.k11.partial", bundle: .module)
  }
  public static var progressFull: String {
    String(localized: "kitgallery.k11.full", bundle: .module)
  }
  public static var taskTops: String {
    String(localized: "kitgallery.k17.tops", bundle: .module)
  }
  public static var taskWrong: String {
    String(localized: "kitgallery.k17.wrong", bundle: .module)
  }
  public static var taskFields: String {
    String(localized: "kitgallery.k17.fields", bundle: .module)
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

  // MARK: Texts of the pieces on the boards K8 to K11 and K17

  /// A text that a user types, a label, a prompt and a sample of each piece. A label and a button
  /// text can be the same words. A confirmation title is written in capital letters, as the page
  /// draws it: a piece writes a title as the screen gives it.
  public static var fieldPrompt: String {
    String(localized: "kitgallery.field.prompt", bundle: .module)
  }
  public static var fieldSearchLabel: String {
    String(localized: "kitgallery.field.searchLabel", bundle: .module)
  }
  public static var fieldClear: String {
    String(localized: "kitgallery.field.clear", bundle: .module)
  }
  public static var fieldSample: String {
    String(localized: "kitgallery.field.sample", bundle: .module)
  }
  public static var fieldCode: String {
    String(localized: "kitgallery.field.code", bundle: .module)
  }
  public static var fieldCodeSample: String {
    String(localized: "kitgallery.field.codeSample", bundle: .module)
  }
  public static var fieldPassword: String {
    String(localized: "kitgallery.field.password", bundle: .module)
  }
  public static var fieldHiddenSample: String {
    String(localized: "kitgallery.field.hiddenSample", bundle: .module)
  }
  public static var fieldLink: String {
    String(localized: "kitgallery.field.link", bundle: .module)
  }
  public static var fieldLinkSample: String {
    String(localized: "kitgallery.field.linkSample", bundle: .module)
  }
  public static var messageNoBook: String {
    String(localized: "kitgallery.message.noBook", bundle: .module)
  }
  public static var messageIntro: String {
    String(localized: "kitgallery.message.intro", bundle: .module)
  }
  public static var messageAddBook: String {
    String(localized: "kitgallery.message.addBook", bundle: .module)
  }
  public static var messageLoading: String {
    String(localized: "kitgallery.message.loading", bundle: .module)
  }
  public static var confirmRemoveTitle: String {
    String(localized: "kitgallery.confirm.removeTitle", bundle: .module)
  }
  public static var confirmRemoveText: String {
    String(localized: "kitgallery.confirm.removeText", bundle: .module)
  }
  public static var confirmSampleTitle: String {
    String(localized: "kitgallery.confirm.sampleTitle", bundle: .module)
  }
  public static var confirmSampleText: String {
    String(localized: "kitgallery.confirm.sampleText", bundle: .module)
  }
  public static var cancel: String {
    String(localized: "kitgallery.button.cancel", bundle: .module)
  }
  public static var no: String {
    String(localized: "kitgallery.button.no", bundle: .module)
  }
  public static var yes: String {
    String(localized: "kitgallery.button.yes", bundle: .module)
  }
  public static var next: String {
    String(localized: "kitgallery.button.next", bundle: .module)
  }
  public static var close: String {
    String(localized: "kitgallery.button.close", bundle: .module)
  }
  public static var taskSignIn: String {
    String(localized: "kitgallery.task.signIn", bundle: .module)
  }
  public static var taskAddBook: String {
    String(localized: "kitgallery.task.addBook", bundle: .module)
  }
  public static var taskAbout: String {
    String(localized: "kitgallery.task.about", bundle: .module)
  }
  public static var taskLineSent: String {
    String(localized: "kitgallery.task.lineSent", bundle: .module)
  }
  public static var taskLineType: String {
    String(localized: "kitgallery.task.lineType", bundle: .module)
  }
  public static var taskLineWrong: String {
    String(localized: "kitgallery.task.lineWrong", bundle: .module)
  }
}
