import DesignSystem
import Localization
import SwiftUI

/// K1. A window of the study, and its sunken panel.
struct PanelBoard: View {
  var body: some View {
    PixelStage(height: 200) {
      Note(KitGalleryStrings.panelWindow).pixelPlaced(x: 2, y: 4)
      Panel(.windowMain).pixelPlaced(x: 0, y: 14)
      Note(KitGalleryStrings.panelSunken).pixelPlaced(x: 2, y: 138)
      Panel(.windowMain, crop: PixelRect(9, 20, 96, 46)).pixelPlaced(x: 0, y: 148)
    }
    .accessibilityHidden(true)
  }
}
