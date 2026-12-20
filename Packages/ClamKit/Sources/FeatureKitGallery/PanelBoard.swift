import DesignSystem
import Localization
import SwiftUI

/// K1. A window of the study, and its sunken panel.
struct PanelBoard: View {
  var body: some View {
    PixelStage(width: boardWidth, pixel: boardPixel, height: 200) {
      Note(KitGalleryStrings.panelWindow).pixelPlaced(x: 12, y: 4)
      Panel(.windowMain).pixelPlaced(x: 10, y: 14)
      Note(KitGalleryStrings.panelSunken).pixelPlaced(x: 12, y: 138)
      Panel(.windowMain, crop: PixelRect(9, 20, 96, 46)).pixelPlaced(x: 10, y: 148)
    }
    .accessibilityHidden(true)
  }
}
