import Localization

/// The three lines of the About screen, made from the info dictionary of an app: the app target
/// hands in the dictionary of its bundle, a test hands in its own. The model reads
/// `CFBundleShortVersionString` and `CFBundleVersion`.
///
/// A built app always has both keys. When a key is missing, its value is not a string or the
/// string is empty, the line says `unknown` in place of the value: the model never crashes and
/// the screen still shows three lines.
public struct AboutModel: Equatable, Sendable {
  /// The first line: the name of the app.
  public let title: String
  /// The second line, for example `Version 0.1.0`.
  public let versionLine: String
  /// The third line, for example `Build 202612011530`.
  public let buildLine: String

  public init(infoDictionary: [String: Any]) {
    title = AboutStrings.title
    versionLine = AboutStrings.version(
      Self.text(infoDictionary["CFBundleShortVersionString"]) ?? AboutStrings.unknown)
    buildLine = AboutStrings.build(
      Self.text(infoDictionary["CFBundleVersion"]) ?? AboutStrings.unknown)
  }

  /// The value if it is a non-empty string, otherwise nothing.
  private static func text(_ value: Any?) -> String? {
    guard let string = value as? String, !string.isEmpty else {
      return nil
    }
    return string
  }
}
