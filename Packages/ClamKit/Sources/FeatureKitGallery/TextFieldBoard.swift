import DesignSystem
import Localization
import SwiftUI

/// K8. The text field under the list: empty, with a text, and the two states with the keyboard.
/// The first two are working fields. The other two are pictures, because a screen has the
/// keyboard for one field at a time.
struct TextFieldBoard: View {
  @State private var empty = ""
  @State private var typed = KitGalleryStrings.fieldSample

  /// The part of `window-list-bottom` around the black box, and what stands in it.
  private let crop = PixelRect(126, 4, 100, 18)

  var body: some View {
    PixelStage(height: 122) {
      Note(KitGalleryStrings.fieldEmpty).pixelPlaced(x: 2, y: 4)
      Panel(.windowListBottom, crop: crop) { field($empty) }
        .pixelPlaced(x: 0, y: 14)

      Note(KitGalleryStrings.fieldWithText).pixelPlaced(x: 2, y: 32)
      Panel(.windowListBottom, crop: crop) { field($typed) }
        .pixelPlaced(x: 0, y: 42)

      Note(KitGalleryStrings.fieldKeyboardEmpty).pixelPlaced(x: 2, y: 60)
      Panel(.windowListBottom, crop: crop) {
        KitTextFieldSample(.list, prompt: KitGalleryStrings.fieldPrompt, hasKeyboard: true)
      }
      .pixelPlaced(x: 0, y: 70)

      Note(KitGalleryStrings.fieldKeyboardText).pixelPlaced(x: 2, y: 88)
      Panel(.windowListBottom, crop: crop) {
        KitTextFieldSample(
          .list, text: KitGalleryStrings.fieldSample, prompt: KitGalleryStrings.fieldPrompt,
          hasKeyboard: true)
      }
      .pixelPlaced(x: 0, y: 98)
    }
  }

  private func field(_ text: Binding<String>) -> some View {
    KitTextField(
      .list, text: text, prompt: KitGalleryStrings.fieldPrompt,
      label: KitGalleryStrings.fieldSearchLabel, clearLabel: KitGalleryStrings.fieldClear)
  }
}
