import SwiftUI

/// The title bar of a window: the top `rows` rows of its picture, or all of it, with the title that
/// the picture holds (spec E-05, "The kit", Title bar). VoiceOver reads `heading` as a heading, and
/// the screen gives the words. The squares of the bar answer no tap.
///
/// A skin that has no picture for the window gets a plain box with the heading as a text.
public struct TitleBar: View {
  private let picture: PictureName
  private let rows: Int
  private let heading: String

  @Environment(\.skin) private var skin

  public init(_ picture: PictureName, rows: Int? = nil, heading: String) {
    self.picture = picture
    self.rows = rows ?? picture.pixelSize.height
    self.heading = heading
  }

  public var body: some View {
    Panel(picture, crop: PixelRect(0, 0, picture.pixelSize.width, rows)) {
      if skin.picture(picture) == nil {
        Text(verbatim: heading)
      }
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(heading)
    .accessibilityAddTraits(.isHeader)
  }
}
