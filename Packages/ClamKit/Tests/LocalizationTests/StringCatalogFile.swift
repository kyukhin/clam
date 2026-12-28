import Foundation
import Testing

/// The String Catalog of the module, read from the source tree: the build compiles it into other
/// files. The tests of the texts share it.
enum StringCatalogFile {
  /// The English texts of each key of the catalog: one text for a plain key, and one for each
  /// plural form of a key with plural forms. A key with a language other than English is a failure
  /// of the test that reads it.
  static func englishTexts(file: StaticString = #filePath) throws -> [String: [String]] {
    let strings = try #require(try catalog(file: file)["strings"] as? [String: [String: Any]])
    var texts: [String: [String]] = [:]
    for (key, entry) in strings {
      let localizations = try #require(entry["localizations"] as? [String: [String: Any]])
      #expect(Set(localizations.keys) == ["en"], "\(key) has a language other than English")
      let english = try #require(localizations["en"])
      texts[key] = try units(of: english, key: key)
    }
    return texts
  }

  /// The plural forms of each key that has them, by the name of the form.
  static func pluralForms(file: StaticString = #filePath) throws -> [String: [String: String]] {
    let strings = try #require(try catalog(file: file)["strings"] as? [String: [String: Any]])
    var forms: [String: [String: String]] = [:]
    for (key, entry) in strings {
      let localizations = entry["localizations"] as? [String: [String: Any]]
      let variations = localizations?["en"]?["variations"] as? [String: Any]
      guard let plural = variations?["plural"] as? [String: [String: Any]] else {
        continue
      }
      forms[key] = try plural.mapValues { try text(of: $0, key: key) }
    }
    return forms
  }

  private static func catalog(file: StaticString) throws -> [String: Any] {
    let tests = URL(fileURLWithPath: "\(file)").deletingLastPathComponent()
    let url = tests.deletingLastPathComponent().deletingLastPathComponent()
      .appendingPathComponent("Sources/Localization/Resources/Localizable.xcstrings")
    let json = try JSONSerialization.jsonObject(with: Data(contentsOf: url))
    return try #require(json as? [String: Any])
  }

  /// The texts of one localization: its string unit, or the unit of each plural form.
  private static func units(of localization: [String: Any], key: String) throws -> [String] {
    if localization["stringUnit"] != nil {
      return [try text(of: localization, key: key)]
    }
    let variations = try #require(
      localization["variations"] as? [String: Any], "\(key) has no text")
    let plural = try #require(
      variations["plural"] as? [String: [String: Any]], "\(key) has a variation other than plural")
    return try plural.keys.sorted().map { try text(of: plural[$0] ?? [:], key: key) }
  }

  private static func text(of holder: [String: Any], key: String) throws -> String {
    let unit = try #require(holder["stringUnit"] as? [String: Any], "\(key) has no string unit")
    return try #require(unit["value"] as? String, "\(key) has no value")
  }
}
