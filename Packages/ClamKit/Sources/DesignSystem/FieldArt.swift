import SwiftUI

/// What a text field of the kit draws, in each of its states, in pixels of the look over the
/// origin of its own rectangle: the black box with its edge, the prompt or the letters, the caret
/// and the control that clears the text. The places are those of `docs/design/skin.md`: `list-field*`
/// for the field under the list and `task-field*` for the field of a task window.
///
/// iOS holds the text and the keyboard, but the skin draws the letters, so the caret and the
/// scrolling of iOS do not fit the text. The field draws its own caret at the end of the text. A
/// text that is longer than the room shows its end, as iOS scrolls it, and the caret stays in view.
///
/// The edges and the caret are those of `docs/design/screens/kit.html`, boards K8 and K17.
@MainActor
struct FieldArt {
  /// The step from a hidden letter to the next one, the width of its square and its place under
  /// the top of a letter (`skin.md`, "Places": `task-field-text`).
  static let squareStep = 5
  static let squareSize = 3
  static let squareDrop = 2
  /// The height of the caret in pixels. It starts one pixel over the top of the letters.
  static let caretHeight = 8

  let style: KitTextField.Style
  let skin: any Skin
  let text: String
  let prompt: String
  let hidesLetters: Bool
  let hasKeyboard: Bool

  /// The black box, in the pixels of the window it stands in.
  let box: PixelRect
  /// The first letter of the text, and the control that clears it, in the same pixels.
  let textAt: PixelPoint
  let clearAt: PixelPoint
  /// The box and the line around it: the area the field draws. The field starts here.
  let rect: PixelRect

  init(
    _ style: KitTextField.Style, skin: any Skin, text: String, prompt: String,
    hidesLetters: Bool, hasKeyboard: Bool
  ) {
    self.style = style
    self.skin = skin
    self.text = text
    self.prompt = prompt
    self.hidesLetters = hidesLetters
    self.hasKeyboard = hasKeyboard
    let field: Place
    let first: Place
    let clear: Place
    switch style {
    case .list:
      field = skin.place(.listField)
      first = skin.place(.listFieldText)
      clear = skin.place(.listFieldClear)
    case .task:
      field = skin.place(.taskField)
      first = skin.place(.taskFieldText)
      clear = skin.place(.taskFieldClear)
    }
    box = PixelRect(field.start, field.top, field.width ?? 0, field.height ?? 0)
    textAt = PixelPoint(first.start, first.top)
    clearAt = PixelPoint(clear.start, clear.top)
    rect = PixelRect(box.x - 1, box.y - 1, box.width + 2, box.height + 2)
  }

  var size: PixelSize { PixelSize(width: rect.width, height: rect.height) }

  /// Whether the skin has the letters that the field is drawn with. Otherwise the field is the
  /// plain field of iOS.
  var hasLook: Bool {
    if case .bitmap = skin.alphabet(.fontDisplay) { return true }
    return false
  }

  /// The control that clears the text is there while the field has a text.
  var hasClear: Bool { !text.isEmpty }

  /// The pixels from the first letter to where the text and the caret must end: the control that
  /// clears the text, or the end of the box. The caret is a pixel wide and stands after the last
  /// letter, so it stays one pixel before that place.
  var room: Int { (hasClear ? clearAt.x : box.x + box.width) - textAt.x }

  /// The area of the field under the list that answers a tap, in the pixels of its window: the place
  /// `list-tap-field`. While the control that clears the text is on the screen, it ends where
  /// `list-tap-clear` starts. Nil for the field of a task window, whose area stands around its box.
  var tapRect: PixelRect? {
    guard style == .list else { return nil }
    let field = skin.place(.listTapField)
    let clear = skin.place(.listTapClear)
    return PixelRect(
      field.start, field.top, hasClear ? clear.start - field.start : field.width ?? 0,
      field.height ?? 0)
  }

  /// The area of the control that clears the text that answers a tap, in the pixels of its window:
  /// the place `list-tap-clear`. Nil for the field of a task window.
  var tapClearRect: PixelRect? {
    guard style == .list else { return nil }
    let clear = skin.place(.listTapClear)
    return PixelRect(clear.start, clear.top, clear.width ?? 0, clear.height ?? 0)
  }

