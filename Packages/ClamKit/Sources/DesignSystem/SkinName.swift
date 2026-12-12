/// A closed list of the names of one kind of value. Each name is a case, in camel case, and
/// `skinName` gives it as `docs/design/skin.md` writes it: `displayText` is `display-text`.
public protocol SkinName: CaseIterable, Hashable, Sendable {}

extension SkinName {
  /// The name as `skin.md` writes it, in lower case with hyphens. A capital letter and the start of a
  /// number begin a new word: `mainNumber1` is `main-number-1`.
  public var skinName: String {
    var name = ""
    var previousIsDigit = false
    for character in String(describing: self) {
      let isDigit = character.isNumber
      if character.isUppercase || (isDigit && !previousIsDigit) {
        name.append("-")
      }
      name.append(contentsOf: character.lowercased())
      previousIsDigit = isDigit
    }
    return name
  }
}
