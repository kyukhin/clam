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
