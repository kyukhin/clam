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
  /// The rows of the table of widths in "The windows and the pixel of the look".
  let phones: [PhoneRow]

  /// A row of the table of widths: a width of a screen, its screen pixels for a point, the pixels
  /// of the look that have each count of screen pixels, and the height of a row of a list.
  struct PhoneRow {
    let width: Int
    let scale: Int
    let pixel: Double
    /// `(count of pixels of the look, screen pixels of each)`, as "75 of 2, 200 of 3" gives them.
    let columns: [(count: Int, screen: Int)]
    /// The height of a row in screen pixels and in points, as "90: 45" gives them.
    let rowScreenPixels: Int
    let rowPoints: Double
  }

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
    self.phones = Self.phoneRows(in: text)
  }

  /// The rows of the table of widths. A row starts with the width of the screen in points.
  private static func phoneRows(in text: String) -> [PhoneRow] {
    var inside = false
    var rows: [PhoneRow] = []
    for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
      if line.hasPrefix("## ") {
        inside = line == "## The windows and the pixel of the look"
        continue
      }
      guard inside else { continue }
      let cells = line.split(separator: "|", omittingEmptySubsequences: false)
        .map { $0.trimmingCharacters(in: .whitespaces) }
      guard cells.count >= 8, let width = Int(cells[1]), let scale = Int(cells[3]),
        let pixel = Double(cells[4])
      else { continue }
      let columns = cells[5].split(separator: ",").compactMap { part -> (Int, Int)? in
        let numbers = part.split(separator: " of ").compactMap {
          Int($0.trimmingCharacters(in: .whitespaces))
        }
        return numbers.count == 2 ? (numbers[0], numbers[1]) : nil
      }
      let row = cells[6].split(separator: ":").compactMap {
        Double($0.trimmingCharacters(in: .whitespaces))
      }
      guard row.count == 2 else { continue }
      rows.append(
        PhoneRow(
          width: width, scale: scale, pixel: pixel, columns: columns,
          rowScreenPixels: Int(row[0]), rowPoints: row[1]))
    }
    return rows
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
