import DesignSystem
import Localization
import SwiftUI

/// K10. Two confirmations. In the first, the action at the end has the mark of an action that
/// removes something. The page draws no note on this board.
struct ConfirmationBoard: View {
  var body: some View {
    PixelStage(width: boardWidth, pixel: boardPixel, height: 182) {
      KitConfirmation(
        title: KitGalleryStrings.confirmRemoveTitle, text: KitGalleryStrings.confirmRemoveText,
        cancel: KitConfirmation.Action(
          text: KitGalleryStrings.cancel, label: KitGalleryStrings.cancel),
        proceed: KitConfirmation.Action(
          text: KitGalleryStrings.removesSomething, label: KitGalleryStrings.removesSomething,
          removes: true)
      )
      .pixelPlaced(x: 37, y: 8)
      KitConfirmation(
        title: KitGalleryStrings.confirmSampleTitle, text: KitGalleryStrings.confirmSampleText,
        cancel: KitConfirmation.Action(text: KitGalleryStrings.no, label: KitGalleryStrings.no),
        proceed: KitConfirmation.Action(text: KitGalleryStrings.yes, label: KitGalleryStrings.yes)
      )
      .pixelPlaced(x: 37, y: 96)
    }
  }
}
