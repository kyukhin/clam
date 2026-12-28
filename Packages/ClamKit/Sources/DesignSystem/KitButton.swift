import SwiftUI

/// A button of the kit (spec E-05, "The kit", Button): a part of the picture of a window, or a
/// text. Its states are plain, pressed, disabled and on. The screen says whether the button can be
/// on, with `isOn`, and whether it works, with `.disabled(_:)`.
///
/// A button of a window stands over the picture of its window at the place the skin gives it, so it
/// is put inside a `Panel`. An action of a task window stands at its place the same way. A text
/// button has no window: the screen puts it with `pixelPlaced`.
///
/// The button answers a tap on an area of `tap-min` or more, which is 44 points, a whole count of
/// pixels of the look (`PixelRule.tapMinPixels`), whatever the size of what it draws: the area goes
/// over what is next to the button. Around its picture it stands in the middle of it. A button
/// under the list has the area of its place `list-tap-button-1`, `-2` or `-3` (`ButtonArea`).
/// VoiceOver reads `label` and the trait of a button, and reads a button that is on as selected. A
/// skin that has no picture or no letters for the button gets a plain box with `label` as its
/// text.
public struct KitButton: View {
  /// What the button draws.
  public enum Face: Equatable, Sendable {
    /// A button of the main window: its place in the row of `main-buttons` from 0, and the picture
    /// of its pressed state.
    case mainWindow(index: Int, glyph: PictureName)
    /// A button under the list with the text that its window picture has: its place from 0 and
    /// that text, in the letters of `font-button`. The state "plain" is the picture itself.
    case listOriginal(index: Int, text: String)
    /// A button under the list with a new text over its picture, in the letters of `font-button`.
    case listNew(index: Int, text: String)
    /// A button with a text in capital letters. `removes` makes it the button of an action that
    /// removes something.
    case text(String, removes: Bool, width: TextWidth)
    /// An action of a task window, with a text in capital letters, `top` pixels under the top of
    /// the window. The action that leaves is at the start of the row, and the action that goes on
    /// ends where the row ends. A button is 33 pixels wide at least (`docs/design/skin.md`,
    /// "Places": `task-buttons`).
    case taskAction(String, end: TaskEnd, top: Int)
  }

  /// The end of the row of a task window that an action stands at.
  public enum TaskEnd: Equatable, Sendable {
    /// The action that leaves, at the start of the row.
    case leaving
    /// The action that goes on, at the end of the row.
    case proceeding
  }

  /// The width of a button with a text.
  public enum TextWidth: Equatable, Sendable {
    /// The text and the space at each side of it.
    case fitsText
    /// The width of a button of a confirmation: the text stands in the middle.
    case confirm
  }

  private let face: Face
  private let label: String
  private let isOn: Bool?
  private let action: () -> Void

  @State private var isTouched = false
  @Environment(\.skin) private var skin
  @Environment(\.pixelGrid) private var grid
  @Environment(\.pixel) private var pixel
  @Environment(\.isEnabled) private var isEnabled
  @Environment(\.pressRecorder) private var recorder

  /// `isOn` is nil for a button that cannot be on.
  public init(_ face: Face, label: String, isOn: Bool? = nil, action: @escaping () -> Void = {}) {
    self.face = face
    self.label = label
    self.isOn = isOn
    self.action = action
  }

  public var body: some View {
    let art = ButtonArt(face, skin: skin)
    // A button of a window counts its pixels from the top left pixel of that window.
    let inner = grid.placed(at: art.origin ?? PixelPoint(0, 0))
    let size = inner.size(width: art.rect.width, height: art.rect.height)
    let origin = art.origin.map { grid.point($0) } ?? .zero
    let placement = ButtonArea(art: art, grid: grid, pixel: pixel, skin: skin)
    let area = placement.frame
    Button(action: {
      recorder?.reportTap()
      action()
    }) { EmptyView() }
    .buttonStyle(
      KitButtonStyle(
        art: art, label: label, isOn: isOn ?? false, isTouched: isTouched, size: size, area: area,
        look: placement.look)
    )
    .fingerDown($isTouched, in: area.size, isEnabled: isEnabled)
    // The button has the size of its area. It starts at the top left corner of the picture, and the
    // offset below puts it where its area starts.
    .frame(width: size.width, height: size.height, alignment: .topLeading)
    .environment(\.pixelOrigin, inner.origin)
    .offset(x: origin.x + area.minX, y: origin.y + area.minY)
    .accessibilityLabel(label)
    .accessibilityAddTraits(isOn == true ? .isSelected : [])
  }
}

/// The area of a button that answers a tap, in points from the top left corner of its picture. A
/// button under the list has the rectangle of its place `list-tap-button-1`, `-2` or `-3`, counted
/// from the top left pixel of its window, so each edge is on the screen pixel that the rule of the
/// edges gives it, and the areas of two neighbors meet at one edge and share no point. Each other
/// button has an area of `tap-min` around the middle of its picture, or its picture when that is
/// bigger.
///
/// `look` is the rectangle that the button draws on, in the same points. The area changes what
/// answers a tap and nothing else, so a picture stands on its own rectangle, and the plain box of
/// a skin with no picture keeps the size and the place that it had before the areas: `tap-min`
/// around the middle of the picture.
@MainActor
struct ButtonArea: Equatable {
  let frame: CGRect
  let look: CGRect

