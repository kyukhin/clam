import SwiftUI

/// What a button of the kit draws, in each of its states, in pixels of the look over the origin of
/// its own rectangle. The pictures of the window already hold a plain button, so a button of a
/// window draws nothing in that state; each other state draws over the picture. A button with a
/// text of its own draws all of its face.
///
/// The edges of each state are those of `docs/design/screens/kit.html`, board K6.
@MainActor
struct ButtonArt {
  /// The step from a button of the main window to the next one, in pixels (`skin.md`, "Places").
  static let mainStep = 23
  /// The step from a button under the list to the next one, in pixels.
  static let listStep = 29
  /// The least width of an action of a task window, in pixels: 33, whatever `pixel` is
  /// (`docs/design/skin.md`, "Places": `task-buttons`).
  static let taskActionLeastWidth = 33
  /// The word that starts at the start of `list-button-text` and is not put in the middle.
  static let addWord = "add"

  let face: KitButton.Face
  let skin: any Skin

  /// The rectangle of the button, in the pixels of the window it stands in, or from the top left
  /// of its surface for a text button, which has no window.
  let rect: PixelRect
  /// The picture of the window that the button stands in, if it stands in one.
  let window: PictureName?

  private let text: TextLayout?
  private let textStart: Int
  private let textTop: Int
  private let glyphAt: PixelPoint?

  init(_ face: KitButton.Face, skin: any Skin) {
    self.face = face
    self.skin = skin
    let padding = Int(skin.number(.buttonPaddingSide).value)
    switch face {
    case .mainWindow(let index, _):
      let place = skin.place(.mainButtons)
      rect = PixelRect(
        place.start + Self.mainStep * index, place.top, place.width ?? 0, place.height ?? 0)
      window = .windowMain
      text = nil
      textStart = 0
      textTop = 0
      let picture = skin.place(.mainButtonPicture)
      // The picture of the third button starts one pixel earlier (`skin.md`, "Places").
      glyphAt = PixelPoint(picture.start - (index == 2 ? 1 : 0), picture.top)
    case .listOriginal(let index, let label), .listNew(let index, let label):
      let place = skin.place(.listButtons)
      rect = PixelRect(
        place.start + Self.listStep * index, place.top, place.width ?? 0, place.height ?? 0)
      window = .windowListBottom
      let laid = TextLayout(label, font: .fontButton, in: skin)
      text = laid
      // The text stands in the middle of the button, a pixel to the left when the room is odd:
      // `SORT` starts 3 pixels from the button and `REm` 4. The one exception is `add`, which starts
      // at 3, as ADD does in the picture of the window (`skin.md`, "Places": `list-button-text`).
      let textPlace = skin.place(.listButtonText)
      textStart =
        label == Self.addWord
        ? textPlace.start : laid.map { ((place.width ?? 0) - $0.width) / 2 } ?? 0
      textTop = textPlace.top
      glyphAt = nil
    case .taskAction(let label, let end, let top):
      let laid = TextLayout(label.uppercased(), font: .fontDisplay, in: skin)
      text = laid
      let height = Int(skin.number(.buttonHeight).value)
      let wide = max((laid?.width ?? 0) + 2 * padding, Self.taskActionLeastWidth)
      let start = skin.place(.taskButtons).start
      let left = end == .leaving ? start : Int(skin.number(.windowWidth).value) - start - wide
      rect = PixelRect(left, top, wide, height)
      window = nil
      textStart = (wide - (laid?.width ?? 0)) / 2
      textTop = (height - (AlphabetName.fontDisplay.letterRows - 1) + 1) / 2
      glyphAt = nil
    case .text(let label, _, let width):
      let laid = TextLayout(label.uppercased(), font: .fontDisplay, in: skin)
      text = laid
      let height = Int(skin.number(.buttonHeight).value)
      let wide: Int
      switch width {
      case .fitsText: wide = (laid?.width ?? 0) + 2 * padding
      case .confirm: wide = Int(skin.number(.confirmButtonWidth).value)
      }
      rect = PixelRect(0, 0, wide, height)
      window = nil
      switch width {
      case .fitsText: textStart = padding
      case .confirm: textStart = (wide - (laid?.width ?? 0)) / 2
      }
      // The letters have the rows of the line and one under it; the text stands so that the line
      // is in the middle of the button.
      textTop = (height - (AlphabetName.fontDisplay.letterRows - 1) + 1) / 2
      glyphAt = nil
    }
  }

