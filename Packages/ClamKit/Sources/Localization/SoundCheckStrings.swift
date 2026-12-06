import Foundation

/// The five texts of the sound check, the stub of stage 1. Every text is a key of
/// `Resources/Localizable.xcstrings`, English only: spec E-02, "Decisions" (2026-11-29) and open
/// question 3. The spec of E-06 decides about any of these keys that still exist then. A key that
/// the catalog lacks comes back as the key itself, so the tests assert the English text of each
/// one.
public enum SoundCheckStrings {
  /// The button in idle and in failed.
  public static var play: String {
    String(localized: "soundcheck.play", bundle: .module)
  }

  /// The button while the sound plays.
  public static var stop: String {
    String(localized: "soundcheck.stop", bundle: .module)
  }

  /// The line from the tap to the first sound.
  public static var loading: String {
    String(localized: "soundcheck.loading", bundle: .module)
  }

  /// The line while the sound plays.
  public static var playing: String {
    String(localized: "soundcheck.playing", bundle: .module)
  }

  /// The line of a failure: `word` is the name of the failure, for example `notFound`.
  public static func failed(_ word: String) -> String {
    String(format: String(localized: "soundcheck.failed", bundle: .module), word)
  }
}
