import Foundation

/// How the library compares the texts of the storage: titles and file names. It always uses one
/// fixed locale and never the locale of the phone, so the order and the search are the same on
/// every phone (spec E-07, "Search" and "By file name").
enum Collation {
  /// The fixed locale of every comparison.
  static let locale = Locale(identifier: "en_US_POSIX")

  /// The order of two names for "By file name": a number compares by its value, so `2.mp3` is
  /// before `10.mp3`, and a capital letter is the same as its small letter.
  static func compareNames(_ first: String, _ second: String) -> ComparisonResult {
    first.compare(second, options: [.numeric, .caseInsensitive], range: nil, locale: locale)
  }

  /// `text` with no difference between a capital and a small letter, and no accent mark, for the
  /// search.
  static func searchForm(of text: String) -> String {
    text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: locale)
  }
}
