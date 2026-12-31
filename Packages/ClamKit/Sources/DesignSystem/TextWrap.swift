import SwiftUI

/// A text broken into lines that fit a width, in the letters of a bitmap alphabet. A message and
/// the text of a confirmation use it: the screen gives one string and the piece breaks it.
///
/// A line is as many words as fit, and the break is at a space. A word that is wider than a line
/// by itself is broken between two letters. The width of a line is the width of its letters, from
/// the start of the first to the end of the last (`TextLayout.width`).
enum TextWrap {
  /// The lines of `text`, or nil when the alphabet of the skin for `font` is not a bitmap alphabet.
  @MainActor
  static func lines(_ text: String, font: AlphabetName, limit: Int, in skin: any Skin) -> [String]?
  {
    guard skin.textWidth("", font: font) != nil else { return nil }
    func fits(_ line: String) -> Bool { (skin.textWidth(line, font: font) ?? 0) <= limit }
    var lines: [String] = []
    var line = ""
    for word in text.split(separator: " ", omittingEmptySubsequences: true) {
      var rest = Substring(word)
      let joined = line.isEmpty ? String(rest) : line + " " + rest
      if fits(joined) {
        line = joined
        continue
      }
      if !line.isEmpty {
        lines.append(line)
        line = ""
      }
      // A word wider than a line: the most letters that fit, again and again.
      let broken = Self.broken(word: rest, limit: limit, font: font, in: skin)
      lines.append(contentsOf: broken.lines)
      rest = broken.rest
      line = String(rest)
    }
    if !line.isEmpty { lines.append(line) }
    return lines
  }

  /// The full lines of a word that does not fit a line and what is left of it, which fits. One
  /// layout of the whole word gives where each letter starts and ends. A longer start of a word is
  /// always wider, because the step of a letter is its width or more, so each line takes letters
  /// while they fit, with one letter at least. A break stands between two `Character` values, and
  /// the width of a line is the width of its letters (`TextLayout.width`).
  @MainActor
  private static func broken(
    word: Substring, limit: Int, font: AlphabetName, in skin: any Skin
  ) -> (lines: [String], rest: Substring) {
    guard let layout = TextLayout(String(word), font: font, in: skin) else { return ([], word) }
    let characters = Array(word)
    // `scalarEnds[n]` is the count of scalars in the first n characters.
    var scalarEnds = [0]
    scalarEnds.reserveCapacity(characters.count + 1)
    for character in characters {
      scalarEnds.append(scalarEnds[scalarEnds.count - 1] + character.unicodeScalars.count)
    }
    /// The width of the characters from `first` up to, not including, `end`.
    func width(_ first: Int, _ end: Int) -> Int {
      let last = layout.items[scalarEnds[end] - 1]
      return last.x + last.width - layout.items[scalarEnds[first]].x
    }
    var lines: [String] = []
    var first = 0
    while first < characters.count && width(first, characters.count) > limit {
      var end = first + 1
      while end < characters.count && width(first, end + 1) <= limit { end += 1 }
      lines.append(String(characters[first..<end]))
      first = end
    }
    return (lines, Substring(String(characters[first...])))
  }
}
