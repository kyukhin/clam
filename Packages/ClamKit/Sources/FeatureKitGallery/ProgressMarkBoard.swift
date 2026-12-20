import DesignSystem
import Localization
import SwiftUI

/// K11. The progress mark at 0, 37 and 100 percent.
struct ProgressMarkBoard: View {
  var body: some View {
    PixelStage(width: boardWidth, pixel: boardPixel, height: 28) {
      Note(KitGalleryStrings.progressZero).pixelPlaced(x: 12, y: 4)
      ProgressMark(percent: 0).pixelPlaced(x: 12, y: 16)
      Note(KitGalleryStrings.progressPartial).pixelPlaced(x: 96, y: 4)
      ProgressMark(percent: 37).pixelPlaced(x: 96, y: 16)
      Note(KitGalleryStrings.progressFull).pixelPlaced(x: 180, y: 4)
      ProgressMark(percent: 100).pixelPlaced(x: 180, y: 16)
    }
    .accessibilityHidden(true)
  }
}
