import DesignSystem
import Localization
import SwiftUI

/// K12, K13 and K14. The 230 letters of one alphabet, on a grid, in three groups: Latin, Russian
/// and Greek. The groups are made from the code points of `SkinLetters`, so no file holds a Russian
/// or a Greek letter.
struct LettersBoard: View {
  /// The three boards of letters: the alphabet, and how the page lays it out.
  struct Layout: Equatable {
    let alphabet: AlphabetName
    /// The width of a column and the height of a line, in pixels.
    let cell: Int
    let lineStep: Int
    /// The count of letters in a line.
    let columns: Int
    let height: Int

    static let display = Layout(
      alphabet: .fontDisplay, cell: 8, lineStep: 10, columns: 30, height: 162)
    static let list = Layout(alphabet: .fontList, cell: 8, lineStep: 12, columns: 30, height: 182)
    static let title = Layout(
      alphabet: .fontTitle, cell: 10, lineStep: 10, columns: 24, height: 162)
  }

  private let layout: Layout

  init(_ layout: Layout) {
    self.layout = layout
  }

  /// A group of letters on the board: its note and its letters.
  private struct Group {
    let name: String
    let letters: [Unicode.Scalar]
  }

  private var groups: [Group] {
    [
      Group(name: KitGalleryStrings.lettersLatin, letters: SkinLetters.basicLatin),
      Group(name: KitGalleryStrings.lettersRussian, letters: SkinLetters.russian),
      Group(name: KitGalleryStrings.lettersGreek, letters: SkinLetters.greek),
    ]
  }

  /// The top of the note of each group: the first one is at 4, and each next one is 6 pixels under
  /// the last line of the one before.
  static func noteTops(counts: [Int], layout: Layout) -> [Int] {
    var tops: [Int] = []
    var top = 4
    for count in counts {
      tops.append(top)
      let lines = (count + layout.columns - 1) / layout.columns
      top += 12 + lines * layout.lineStep + 6
    }
    return tops
  }

  var body: some View {
    let tops = Self.noteTops(counts: groups.map(\.letters.count), layout: layout)
    PixelStage(width: boardWidth, pixel: boardPixel, height: layout.height) {
      ForEach(Array(groups.enumerated()), id: \.offset) { index, group in
        Note(group.name).pixelPlaced(x: 12, y: tops[index])
        PixelLetterGrid(
          group.letters, font: layout.alphabet, color: .displayText, columns: layout.columns,
          cell: layout.cell, lineStep: layout.lineStep
        )
        .pixelPlaced(x: 16, y: tops[index] + 12)
      }
    }
    .accessibilityHidden(true)
  }
}