  var size: PixelSize { PixelSize(width: rect.width, height: rect.height) }

  /// The area of a button under the list that answers a tap, in the pixels of its window: the place
  /// `list-tap-button-1`, `-2` or `-3` of the index of the button (`docs/design/skin.md`, "Places").
  /// Nil for each other button, whose area stands around its picture (`ButtonArea`).
  var tapRect: PixelRect? {
    switch face {
    case .listOriginal(let index, _), .listNew(let index, _):
      let names: [PlaceName] = [.listTapButton1, .listTapButton2, .listTapButton3]
      guard names.indices.contains(index) else { return nil }
      let place = skin.place(names[index])
      return PixelRect(place.start, place.top, place.width ?? 0, place.height ?? 0)
    case .mainWindow, .text, .taskAction:
      return nil
    }
  }

  /// Where the button starts in its window, or nil for a text button, which has no window.
  var origin: PixelPoint? {
    if case .taskAction = face { return PixelPoint(rect.x, rect.y) }
    return window == nil ? nil : PixelPoint(rect.x, rect.y)
  }

  /// Whether the skin has the pictures and the letters that this button is drawn with.
  var hasLook: Bool {
    if let window { return skin.picture(window) != nil }
    if case .bitmap = skin.alphabet(.fontDisplay) { return true }
    return false
  }

  // MARK: - The states

  /// The drawing of a state, over the origin of the rectangle of the button.
  func ops(isPressed: Bool, isOn: Bool, isEnabled: Bool) -> [PixelOp] {
    let shift = isPressed || isOn ? Int(skin.number(.pressShift).value) : 0
    let width = rect.width
    let height = rect.height
    switch face {
    case .mainWindow(_, let glyph):
      guard let glyphAt else { return [] }
      if !isEnabled {
        var ops: [PixelOp] = [.fill(PixelRect(2, 2, width - 5, height - 4), .buttonFace)]
        ops += flat(glyph, at: glyphAt, color: .buttonTextDisabled)
        return ops
      }
      guard isPressed || isOn else { return [] }
      var ops = Self.pressedIn(
        width: width, height: height, face: isPressed ? .buttonFacePressed : .buttonFace)
      ops.append(
        .picture(
          glyph, source: PixelRect(0, 0, glyph.pixelSize.width, glyph.pixelSize.height),
          at: PixelPoint(glyphAt.x + shift, glyphAt.y + shift)))
      return ops
    case .listOriginal:
      if !isEnabled {
        return [.fill(PixelRect(2, 2, width - 5, height - 4), .buttonFace)]
          + word(at: 0, color: .buttonTextDisabled)
      }
      guard isPressed || isOn else { return [] }
      return Self.pressedIn(
        width: width, height: height, face: isPressed ? .buttonFacePressed : .buttonFace)
        + word(at: shift, color: .buttonText)
    case .listNew:
      if isPressed || isOn, isEnabled {
        return Self.pressedIn(
          width: width, height: height, face: isPressed ? .buttonFacePressed : .buttonFace)
          + word(at: shift, color: .buttonText)
      }
      let back = skin.place(.listButtonBack)
      return [
        .fill(
          PixelRect(back.start, back.top, back.width ?? 0, back.height ?? 0), .listButtonFace)
      ] + word(at: 0, color: isEnabled ? .buttonText : .buttonTextDisabled)
    case .text(_, let removes, _):
      return textButtonOps(
        removes: removes, shift: shift, isPressed: isPressed, isOn: isOn, isEnabled: isEnabled)
    case .taskAction:
      return textButtonOps(
        removes: false, shift: shift, isPressed: isPressed, isOn: isOn, isEnabled: isEnabled)
    }
  }

  /// A button with a text of its own.
  private func textButtonOps(
    removes: Bool, shift: Int, isPressed: Bool, isOn: Bool, isEnabled: Bool
  ) -> [PixelOp] {
    let width = rect.width
    let height = rect.height
    var ops: [PixelOp]
    if isPressed || isOn, isEnabled, !removes {
      ops = Self.pressedIn(
        width: width, height: height, face: isPressed ? .buttonFacePressed : .buttonFace)
    } else {
      ops =
        removes
        ? Self.removing(width: width, height: height) : Self.raised(width: width, height: height)
    }
    let color: ColorName = removes ? .dangerText : (isEnabled ? .buttonText : .buttonTextDisabled)
    return ops + word(at: isEnabled ? shift : 0, color: color)
  }

