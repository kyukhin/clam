import Foundation

/// The tables of `docs/design/skin.md`, read as the document is written, so that a test compares
/// the contract with the file and not with a copy of its values.
struct SkinDocument {
  struct Row {
    let name: String
    let value: String
    /// The cell after the value, if the table has one: the rows of an alphabet.
    let next: String
  }

  let colors: [Row]
  let alphabets: [Row]
  let numbers: [Row]
  let pictures: [Row]
  /// The rows of "Places" whose value is a group of two to four numbers.
  let places: [Row]

  /// Reads the file from the repository that holds this source file.
  static func load(file: StaticString = #filePath) throws -> SkinDocument {
    var url = URL(fileURLWithPath: "\(file)")
    for _ in 0..<5 { url.deleteLastPathComponent() }
    url.append(path: "docs/design/skin.md")
    return SkinDocument(text: try String(contentsOf: url, encoding: .utf8))
  }

  init(text: String) {
    let colors = Self.rows(of: "Colors", in: text)
    let alphabets = Self.rows(of: "Alphabets", in: text)
    var numbers = Self.rows(of: "Numbers", in: text)
    let pictures = Self.rows(of: "Pictures", in: text)
    var places: [Row] = []
    for row in Self.rows(of: "Places", in: text) {
      if !row.value.isEmpty, row.value.allSatisfy(\.isWholeNumber) {
        numbers.append(row)
      } else {
        places.append(row)
      }
    }
    self.colors = colors
    self.alphabets = alphabets
    self.numbers = numbers
    self.pictures = pictures
    self.places = places
  }

  /// The rows of every table of a section: the name in backticks and the value of the next cell.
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
      let value = cells[2].trimmingCharacters(in: CharacterSet(charactersIn: "`"))
      rows.append(Row(name: name, value: value, next: cells.count > 3 ? cells[3] : ""))
    }
    return rows
  }
}