  /// The area of the clear control in the pixels of the window.
  var clearRect: PixelRect {
    PixelRect(
      clearAt.x, clearAt.y, PictureName.iconClear.pixelSize.width,
      PictureName.iconClear.pixelSize.height)
  }

  // MARK: - What the text shows

  /// The end of the text that fits the room. A longer text shows its end, as iOS scrolls it.
  var shownText: String {
    var scalars = Array(text.unicodeScalars.suffix(max(room, 1)))
    while !scalars.isEmpty {
      let shown = String(String.UnicodeScalarView(scalars))
      let width =
        TextLayout(shown, font: .fontDisplay, touching: true, in: skin).map { $0.width + 1 } ?? 0
      if width < room { return shown }
      scalars.removeFirst()
    }
    return ""
  }

  /// The count of squares of a field that hides its letters: one for each letter, the last ones
  /// when they do not all fit.
  var squares: Int { min(text.unicodeScalars.count, (room - 1) / Self.squareStep) }

  /// Where the caret is: after the last letter, or one pixel before the first letter in an empty
  /// field.
  var caretX: Int {
    if text.isEmpty { return textAt.x - 1 }
    if hidesLetters { return textAt.x + Self.squareStep * squares }
    let width = TextLayout(shownText, font: .fontDisplay, touching: true, in: skin)?.width ?? 0
    return textAt.x + width + 1
  }

  // MARK: - The drawing

  /// The drawing of the field in its state.
  func ops() -> [PixelOp] {
    var ops: [PixelOp] = []
    ops += edge()
    if text.isEmpty {
      // The prompt stands one pixel later while the keyboard is on, next to the caret.
      let shift = hasKeyboard ? 1 : 0
      ops +=
        TextLayout(prompt.uppercased(), font: .fontDisplay, touching: true, in: skin)?
        .ops(at: PixelPoint(textAt.x + shift, textAt.y), color: .displayTextDim) ?? []
    } else if hidesLetters {
      for index in 0..<squares {
        ops.append(
          .fill(
            PixelRect(
              textAt.x + index * Self.squareStep, textAt.y + Self.squareDrop, Self.squareSize,
              Self.squareSize), .displayText))
      }
    } else {
      ops +=
        TextLayout(shownText, font: .fontDisplay, touching: true, in: skin)?
        .ops(at: textAt, color: .displayText) ?? []
    }
    if hasKeyboard {
      ops.append(.fill(PixelRect(caretX, textAt.y - 1, 1, Self.caretHeight), .displayText))
    }
    if hasClear {
      ops += flatOps(.iconClear, in: skin, at: clearAt, color: .displayText)
    }
    return ops.map { $0.moved(by: PixelPoint(-rect.x, -rect.y)) }
  }

  /// The box and the line around it. The field of a task window draws its own black box: with
  /// the keyboard a lit line, and without it the sunken line of a panel in a panel. The field
  /// under the list has its black box in the picture of the window, so it draws the lit line only.
  private func edge() -> [PixelOp] {
    let x = box.x
    let y = box.y
    let width = box.width
    let height = box.height
    switch style {
    case .task:
      if hasKeyboard {
        return [
          .fill(rect, .fieldEdgeFocus),
          .fill(box, .displayBack),
        ]
      }
      return [
        .fill(box, .displayBack),
        .fill(PixelRect(x - 1, y - 1, width + 1, 1), .displayEdgeDark),
        .fill(PixelRect(x - 1, y, 1, height + 1), .displayEdgeDark),
        .fill(PixelRect(x + width, y, 1, height), .displayEdgeLight),
        .fill(PixelRect(x, y + height, width + 1, 1), .displayEdgeLight),
      ]
    case .list:
      var ops: [PixelOp] = []
      if skin.picture(.windowListBottom) == nil { ops.append(.fill(box, .displayBack)) }
      if hasKeyboard {
        let edge = skin.place(.listFieldEdge)
        let left = edge.start
        let top = edge.top
        let wide = edge.width ?? 0
        let high = edge.height ?? 0
        ops += [
          .fill(PixelRect(left, top, wide, 1), .fieldEdgeFocus),
          .fill(PixelRect(left, top + high - 1, wide, 1), .fieldEdgeFocus),
          .fill(PixelRect(left, top, 1, high), .fieldEdgeFocus),
          .fill(PixelRect(left + wide - 1, top, 1, high), .fieldEdgeFocus),
        ]
      }
      return ops
    }
  }
}
