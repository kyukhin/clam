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
/// control that clears the text (`FieldArea`): under the list they are the places `list-tap-field`
/// and `list-tap-clear`. The screen gives the label of the field, the label of that control and the
/// prompt: a piece holds no text of its own. A skin that has no bitmap letters gets the plain field
/// of iOS.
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
  @Environment(\.pixelGrid) private var grid
  @Environment(\.pixel) private var pixel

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
    let area = FieldArea(art: art, grid: grid, pixel: pixel, skin: skin)
    Group {
      if art.hasLook {
        PixelSurface(
          drawing: PixelDrawing(width: art.rect.width, height: art.rect.height, ops: art.ops())
        )
        .overlay(alignment: .topLeading) { areas(of: area, isDrawn: true) }
      } else if style == .list {
        // The plain look has the same areas, so a tap lands on the same place in each look.
        let size = grid.size(width: art.rect.width, height: art.rect.height)
        Color.clear
          .frame(width: size.width, height: size.height)
          .overlay(alignment: .topLeading) { areas(of: area, isDrawn: false) }
      } else {
        let box = grid.rect(art.box)
        HStack(spacing: 4) {
          input(isDrawn: false)
          if art.hasClear {
            clearButton(look: false).frame(width: area.clear.width, height: area.clear.height)
          }
        }
        .frame(width: box.width, height: area.input.height, alignment: .topLeading)
        .offset(x: area.input.minX, y: area.input.minY)
      }
    }
    .pixelPlaced(x: art.rect.x, y: art.rect.y)
  }

  /// The field of iOS and the control that clears the text, each on its area. Both count from the
  /// top left corner of the picture of the field.
  /// A plain field is drawn where it was drawn before the areas (`FieldArea.plainInput` and
  /// `plainClear`): the areas change what answers a tap and nothing else.
  private func areas(of area: FieldArea, isDrawn: Bool) -> some View {
    ZStack(alignment: .topLeading) {
      input(isDrawn: isDrawn, insets: isDrawn ? .zero : area.plainInsets)
        .frame(width: area.input.width, height: area.input.height)
        .offset(x: area.input.minX, y: area.input.minY)
      if area.hasClear {
        clearButton(look: isDrawn, plain: isDrawn ? nil : area.plainClear, area: area.clear)
          .frame(width: area.clear.width, height: area.clear.height)
          .offset(x: area.clear.minX, y: area.clear.minY)
      }
    }
  }

  /// The field of iOS. While the skin draws the letters, it draws nothing: no text, no caret and no
  /// prompt, so only the typing and the keyboard are left to it. Its insertion point stays after
  /// the last letter, where the kit draws the caret.
  private func input(isDrawn: Bool, insets: UIEdgeInsets = .zero) -> some View {
    InputField(
      text: text, isFocused: $isFocused, isSecure: hidesLetters, keyboard: keyboard,
      label: label, drawsNothing: isDrawn, prompt: prompt,
      plainColor: UIColor(skin.color(.displayText)), textInsets: insets)
  }

  /// `plain` is the rectangle where the glyph of a plain control stands, and `area` is the area of
  /// the control, both from the top left corner of the picture of the field.
  @ViewBuilder
  private func clearButton(look: Bool, plain: CGRect? = nil, area: CGRect? = nil) -> some View {
    Button {
      text.wrappedValue = ""
    } label: {
      Group {
        if look {
          Color.clear
        } else if let plain, let area {
          Text(verbatim: "x")
            .frame(width: plain.width, height: plain.height)
            .offset(x: plain.midX - area.midX, y: plain.midY - area.midY)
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

/// The areas of a text field that answer a tap, in points from the top left corner of the picture
/// of the field: the area of the field of iOS and the area of the control that clears the text.
///
/// A field under the list has the rectangles of its places `list-tap-field` and `list-tap-clear`,
/// counted from the top left pixel of its window, so each edge is on the screen pixel that the rule
/// of the edges gives it. While the control that clears the text is on the screen, the area of the
/// field ends where the area of that control starts, so the two share no point. A field of a task
/// window has an area of `tap-min` high around its box, and a control of `tap-min` around the
/// middle of its picture. The field ends where that control starts.
@MainActor
struct FieldArea: Equatable {
  let input: CGRect
  let clear: CGRect
  /// Whether the control that clears the text is on the screen.
  let hasClear: Bool
  /// Where a plain field draws its text and its control, before the areas were (a box of the
  /// field, `tap-min` high at least, with a square control of `tap-min` at its end). The areas of
  /// the tap move and the plain look stays.
  let plainInput: CGRect
  let plainClear: CGRect

  init(art: FieldArt, grid: PixelGrid, pixel: Double, skin: any Skin) {
    let origin = grid.point(PixelPoint(art.rect.x, art.rect.y))
    hasClear = art.hasClear
    let minimum = PixelRule.tapMinPoints(pixel: pixel, in: skin)
    let plain = grid.rect(art.box).offsetBy(dx: -origin.x, dy: -origin.y)
    let plainHeight = max(plain.height, minimum)
    plainInput = CGRect(
      x: plain.minX, y: plain.midY - plainHeight / 2,
      width: art.hasClear ? plain.width - 4 - minimum : plain.width, height: plainHeight)
    plainClear = CGRect(
      x: plain.maxX - minimum, y: plain.midY - minimum / 2, width: minimum, height: minimum)
    if let field = art.tapRect, let control = art.tapClearRect {
      input = grid.rect(field).offsetBy(dx: -origin.x, dy: -origin.y)
      clear = grid.rect(control).offsetBy(dx: -origin.x, dy: -origin.y)
    } else {
      let tap = PixelRule.tapMinPoints(pixel: pixel, in: skin)
      let box = grid.rect(art.box).offsetBy(dx: -origin.x, dy: -origin.y)
      let picture = grid.rect(art.clearRect).offsetBy(dx: -origin.x, dy: -origin.y)
      let clearWidth = max(picture.width, tap)
      let clearHeight = max(picture.height, tap)
      let clearLeft = picture.midX - clearWidth / 2
      // The field of iOS ends where the control that clears the text starts, so a tap on the
      // control never reaches the field.
      let inputWidth = art.hasClear ? max(clearLeft - box.minX, tap) : box.width
      let inputHeight = max(box.height, tap)
      input = CGRect(
        x: box.minX, y: box.midY - inputHeight / 2, width: inputWidth, height: inputHeight)
      clear = CGRect(
        x: clearLeft, y: picture.midY - clearHeight / 2, width: clearWidth, height: clearHeight)
    }
  }
}

extension FieldArea {
  /// The space between the area of the field and the rectangle where a plain field draws its text.
  var plainInsets: UIEdgeInsets {
    UIEdgeInsets(
      top: plainInput.minY - input.minY, left: plainInput.minX - input.minX,
      bottom: input.maxY - plainInput.maxY, right: input.maxX - plainInput.maxX)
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
    Group {
      if art.hasLook {
        PixelSurface(
          drawing: PixelDrawing(width: art.rect.width, height: art.rect.height, ops: art.ops()))
      } else {
        Text(verbatim: text.isEmpty ? prompt : text)
          .foregroundStyle(skin.color(.displayText))
      }
    }
    .pixelPlaced(x: art.rect.x, y: art.rect.y)
    .accessibilityHidden(true)
  }
}
