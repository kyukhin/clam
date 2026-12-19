import DesignSystem
import SwiftUI

/// A line of text on a board, in the small lit letters, dimmed, in capital letters, as the page
/// writes the notes of its boards. It is a decoration.
struct Note: View {
  private let text: String

  init(_ text: String) {
    self.text = text
  }

  var body: some View {
    PixelText(text, font: .fontDisplay, color: .displayTextDim, capitals: true)
  }
}

/// The width of every board, in points: the width of the reference phone, as the page draws it.
let boardWidth: CGFloat = 393

/// The points in a pixel of the look on every board. The boards keep their look until they fill the
/// width of the screen (ticket #167).
let boardPixel = 4.0 / 3.0
