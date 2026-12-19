import DesignSystem
import Localization
import SwiftUI

/// K4. The scrolling title: a text that fits, a longer text at its start, the same text 31 letters
/// on its way, and a text cut in the black box under the list. The first sample of a longer text
/// stands for 2 seconds after it comes on the screen and then moves, as the page says. The second
/// is the frame that the page draws and does not move.
struct TitleBoard: View {
  private let titleCrop = PixelRect(107, 22, 161, 16)
  private let boxCrop = PixelRect(126, 5, 100, 16)

  var body: some View {
    PixelStage(width: boardWidth, pixel: boardPixel, height: 122) {
      Note(KitGalleryStrings.titleFits).pixelPlaced(x: 12, y: 4)
      Panel(.windowMain, crop: titleCrop) {
        ScrollingTitle(KitGalleryStrings.titleFitsText)
      }
      .pixelPlaced(x: 10, y: 14)

      Note(KitGalleryStrings.titleStart).pixelPlaced(x: 12, y: 32)
      Panel(.windowMain, crop: titleCrop) {
        ScrollingTitle(KitGalleryStrings.titleLongText)
      }
      .pixelPlaced(x: 10, y: 42)

      Note(KitGalleryStrings.titleMoved).pixelPlaced(x: 12, y: 60)
      Panel(.windowMain, crop: titleCrop) {
        ScrollingTitle(KitGalleryStrings.titleLongText, step: 31)
      }
      .pixelPlaced(x: 10, y: 70)

      Note(KitGalleryStrings.titleCut).pixelPlaced(x: 12, y: 88)
      Panel(.windowListBottom, crop: boxCrop) {
        ScrollingTitle(KitGalleryStrings.titleBoxText, place: .listBox)
      }
      .pixelPlaced(x: 10, y: 98)
    }
  }
}
