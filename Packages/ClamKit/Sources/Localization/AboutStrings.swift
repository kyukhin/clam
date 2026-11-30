import Foundation

/// The texts of the About screen. Every text is a key of `Resources/Localizable.xcstrings`; the
/// catalog holds English only until E-06 adds the other languages. A key that the catalog lacks
/// comes back as the key itself, so the tests assert the English text of each one.
public enum AboutStrings {
  /// The name of the app, the first line of the screen.
  public static var title: String {
    String(localized: "about.title", bundle: .module)
  }

  /// The second line: the version of the app, for example `Version 0.1.0`.
  public static func version(_ version: String) -> String {
    String(format: String(localized: "about.version", bundle: .module), version)
  }

  /// The third line: the build number, for example `Build 202612011530`.
  public static func build(_ build: String) -> String {
    String(format: String(localized: "about.build", bundle: .module), build)
  }

  /// What stands in place of a version or a build number that the app does not have.
  public static var unknown: String {
    String(localized: "about.unknown", bundle: .module)
  }
}
