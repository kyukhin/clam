import DesignSystem
import Localization
import SwiftUI

/// K9. The message: the text only, with an action, and busy. Each message stands at the top left
/// corner of the place of the rows of a list, which the page puts 11 pixels from the side of the
/// board.
struct MessageBoard: View {
  var body: some View {
    PixelStage(height: 148) {
      Note(KitGalleryStrings.messageTextOnly).pixelPlaced(x: 2, y: 4)
      KitMessage(KitGalleryStrings.messageNoBook).pixelPlaced(x: 1, y: 10)

      Note(KitGalleryStrings.messageWithAction).pixelPlaced(x: 2, y: 36)
      KitMessage(
        KitGalleryStrings.messageIntro,
        action: KitMessage.Action(
          text: KitGalleryStrings.messageAddBook, label: KitGalleryStrings.messageAddBook)
      )
      .pixelPlaced(x: 1, y: 42)

      Note(KitGalleryStrings.messageBusy).pixelPlaced(x: 2, y: 118)
      KitMessage(KitGalleryStrings.messageLoading, isBusy: true).pixelPlaced(x: 1, y: 124)
    }
  }
}
