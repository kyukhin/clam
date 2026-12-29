import DesignSystem
import FeatureLibrary
import SwiftUI

/// The root of the phone: the main screen of `docs/design/screens/library.html`, "The layout". It
/// is the top inset of iOS, the picture of the main window with nothing over it, the list window,
/// the bottom inset of iOS, and over them the confirmation. A feature module does not import
/// another one (ADR-0002, rule 3), so the app target puts the parts together. Spec E-07, "The
/// assembly".
///
/// The two windows and the confirmation stand in one `PixelStage` as high as the screen, so that
/// the pattern behind the confirmation counts its squares from the top left pixel of the screen
/// (`docs/design/skin.md`, "The windows and the pixel of the look"). The stage is made higher than
/// the screen by up to one pixel of the look and cut at the height of the screen. The black behind
/// the windows is `screen-back`, also in the two insets.
///
/// The outer reader takes the safe area as iOS gives it: its top is the top inset, and its height
/// is what is left above the bottom inset, or above the keyboard while the keyboard is on the
/// screen. The inner reader ignores the safe area of the container and keeps the keyboard, so
/// its height is the screen's, or the screen's down to the keyboard. What the inner reader has
/// more than the outer reader and the top inset is the bottom inset: it is 0 while the keyboard is
/// on the screen, so the list window ends at the keyboard.
///
/// Until E-08 the main window is its picture only: no part answers a touch, and VoiceOver reads
/// none.
struct MainScreen: View {
  let model: LibraryModel

  @Environment(\.skin) private var skin

  var body: some View {
    ZStack {
      skin.color(.screenBack).ignoresSafeArea()
      GeometryReader { safe in
        GeometryReader { screen in
          let top = safe.safeAreaInsets.top
          let bottom = max(0, screen.size.height - top - safe.size.height)
          let rows = LibraryLayout.stageRows(
            height: screen.size.height,
            pixel: PixelRule.pixel(width: Double(screen.size.width), in: skin))
          PixelStage(height: rows) {
            VStack(spacing: 0) {
              Color.clear.frame(height: top)
              Panel(.windowMain).accessibilityHidden(true)
              LibraryWindow(model: model).frame(maxHeight: .infinity)
              Color.clear.frame(height: bottom)
            }
            .frame(width: screen.size.width, height: screen.size.height, alignment: .top)
            LibraryConfirmation(
              model: model, screen: screen.size, topInset: top, bottomInset: bottom)
          }
          .frame(width: screen.size.width, height: screen.size.height, alignment: .top)
          .clipped()
        }
        .ignoresSafeArea(.container)
      }
    }
  }
}
