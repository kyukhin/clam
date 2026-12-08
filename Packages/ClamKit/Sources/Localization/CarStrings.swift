import Foundation

/// The six texts of the car scene, the stub of stage 1. Every text is a key of
/// `Resources/Localizable.xcstrings`, English only: spec E-09, question 5 and "The car scene". The
/// spec of E-06 decides about any of these keys that still exist then. A key that the catalog
/// lacks comes back as the key itself, so the tests assert the English text of each one.
public enum CarStrings {
  /// The title of the list of books.
  public static var booksTitle: String {
    String(localized: "car.books.title", bundle: .module)
  }

  /// The text of the list from the connect of the scene to the answer of the source.
  public static var loading: String {
    String(localized: "car.loading", bundle: .module)
  }

  /// The text of the list when the source lists no book.
  public static var noBooks: String {
    String(localized: "car.nobooks", bundle: .module)
  }

  /// The text of the list when the source failed: `word` is the name of the error, for example
  /// `notFound`.
  public static func booksFailed(_ word: String) -> String {
    String(format: String(localized: "car.books.failed", bundle: .module), word)
  }

  /// The title of the alert when a book did not play: `word` is the name of the failure, for
  /// example `unplayable`.
  public static func playFailed(_ word: String) -> String {
    String(format: String(localized: "car.play.failed", bundle: .module), word)
  }

  /// The one action of the alert.
  public static var ok: String {
    String(localized: "car.alert.ok", bundle: .module)
  }
}
