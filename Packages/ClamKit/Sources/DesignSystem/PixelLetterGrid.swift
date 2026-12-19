import SwiftUI

/// Letters on a grid: the letter number `i` of the list has its box at the column `i % columns` and
/// the line `i / columns`, `cell` pixels wide for a column and `lineStep` pixels high for a line.
/// The boards of the letters in the kit gallery are made of three of them. A letter that the
/// alphabet lacks comes from the system font.
///
/// The piece draws and does not speak. A skin that gives the alphabet as a font of the system gets
/// the text of each line in that font.
public struct PixelLetterGrid: View {
  private let letters: [Unicode.Scalar]
  private let font: AlphabetName
  private let color: ColorName
  private let columns: Int
  private let cell: Int
  private let lineStep: Int

  @Environment(\.skin) private var skin
  @Environment(\.pixelGrid) private var grid

  public init(
    _ letters: [Unicode.Scalar], font: AlphabetName, color: ColorName, columns: Int, cell: Int,
    lineStep: Int
  ) {
    self.letters = letters
    self.font = font
    self.color = color
    self.columns = columns
    self.cell = cell
    self.lineStep = lineStep
  }

  private var lineCount: Int { (letters.count + columns - 1) / columns }

  public var body: some View {
    Group {
      if case .bitmap(let alphabet) = skin.alphabet(font) {
        PixelSurface(drawing: drawing(alphabet))
      } else if case .system(let systemFont) = skin.alphabet(font) {
        VStack(alignment: .leading, spacing: 0) {
          ForEach(0..<lineCount, id: \.self) { line in
            Text(verbatim: String(String.UnicodeScalarView(letters[lines(line)])))
              .font(systemFont)
              .foregroundStyle(skin.color(color))
              .frame(
                height: Self.rowHeight(line, lineStep: lineStep, grid: grid),
                alignment: .topLeading)
          }
        }
        .frame(
          width: grid.x(columns * cell), height: grid.y(lineCount * lineStep),
          alignment: .topLeading)
      }
    }
    .accessibilityHidden(true)
  }

  /// The height in points of the row `line` of the system-font branch: the distance between its two
  /// edges on the grid, so each row starts where the bitmap branch puts its line and the rows add up
  /// to the whole height.
  static func rowHeight(_ line: Int, lineStep: Int, grid: PixelGrid) -> CGFloat {
    grid.y((line + 1) * lineStep) - grid.y(line * lineStep)
  }

  private func lines(_ line: Int) -> Range<Int> {
    (line * columns)..<min(letters.count, (line + 1) * columns)
  }

  private func drawing(_ alphabet: BitmapAlphabet) -> PixelDrawing {
    var drawing = PixelDrawing(width: columns * cell, height: lineCount * lineStep)
    for (index, letter) in letters.enumerated() {
      let at = PixelPoint(index % columns * cell, index / columns * lineStep)
      if let shape = alphabet.atlas.shape(of: letter) {
        if !shape.runs.isEmpty { drawing.ops.append(.shape(shape, at: at, color)) }
      } else {
        drawing.ops.append(.system(String(letter), rows: font.letterRows, at: at, color))
      }
    }
    return drawing
  }
}
