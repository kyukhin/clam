import SwiftUI

/// A text in an alphabet of the skin and a color of the skin, letter by letter. A skin that gives
/// the alphabet as a font of the system gets the system `Text` in that font.
///
/// The piece draws and does not speak: VoiceOver does not read it. A piece that holds a text, or the
/// screen, gives the label (spec E-05, "The kit": a piece holds no text of its own).
public struct PixelText: View {
  private let text: String
  private let font: AlphabetName
  private let color: ColorName

  @Environment(\.skin) private var skin

  /// `capitals` sets the text in capital letters: a button, a scrolling title and the prompt of a
  /// text field write their text so (`docs/design/skin.md`, "Alphabets").
  public init(
    _ text: String, font: AlphabetName, color: ColorName, capitals: Bool = false
  ) {
    self.text = capitals ? text.uppercased() : text
    self.font = font
    self.color = color
  }

  public var body: some View {
    Group {
      if let layout = TextLayout(text, font: font, in: skin) {
        PixelSurface(
          drawing: PixelDrawing(
            width: layout.width, height: layout.rows,
            ops: layout.ops(at: PixelPoint(0, 0), color: color)))
      } else if case .system(let systemFont) = skin.alphabet(font) {
        Text(verbatim: text).font(systemFont).foregroundStyle(skin.color(color))
      }
    }
    .accessibilityHidden(true)
  }
}
