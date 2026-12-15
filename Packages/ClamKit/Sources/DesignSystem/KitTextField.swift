import SwiftUI
import UIKit

/// A text field of the kit (spec E-05, "The kit", Text field): one line of text, a prompt and a
/// control that clears the text. It can hide its letters: a small square stands for each letter,
/// and VoiceOver gets a secure field. It names the keyboard of iOS that it needs.
///
/// iOS takes the typing and shows the keyboard, through a real field that draws nothing. The skin
/// draws the letters from its alphabet, so the kit draws its own caret and edge, and the text
/// stands as the user typed it (the prompt is in capital letters). The field stands over the
/// picture of its window at the place the skin gives it, so it is put inside a `Panel` or a
/// `TaskWindow`.
///
/// The field answers a tap on an area of 44 points high at least (`tap-min`), and so does the
/// control that clears the text. The screen gives the label of the field, the label of that
/// control and the prompt: a piece holds no text of its own. A skin that has no bitmap letters
/// gets the plain field of iOS.
public struct KitTextField: View {
  /// Where the field stands: under the list, or in a task window.
  public enum Style: Equatable, Sendable {
    case list
    case task
  }

  /// The keyboard of iOS that the field needs, as the screen named it.
  public let keyboard: UIKeyboardType

  private let style: Style
  private let text: Binding<String>
  private let prompt: String
  private let label: String
  private let clearLabel: String
  private let hidesLetters: Bool
  private let showsKeyboardLook: Bool

  @State private var isFocused = false
  @Environment(\.skin) private var skin
  @Environment(\.displayScale) private var displayScale

  /// `showsKeyboardLook` draws the field as it is with the keyboard even while it has no focus.
  /// The kit gallery uses it for a state that its page draws with the keyboard; a screen leaves it
  /// off.
  public init(
    _ style: Style, text: Binding<String>, prompt: String, label: String, clearLabel: String,
    hidesLetters: Bool = false, keyboard: UIKeyboardType = .default,
    showsKeyboardLook: Bool = false
  ) {
    self.style = style
    self.text = text
    self.prompt = prompt
    self.label = label
    self.clearLabel = clearLabel
    self.hidesLetters = hidesLetters
    self.keyboard = keyboard
    self.showsKeyboardLook = showsKeyboardLook
  }

  public var body: some View {
    let art = FieldArt(
      style, skin: skin, text: text.wrappedValue, prompt: prompt, hidesLetters: hidesLetters,
      hasKeyboard: isFocused || showsKeyboardLook)
    let grid = PixelGrid(pixel: skin.points(.pixel), scale: displayScale)
    let origin = grid.point(PixelPoint(art.rect.x, art.rect.y))
    let tap = CGFloat(skin.number(.tapMin).value)
    let box = grid.rect(art.box).offsetBy(dx: -origin.x, dy: -origin.y)
    let inputHeight = max(box.height, tap)
    let clear = grid.rect(art.clearRect).offsetBy(dx: -origin.x, dy: -origin.y)
    let clearWidth = max(clear.width, tap)
    let clearHeight = max(clear.height, tap)
    let clearLeft = clear.midX - clearWidth / 2
    // The field of iOS ends where the control that clears the text starts, so a tap on the control
    // never reaches the field.
    let inputWidth = art.hasClear ? max(clearLeft - box.minX, tap) : box.width
    Group {
      if art.hasLook {
        PixelSurface(
          drawing: PixelDrawing(width: art.rect.width, height: art.rect.height, ops: art.ops())
        )
        .overlay(alignment: .topLeading) {
          input(isDrawn: true)
            .frame(width: inputWidth, height: inputHeight)
            .offset(x: box.minX, y: box.midY - inputHeight / 2)
        }
        .overlay(alignment: .topLeading) {
          if art.hasClear {
            clearButton(look: true)
              .frame(width: clearWidth, height: clearHeight)
              .offset(x: clearLeft, y: clear.midY - clearHeight / 2)
          }
        }
      } else {
        HStack(spacing: 4) {
          input(isDrawn: false)
          if art.hasClear {
            clearButton(look: false).frame(width: tap, height: tap)
          }
        }
        .frame(width: box.width, height: inputHeight, alignment: .topLeading)
        .offset(x: box.minX, y: box.midY - inputHeight / 2)
      }
    }
    .offset(x: origin.x, y: origin.y)
  }

  /// The field of iOS. While the skin draws the letters, it draws nothing: no text, no caret and no
  /// prompt, so only the typing and the keyboard are left to it. Its insertion point stays after
  /// the last letter, where the kit draws the caret.
  private func input(isDrawn: Bool) -> some View {
    InputField(
      text: text, isFocused: $isFocused, isSecure: hidesLetters, keyboard: keyboard,
      label: label, drawsNothing: isDrawn, prompt: prompt,
      plainColor: UIColor(skin.color(.displayText)))
  }

  @ViewBuilder
  private func clearButton(look: Bool) -> some View {
    Button {
      text.wrappedValue = ""
    } label: {
      Group {
        if look {
          Color.clear
        } else {
          Text(verbatim: "x")
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityLabel(clearLabel)
  }
}

/// A field in a state, as a picture and nothing more: it takes no typing and VoiceOver does not
/// read it. The kit gallery draws the states that the keyboard holds, such as a field with the
/// caret, with it. A screen uses `KitTextField`.
public struct KitTextFieldSample: View {
  private let style: KitTextField.Style
  private let text: String
  private let prompt: String
  private let hasKeyboard: Bool
  private let hidesLetters: Bool

  @Environment(\.skin) private var skin
  @Environment(\.displayScale) private var displayScale

  public init(
    _ style: KitTextField.Style, text: String = "", prompt: String, hasKeyboard: Bool,
    hidesLetters: Bool = false
  ) {
    self.style = style
    self.text = text
    self.prompt = prompt
    self.hasKeyboard = hasKeyboard
    self.hidesLetters = hidesLetters
  }

  public var body: some View {
    let art = FieldArt(
      style, skin: skin, text: text, prompt: prompt, hidesLetters: hidesLetters,
      hasKeyboard: hasKeyboard)
    let grid = PixelGrid(pixel: skin.points(.pixel), scale: displayScale)
    let origin = grid.point(PixelPoint(art.rect.x, art.rect.y))
    Group {
      if art.hasLook {
        PixelSurface(
          drawing: PixelDrawing(width: art.rect.width, height: art.rect.height, ops: art.ops()))
      } else {
        Text(verbatim: text.isEmpty ? prompt : text)
          .foregroundStyle(skin.color(.displayText))
      }
    }
    .offset(x: origin.x, y: origin.y)
    .accessibilityHidden(true)
  }
}
