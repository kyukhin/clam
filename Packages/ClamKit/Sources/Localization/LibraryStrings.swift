import Foundation

/// The texts of the list window: the texts of spec E-07, "Texts", and the VoiceOver words of
/// `docs/design/screens/library.html`, "Not in a picture: VoiceOver". Every text is a key of
/// `Resources/Localizable.xcstrings`, English only (spec E-07, "The screen"), each in letters of
/// Basic Latin. A count has the plural forms of English. A key that the catalog lacks comes back
/// as the key itself, so the tests assert the English text of each one.
///
/// The label of ADD and the words "not in the source" are not here: E-11 adds them.
public enum LibraryStrings {
  // MARK: - The black box

  /// The prompt of the search field.
  public static var searchPrompt: String {
    String(localized: "library.search.prompt", bundle: .module)
  }

  /// The line in the black box while REM is on.
  public static var removePrompt: String {
    String(localized: "library.remove.prompt", bundle: .module)
  }

  // MARK: - The messages

  /// L1: the library reads its books.
  public static var loadingBooks: String {
    String(localized: "library.books.loading", bundle: .module)
  }

  /// L19: the library has no book.
  public static var noBook: String {
    String(localized: "library.books.none", bundle: .module)
  }

  /// L4: the library cannot read its books. The reason comes after it.
  public static var booksFailed: String {
    String(localized: "library.books.failed", bundle: .module)
  }

  /// L6: no title has `text`, which stays as the user typed it.
  public static func noMatch(_ text: String) -> String {
    String(format: String(localized: "library.search.nomatch", bundle: .module), text)
  }

  /// L8: the library asks the source for the chapters.
  public static var loadingChapters: String {
    String(localized: "library.chapters.loading", bundle: .module)
  }

  /// L18: the source lists no audio for the book.
  public static var noChapter: String {
    String(localized: "library.chapters.none", bundle: .module)
  }

  /// L12: the source did not give the chapters. The reason comes after it.
  public static var chaptersFailed: String {
    String(localized: "library.chapters.failed", bundle: .module)
  }

  /// The action of L4 and L12.
  public static var tryAgain: String {
    String(localized: "library.tryagain", bundle: .module)
  }

  /// The reason of a failure with the error `network`.
  public static var reasonNetwork: String {
    String(localized: "library.reason.network", bundle: .module)
  }

  /// The reason of a failure with each other error.
  public static var reasonOther: String {
    String(localized: "library.reason.other", bundle: .module)
  }

  // MARK: - The confirmation

  /// The title of the confirmation of L7b.
  public static var confirmTitle: String {
    String(localized: "library.confirm.title", bundle: .module)
  }

  /// The text of the confirmation of L7b, with the title of the book.
  public static func confirmText(_ title: String) -> String {
    String(format: String(localized: "library.confirm.text", bundle: .module), title)
  }

  /// The action of the confirmation that changes nothing.
  public static var cancel: String {
    String(localized: "library.confirm.cancel", bundle: .module)
  }

  /// The action of the confirmation that removes the book.
  public static var remove: String {
    String(localized: "library.confirm.remove", bundle: .module)
  }

  // MARK: - The rows

  /// The second text of a book: `1 chapter`, `[n] chapters`.
  public static func chapterCount(_ count: Int) -> String {
    counted("library.book.chapters", count)
  }

  /// The end text of a book: `[n]%`.
  public static func percent(_ value: Int) -> String {
    String(format: String(localized: "library.book.percent", bundle: .module), value)
  }

  /// The number of a chapter row, as board K5 of `docs/design/screens/kit.html` draws it: `[n].`.
  public static func chapterNumber(_ number: Int) -> String {
    String(format: String(localized: "library.chapter.number", bundle: .module), number)
  }