  init(art: ButtonArt, grid: PixelGrid, pixel: Double, skin: any Skin) {
    let origin = art.origin ?? PixelPoint(0, 0)
    let corner = grid.point(origin)
    let size = grid.placed(at: origin).size(width: art.rect.width, height: art.rect.height)
    let tap = PixelRule.tapMinPoints(pixel: pixel, in: skin)
    let width = max(size.width, tap)
    let height = max(size.height, tap)
    let minimum = CGRect(
      x: (size.width - width) / 2, y: (size.height - height) / 2, width: width, height: height)
    if let place = art.tapRect {
      frame = grid.rect(place).offsetBy(dx: -corner.x, dy: -corner.y)
    } else {
      frame = minimum
    }
    look = art.hasLook ? CGRect(origin: .zero, size: size) : minimum
  }
}

private struct KitButtonStyle: ButtonStyle {
  let art: ButtonArt
  let label: String
  let isOn: Bool
  /// Whether a finger is on the button from its touch. `configuration.isPressed` is late in a scroll
  /// view, so the look follows the finger itself (`FingerDown`).
  let isTouched: Bool
  let size: CGSize
  /// The area that answers a tap, in points from the top left corner of the picture.
  let area: CGRect
  /// The rectangle that the button draws on, in points from the same corner.
  let look: CGRect

  func makeBody(configuration: Configuration) -> some View {
    EnabledLook(
      art: art, label: label, isOn: isOn, isPressed: configuration.isPressed || isTouched,
      size: size
    )
    .frame(width: look.width, height: look.height)
    .offset(x: look.minX - area.minX, y: look.minY - area.minY)
    .frame(width: area.width, height: area.height, alignment: .topLeading)
    .contentShape(Rectangle())
  }

  /// Reads whether the button works from the environment, which a style cannot read by itself.
  private struct EnabledLook: View {
    let art: ButtonArt
    let label: String
    let isOn: Bool
    let isPressed: Bool
    let size: CGSize

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.pressRecorder) private var recorder

    var body: some View {
      // A button that does not work shows no pressed look, whatever touches it.
      let isShown = isPressed && isEnabled
      ButtonLook(
        art: art, label: label, isPressed: isShown, isOn: isOn, isEnabled: isEnabled, size: size
      )
      .reportPressedLook(isShown, to: recorder)
    }
  }
}

/// A button in one state: what the kit draws, or a plain box with the label where the skin has no
/// look for the button. Both `KitButton` and `KitButtonSample` draw it.
struct ButtonLook: View {
  let art: ButtonArt
  let label: String
  let isPressed: Bool
  let isOn: Bool
  let isEnabled: Bool
  let size: CGSize

  @Environment(\.skin) private var skin

  var body: some View {
    if art.hasLook {
      PixelSurface(
        drawing: PixelDrawing(
          width: art.rect.width, height: art.rect.height,
          ops: art.ops(isPressed: isPressed, isOn: isOn, isEnabled: isEnabled))
      )
      .frame(width: size.width, height: size.height, alignment: .topLeading)
    } else {
      Text(verbatim: label)
        .foregroundStyle(skin.color(isEnabled ? .buttonText : .buttonTextDisabled))
        .minimumScaleFactor(0.5)
        .lineLimit(2)
        .padding(2)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(skin.color(fill))
    }
  }

  private var fill: ColorName {
    if case .text(_, true, _) = art.face { return .dangerFace }
    return isPressed || isOn ? .buttonFacePressed : .buttonFace
  }
}

/// A button in a state, as a picture and nothing more: it answers no tap and VoiceOver does not
/// read it. The kit gallery draws the states that a finger holds for a moment, such as a button
/// under the finger, with it. A screen uses `KitButton`.
public struct KitButtonSample: View {
  /// The state to draw.
  public enum State: Equatable, Sendable {
    case plain
    case pressed
    case on
    case disabled
  }

  private let face: KitButton.Face
  private let label: String
  private let state: State

  @Environment(\.skin) private var skin
  @Environment(\.pixelGrid) private var grid

  public init(_ face: KitButton.Face, label: String, state: State) {
    self.face = face
    self.label = label
    self.state = state
  }

  public var body: some View {
    let art = ButtonArt(face, skin: skin)
    let inner = grid.placed(at: art.origin ?? PixelPoint(0, 0))
    let size = inner.size(width: art.rect.width, height: art.rect.height)
    let origin = art.origin.map { grid.point($0) } ?? .zero
    ButtonLook(
      art: art, label: label, isPressed: state == .pressed, isOn: state == .on,
      isEnabled: state != .disabled, size: size
    )
    .frame(width: size.width, height: size.height)
    .environment(\.pixelOrigin, inner.origin)
    .offset(x: origin.x, y: origin.y)
    .accessibilityHidden(true)
  }
}
