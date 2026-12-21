import DesignSystem
import Localization
import SwiftUI

/// K11. The progress mark at 0, 37 and 100 percent.
struct ProgressMarkBoard: View {
  var body: some View {
    PixelStage(height: 28) {
      Note(KitGalleryStrings.progressZero).pixelPlaced(x: 2, y: 4)
      ProgressMark(percent: 0).pixelPlaced(x: 2, y: 16)
      Note(KitGalleryStrings.progressPartial).pixelPlaced(x: 86, y: 4)
      ProgressMark(percent: 37).pixelPlaced(x: 86, y: 16)
      Note(KitGalleryStrings.progressFull).pixelPlaced(x: 170, y: 4)
      ProgressMark(percent: 100).pixelPlaced(x: 170, y: 16)
    }
    .accessibilityHidden(true)
  }
}
