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
      while !fits(String(rest)) {
        var count = rest.count - 1
        while count > 1 && !fits(String(rest.prefix(count))) { count -= 1 }
        lines.append(String(rest.prefix(max(count, 1))))
        rest = rest.dropFirst(max(count, 1))
      }
      line = String(rest)
    }
    if !line.isEmpty { lines.append(line) }
    return lines
  }
}
