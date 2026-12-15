import SwiftUI

/// A text of one or more lines in the letters of the skin, that VoiceOver reads as one element
/// with the whole text. A message, the lines of a task window and the text of a confirmation are
/// such texts. `lineStep` is the distance in pixels from a line to the line after it.
///
/// The piece draws its lines with the skin of the environment. A skin that gives the alphabet as a
/// font of the system gets the whole text as a `Text` in that font.
struct SpokenParagraph: View {
  let lines: [String]
  let label: String
  let font: AlphabetName
  let color: ColorName
  let lineStep: Int
  var isHeading = false

  @Environment(\.skin) private var skin

  var body: some View {
    Group {
      if let drawing = Self.drawing(lines, font: font, color: color, lineStep: lineStep, in: skin) {
        PixelSurface(drawing: drawing)
      } else if case .system(let systemFont) = skin.alphabet(font) {
        Text(verbatim: label).font(systemFont).foregroundStyle(skin.color(color))
      }
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(label)
    .accessibilityAddTraits(isHeading ? .isHeader : .isStaticText)
  }

  /// The drawing of the lines, or nil when the skin has no bitmap letters for `font`. The lines
  /// stand at the start of the drawing, one under the other at `lineStep` pixels.
  @MainActor
  static func drawing(
    _ lines: [String], font: AlphabetName, color: ColorName, lineStep: Int, in skin: any Skin
  ) -> PixelDrawing? {
    var width = 1
    var ops: [PixelOp] = []
    for (index, line) in lines.enumerated() {
      guard let layout = TextLayout(line, font: font, in: skin) else { return nil }
      width = max(width, layout.width)
      ops += layout.ops(at: PixelPoint(0, index * lineStep), color: color)
    }
    let height = max(lines.count - 1, 0) * lineStep + font.letterRows
    return PixelDrawing(width: width, height: height, ops: ops)
  }
}
