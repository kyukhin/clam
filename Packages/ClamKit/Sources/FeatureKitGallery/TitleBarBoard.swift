import DesignSystem
import Localization
import SwiftUI

/// K2. The title bars of the main window and of the list window. The page also draws the title bar
/// of the equalizer window, which the skin contract does not have until a later release, so the
/// board does not have that row.
struct TitleBarBoard: View {
  var body: some View {
    PixelStage(width: boardWidth, pixel: boardPixel, height: 72) {
      Note(KitGalleryStrings.titleBarMain).pixelPlaced(x: 12, y: 4)
      TitleBar(.windowMain, rows: 15, heading: KitGalleryStrings.headingMain)
        .pixelPlaced(x: 10, y: 14)
      Note(KitGalleryStrings.titleBarList).pixelPlaced(x: 12, y: 36)
      TitleBar(.windowListTop, heading: KitGalleryStrings.headingList)
        .pixelPlaced(x: 10, y: 46)
    }
  }
}
