import Foundation

/// The tables of `docs/design/skin.md` that the tests of the retro skin read: the value of each
/// color and the names and sources of the pictures and the alphabets.
struct SkinDocument {
  struct Row {
    let name: String
    /// The cells after the name, without the backticks around the first.
    let cells: [String]

    var value: String { cells.first ?? "" }
  }

  let colors: [Row]
  let pictures: [Row]
  let alphabets: [Row]

  static func load(file: StaticString = #filePath) throws -> SkinDocument {
    let text = try String(
      contentsOf: Repository.url("docs/design/skin.md", file: file), encoding: .utf8)
    return SkinDocument(text: text)
  }

  init(text: String) {
    colors = Self.rows(of: "Colors", in: text)
    pictures = Self.rows(of: "Pictures", in: text)
    alphabets = Self.rows(of: "Alphabets", in: text)
  }

  private static func rows(of section: String, in text: String) -> [Row] {
    var inside = false
    var rows: [Row] = []
    for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
      if line.hasPrefix("## ") {
        inside = line == "## \(section)"
        continue
      }
      guard inside else { continue }
      let cells = line.split(separator: "|", omittingEmptySubsequences: false)
        .map { $0.trimmingCharacters(in: .whitespaces) }
      guard cells.count > 2, cells[1].hasPrefix("`"), cells[1].hasSuffix("`") else { continue }
      let name = String(cells[1].dropFirst().dropLast())
      let rest = cells.dropFirst(2).map {
        $0.trimmingCharacters(in: CharacterSet(charactersIn: "`"))
      }
      rows.append(Row(name: name, cells: Array(rest)))
    }
    return rows
  }
}
