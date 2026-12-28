import DesignSystem
import Localization
import SwiftUI

/// K8. The text field under the list: empty, with a text, and the two states with the keyboard.
/// The first is a working field, and the user can type a text in it. The other three are pictures.
/// A screen has the keyboard for one field at a time. The area of a field is 33 pixels high, and
/// the two fields stand 28 pixels apart, so a second working field would have an area that shares
/// points with the first (spec E-07, C11).
struct TextFieldBoard: View {
  @State private var empty = ""

  /// The part of `window-list-bottom` around the black box, and what stands in it.
  private let crop = PixelRect(126, 4, 100, 18)

  var body: some View {
    PixelStage(height: 122) {
      Note(KitGalleryStrings.fieldEmpty).pixelPlaced(x: 2, y: 4)
      Panel(.windowListBottom, crop: crop) { field($empty) }
        .pixelPlaced(x: 0, y: 14)

      Note(KitGalleryStrings.fieldWithText).pixelPlaced(x: 2, y: 32)
      Panel(.windowListBottom, crop: crop) {
        KitTextFieldSample(
          .list, text: KitGalleryStrings.fieldSample, prompt: KitGalleryStrings.fieldPrompt,
          hasKeyboard: false)
      }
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