  /// The end text of a chapter: minutes and seconds, with hours from one hour. Minutes have no
  /// zero before them: `5:03`, `21:07`, `1:05:03`, `12:00:00`. A count under 0 is 0. Digits and
  /// colons only, so the text has no key.
  public static func duration(seconds: Int) -> String {
    let (hours, minutes, rest) = parts(of: seconds)
    if hours > 0 {
      return "\(hours):\(twoDigits(minutes)):\(twoDigits(rest))"
    }
    return "\(minutes):\(twoDigits(rest))"
  }

  // MARK: - VoiceOver

  /// The heading of the list window on the level of the books.
  public static var booksHeading: String {
    String(localized: "library.voice.books", bundle: .module)
  }

  /// The heading of the list window on the level of the chapters.
  public static var chaptersHeading: String {
    String(localized: "library.voice.chapters", bundle: .module)
  }

  /// The label of the search field.
  public static var searchLabel: String {
    String(localized: "library.voice.search", bundle: .module)
  }

  /// The label of the clear control.
  public static var clearLabel: String {
    String(localized: "library.voice.clear", bundle: .module)
  }

  /// The label of the button REM.
  public static var removeBookLabel: String {
    String(localized: "library.voice.rem", bundle: .module)
  }

  /// The label of the button BACK.
  public static var backLabel: String {
    String(localized: "library.voice.back", bundle: .module)
  }

  /// The label of the switch SORT.
  public static var sortLabel: String {
    String(localized: "library.voice.sort", bundle: .module)
  }

  /// The action of a book row that brings the confirmation.
  public static var removeAction: String {
    String(localized: "library.voice.remove", bundle: .module)
  }

  /// The label of a book row: `[title], 80 chapters, 37 percent`. A book with no count of chapters
  /// has no count. The row of the book in the player adds `in the player`.
  public static func bookLabel(
    title: String, chapterCount count: Int?, percent: Int, inPlayer: Bool
  )
    -> String
  {
    var parts = [title]
    if let count {
      parts.append(chapterCount(count))
    }
    parts.append(
      String(format: String(localized: "library.voice.percent", bundle: .module), percent))
    if inPlayer {
      parts.append(inPlayerWords)
    }
    return parts.joined(separator: ", ")
  }

  /// The label of a chapter row: `3, [title], 42 minutes 10 seconds`. A chapter with no duration
  /// has no duration. The row of the chapter in the player adds `in the player`.
  public static func chapterLabel(number: Int, title: String, seconds: Int?, inPlayer: Bool)
    -> String
  {
    var parts = [String(number), title]
    if let seconds {
      parts.append(durationWords(seconds: seconds))
    }
    if inPlayer {
      parts.append(inPlayerWords)
    }
    return parts.joined(separator: ", ")
  }

  /// A duration in words, as the end text has it in digits: `42 minutes 10 seconds`, and
  /// `1 hour 5 minutes 3 seconds` from one hour. A count under 0 is 0.
  public static func durationWords(seconds: Int) -> String {
    let (hours, minutes, rest) = parts(of: seconds)
    var words: [String] = []
    if hours > 0 {
      words.append(counted("library.voice.hours", hours))
    }
    words.append(counted("library.voice.minutes", minutes))
    words.append(counted("library.voice.seconds", rest))
    return words.joined(separator: " ")
  }

  // MARK: - Helpers

  private static var inPlayerWords: String {
    String(localized: "library.voice.inplayer", bundle: .module)
  }

  /// The text of a key with the plural forms of English, for `count`. The digits have no group
  /// mark, as in each other text of the window, whatever the region of the phone.
  private static func counted(_ key: String, _ count: Int) -> String {
    String(
      format: Bundle.module.localizedString(forKey: key, value: nil, table: nil), locale: nil, count
    )
  }

  /// The hours, the minutes and the seconds of `seconds`, which is 0 when it is under 0.
  private static func parts(of seconds: Int) -> (Int, Int, Int) {
    let total = max(0, seconds)
    return (total / 3600, total % 3600 / 60, total % 60)
  }

  private static func twoDigits(_ value: Int) -> String {
    value < 10 ? "0\(value)" : "\(value)"
  }
}