  /// The text of the button, `shift` pixels right and down of its place.
  private func word(at shift: Int, color: ColorName) -> [PixelOp] {
    text?.ops(at: PixelPoint(textStart + shift, textTop + shift), color: color) ?? []
  }

  /// The silhouette of a picture, in one color: each painted pixel of the picture.
  private func flat(_ name: PictureName, at: PixelPoint, color: ColorName) -> [PixelOp] {
    flatOps(name, in: skin, at: at, color: color)
  }

  // MARK: - The edges

  /// A button pressed in, under the finger or on: a face, a dark line over it and before it, and
  /// the lit lines after it and under it.
  static func pressedIn(width: Int, height: Int, face: ColorName) -> [PixelOp] {
    [
      .fill(PixelRect(0, 0, width, height), face),
      .fill(PixelRect(0, 0, width, 1), .buttonDark),
      .fill(PixelRect(0, 0, 1, height), .buttonDark),
      .fill(PixelRect(1, 1, width - 2, 1), .buttonShade),
      .fill(PixelRect(1, 1, 1, height - 2), .buttonShade),
      .fill(PixelRect(width - 1, 1, 1, height - 1), .buttonLight),
      .fill(PixelRect(1, height - 1, width - 1, 1), .buttonLight),
      .fill(PixelRect(width - 2, 2, 1, height - 3), .buttonEdge),
      .fill(PixelRect(2, height - 2, width - 3, 1), .buttonEdge),
    ]
  }

  /// A button with a text, not pressed: the face with its lit and shaded edges and its corners.
  static func raised(width: Int, height: Int) -> [PixelOp] {
    [
      .fill(PixelRect(0, 0, width, height), .buttonFace),
      .fill(PixelRect(0, 0, width - 1, 1), .buttonEdge),
      .fill(PixelRect(width - 1, 0, 1, 1), .buttonCorner),
      .fill(PixelRect(0, 1, 1, height - 2), .buttonEdge),
      .fill(PixelRect(1, 1, width - 3, 1), .buttonLight),
      .fill(PixelRect(1, 2, 1, height - 4), .buttonLight),
      .fill(PixelRect(width - 2, 1, 1, 1), .buttonEdge),
      .fill(PixelRect(width - 1, 1, 1, 1), .buttonCornerDark),
      .fill(PixelRect(width - 3, 2, 1, height - 4), .buttonEdge),
      .fill(PixelRect(width - 2, 2, 1, height - 3), .buttonShade),
      .fill(PixelRect(width - 1, 2, 1, height - 2), .buttonDark),
      .fill(PixelRect(2, height - 3, width - 5, 1), .buttonEdge),
      .fill(PixelRect(1, height - 2, 1, 1), .buttonEdge),
      .fill(PixelRect(2, height - 2, 1, 1), .buttonCorner),
      .fill(PixelRect(3, height - 2, width - 5, 1), .buttonShade),
      .fill(PixelRect(0, height - 1, 1, 1), .buttonCorner),
      .fill(PixelRect(1, height - 1, 1, 1), .buttonCornerDark),
      .fill(PixelRect(2, height - 1, width - 3, 1), .buttonDark),
    ]
  }

  /// The button of an action that removes something: the six `danger` colors.
  static func removing(width: Int, height: Int) -> [PixelOp] {
    [
      .fill(PixelRect(0, 0, width, height), .dangerFace),
      .fill(PixelRect(0, 0, width - 1, 1), .dangerEdge),
      .fill(PixelRect(0, 1, 1, height - 2), .dangerEdge),
      .fill(PixelRect(1, 1, width - 3, 1), .dangerLight),
      .fill(PixelRect(1, 2, 1, height - 4), .dangerLight),
      .fill(PixelRect(width - 2, 2, 1, height - 3), .dangerShade),
      .fill(PixelRect(width - 1, 1, 1, height - 1), .dangerDark),
      .fill(PixelRect(2, height - 2, width - 4, 1), .dangerShade),
      .fill(PixelRect(1, height - 1, width - 1, 1), .dangerDark),
    ]
  }
}
