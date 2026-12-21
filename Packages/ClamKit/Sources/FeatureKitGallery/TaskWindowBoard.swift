import DesignSystem
import Localization
import SwiftUI

/// K17. The tops of the three task windows, a task window with a line that says what is wrong, and
/// the states of the field of a task window. The field that hides its letters is a working field,
/// drawn with the keyboard as the page draws it. The other fields are pictures: the fields of the
/// page stand 24 points apart, so the areas of 44 points of two working fields would overlap.
struct TaskWindowBoard: View {
  @State private var hidden = KitGalleryStrings.fieldHiddenSample

  var body: some View {
    PixelStage(height: 336) {
      Note(KitGalleryStrings.taskTops).pixelPlaced(x: 2, y: 4)
      TitleBar(.windowSignInTop, heading: KitGalleryStrings.taskSignIn).pixelPlaced(x: 0, y: 14)
      TitleBar(.windowAddBookTop, heading: KitGalleryStrings.taskAddBook).pixelPlaced(x: 0, y: 40)
      TitleBar(.windowAboutTop, heading: KitGalleryStrings.taskAbout).pixelPlaced(x: 0, y: 66)

      Note(KitGalleryStrings.taskWrong).pixelPlaced(x: 2, y: 96)
      TaskWindow(
        .signIn, heading: KitGalleryStrings.taskSignIn, closeLabel: KitGalleryStrings.close,
        lines: [
          .text(KitGalleryStrings.taskLineSent, tone: .plain),
          .text(KitGalleryStrings.taskLineType, tone: .plain),
          .text(KitGalleryStrings.taskLineWrong, tone: .warn),
        ],
        leave: TaskWindow.Action(text: KitGalleryStrings.cancel, label: KitGalleryStrings.cancel),
        proceed: TaskWindow.Action(text: KitGalleryStrings.next, label: KitGalleryStrings.next)
      ) {
        KitTextFieldSample(
          .task, text: KitGalleryStrings.fieldCodeSample, prompt: KitGalleryStrings.fieldCode,
          hasKeyboard: true)
      }
      .pixelPlaced(x: 0, y: 106)

      // The box of a field sample stands 10 pixels inside its picture, so the pictures start at -10.
      Note(KitGalleryStrings.taskFields).pixelPlaced(x: 2, y: 252)
      KitTextFieldSample(.task, prompt: KitGalleryStrings.fieldCode, hasKeyboard: true)
        .pixelPlaced(x: -10, y: 187)
      KitTextFieldSample(
        .task, text: KitGalleryStrings.fieldCodeSample, prompt: KitGalleryStrings.fieldCode,
        hasKeyboard: true
      )
      .pixelPlaced(x: -10, y: 205)
      KitTextField(
        .task, text: $hidden, prompt: KitGalleryStrings.fieldPassword,
        label: KitGalleryStrings.fieldPassword, clearLabel: KitGalleryStrings.fieldClear,
        hidesLetters: true, showsKeyboardLook: true
      )
      .pixelPlaced(x: -10, y: 223)
      KitTextFieldSample(
        .task, text: KitGalleryStrings.fieldLinkSample, prompt: KitGalleryStrings.fieldLink,
        hasKeyboard: false
      )
      .pixelPlaced(x: -10, y: 241)
    }
  }
}
