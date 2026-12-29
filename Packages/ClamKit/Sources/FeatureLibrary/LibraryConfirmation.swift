import DesignSystem
import Localization
import SwiftUI

/// The confirmation of a removal over its pattern: the pattern `KitScrim`, which covers the whole
/// screen and takes each touch, and the confirmation at the place `list-confirm` of `skin.md`
/// (`docs/design/screens/library.html`, "The place of the confirmation" and the frames L7b, L20a
/// and L20b; spec E-07, "The screen"). It has no content while the model has no confirmation, so
/// the root can always put it over the screen.
///
/// The root puts it in a `PixelStage` that is as high as the screen: `screen` is the size of the
/// screen in points, and the two insets are those of iOS. The place needs them for the end and
/// for the top of the rows (`LibraryLayout`). The place also needs the count of lines of the
/// text. The kit wraps the text and gives the picture its height, so the view reads that height
/// and counts the lines from it. The confirmation has no opacity until the first reading, so it
/// does not show at a wrong place for a frame. The title is written in capital letters, as the
/// page draws it. VoiceOver reads the title as a heading, the text, and the two actions as
/// buttons. Nothing behind it answers a touch, and VoiceOver reads it as a modal alert, so it
/// reads nothing behind it.
public struct LibraryConfirmation: View {
  private let model: LibraryModel
  private let screen: CGSize
  private let topInset: CGFloat
  private let bottomInset: CGFloat

  public init(model: LibraryModel, screen: CGSize, topInset: CGFloat, bottomInset: CGFloat) {
    self.model = model
    self.screen = screen
    self.topInset = topInset
    self.bottomInset = bottomInset
  }

  public var body: some View {
    if let text = model.confirmation {
      ZStack(alignment: .topLeading) {
        KitScrim()
        Placed(
          text: text, model: model, screen: screen, topInset: topInset, bottomInset: bottomInset)
      }
      .frame(width: screen.width, height: screen.height, alignment: .topLeading)
      .accessibilityElement(children: .contain)
      .accessibilityAddTraits(.isModal)
    }
  }

  /// The confirmation at its place. Its state is new each time the confirmation comes, so a
  /// long text of an earlier removal does not set the place of the next one.
  private struct Placed: View {
    let text: LibraryConfirmationText
    let model: LibraryModel
    let screen: CGSize
    let topInset: CGFloat
    let bottomInset: CGFloat

    @Environment(\.skin) private var skin
    @Environment(\.pixel) private var pixel
    @Environment(\.displayScale) private var displayScale

    /// The lines over three, or nil before the picture has its height.
    @State private var extraLines: Int?

    var body: some View {
      let line = Int(skin.number(.confirmLine).value)
      let place = skin.place(.listConfirm)
      KitConfirmation(
        title: text.title.uppercased(), text: text.text,
        cancel: KitConfirmation.Action(text: text.cancel, label: text.cancel) {
          model.cancelRemoval()
        },
        proceed: KitConfirmation.Action(text: text.remove, label: text.remove, removes: true) {
          model.confirmRemoval()
        }
      )
      .onGeometryChange(for: CGFloat.self) {
        $0.size.height
      } action: { height in
        extraLines = LibraryLayout.extraLines(
          height: height, baseRows: Int(skin.number(.confirmHeight).value), lineRows: line,
          pixel: pixel, scale: Double(displayScale))
      }
      .opacity(extraLines == nil ? 0 : 1)
      .pixelPlaced(x: place.start, y: 0)
      .offset(
        y: LibraryLayout.confirmationTop(
          placeTop: place.top, screenHeight: screen.height, topInset: topInset,
          bottomInset: bottomInset,
          extraLines: extraLines ?? 0, linePixels: line, pixel: pixel,
          scale: Double(displayScale)))
    }
  }
}
