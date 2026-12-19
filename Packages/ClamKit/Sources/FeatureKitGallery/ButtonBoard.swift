import DesignSystem
import Localization
import SwiftUI

/// K6. The buttons: the buttons of the study as pictures, the states of a working button, and the
/// buttons that have a text. A state that a finger holds for a moment, a button under the finger,
/// is drawn as a picture. Each other button is a working button.
struct ButtonBoard: View {
  private typealias Identifier = KitGalleryView.Identifier

  /// The part of `window-main` around the play button, and what stands in it.
  private let playCrop = PixelRect(36, 85, 28, 23)
  private let listCrop = PixelRect(9, 6, 116, 22)

  private var play: KitButton.Face {
    .mainWindow(index: 1, glyph: .iconPlay)
  }

  var body: some View {
    PixelStage(width: boardWidth, pixel: boardPixel, height: 308) {
      Note(KitGalleryStrings.buttonMainButtons).pixelPlaced(x: 12, y: 4)
      Panel(.windowMain, crop: PixelRect(12, 85, 232, 23)).accessibilityHidden(true)
        .pixelPlaced(x: 10, y: 14)

      Note(KitGalleryStrings.buttonWorking).pixelPlaced(x: 12, y: 44)
      Panel(.windowMain, crop: playCrop) {
        KitButton(play, label: KitGalleryStrings.play)
          .accessibilityIdentifier(Identifier.playPlain)
      }
      .pixelPlaced(x: 12, y: 54)
      Panel(.windowMain, crop: playCrop) {
        KitButtonSample(play, label: KitGalleryStrings.play, state: .pressed)
      }
      .pixelPlaced(x: 52, y: 54)
      Panel(.windowMain, crop: playCrop) {
        KitButton(play, label: KitGalleryStrings.play)
          .disabled(true)
          .accessibilityIdentifier(Identifier.playDisabled)
      }
      .pixelPlaced(x: 92, y: 54)

      Note(KitGalleryStrings.buttonLamp).pixelPlaced(x: 12, y: 84)
      Panel(.windowMain, crop: PixelRect(217, 56, 49, 15)).accessibilityHidden(true)
        .pixelPlaced(x: 12, y: 94)
      Panel(.windowMain, crop: PixelRect(163, 88, 77, 17)).accessibilityHidden(true)
        .pixelPlaced(x: 70, y: 93)

      Note(KitGalleryStrings.buttonUnderList).pixelPlaced(x: 12, y: 118)
      Panel(.windowListBottom, crop: listCrop).accessibilityHidden(true)
        .pixelPlaced(x: 10, y: 128)
      Panel(.windowListBottom, crop: PixelRect(226, 6, 30, 22)).accessibilityHidden(true)
        .pixelPlaced(x: 132, y: 128)

      Note(KitGalleryStrings.buttonRemPressed).pixelPlaced(x: 12, y: 158)
      Panel(.windowListBottom, crop: listCrop) {
        KitButton(
          .listOriginal(index: 1, text: KitGalleryStrings.removeWord),
          label: KitGalleryStrings.remove, isOn: true
        )
        .accessibilityIdentifier(Identifier.removeOn)
      }
      .pixelPlaced(x: 10, y: 168)

      Note(KitGalleryStrings.buttonBackSort).pixelPlaced(x: 12, y: 198)
      Panel(.windowListBottom, crop: listCrop) {
        backButton.accessibilityIdentifier(Identifier.backFirst)
        sortButton(isOn: false).accessibilityIdentifier(Identifier.sortFirst)
      }
      .pixelPlaced(x: 10, y: 208)
      Panel(.windowListBottom, crop: listCrop) {
        backButton.accessibilityIdentifier(Identifier.backSecond)
        sortButton(isOn: true).accessibilityIdentifier(Identifier.sortOn)
      }
      .pixelPlaced(x: 134, y: 208)

      Note(KitGalleryStrings.buttonAction).pixelPlaced(x: 12, y: 238)
      KitButton(
        .text(KitGalleryStrings.tryAgain, removes: false, width: .fitsText),
        label: KitGalleryStrings.tryAgain
      )
      .accessibilityIdentifier(Identifier.tryAgainPlain)
      .pixelPlaced(x: 12, y: 248)
      KitButtonSample(
        .text(KitGalleryStrings.tryAgain, removes: false, width: .fitsText),
        label: KitGalleryStrings.tryAgain, state: .pressed
      )
      .pixelPlaced(x: 80, y: 248)
      KitButton(
        .text(KitGalleryStrings.tryAgain, removes: false, width: .fitsText),
        label: KitGalleryStrings.tryAgain
      )
      .disabled(true)
      .accessibilityIdentifier(Identifier.tryAgainDisabled)
      .pixelPlaced(x: 148, y: 248)

      Note(KitGalleryStrings.buttonRemoves).pixelPlaced(x: 12, y: 274)
      KitButton(
        .text(KitGalleryStrings.removesSomething, removes: true, width: .confirm),
        label: KitGalleryStrings.removesSomething
      )
      .accessibilityIdentifier(Identifier.removesSomething)
      .pixelPlaced(x: 12, y: 284)
    }
  }

  private var backButton: some View {
    KitButton(.listNew(index: 0, text: KitGalleryStrings.backWord), label: KitGalleryStrings.back)
  }

  private func sortButton(isOn: Bool) -> some View {
    KitButton(
      .listNew(index: 2, text: KitGalleryStrings.sortWord), label: KitGalleryStrings.sort,
      isOn: isOn)
  }
}
