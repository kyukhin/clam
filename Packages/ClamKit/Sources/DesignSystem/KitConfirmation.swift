import SwiftUI

/// What a confirmation draws and where its parts stand, in pixels of the look, over its own top
/// left corner. The numbers are `confirm-*` of `skin.md` and the places of
/// `docs/design/screens/kit.html`, board K10.
@MainActor
struct ConfirmationArt {
  /// The most pixels of a line of the text. `skin.md` has no name for it: the page breaks the lines
  /// of its two texts at this width (a line of 149 pixels stands, one of 155 does not).
  static let lineLimit = 150
  /// The space at each side of the text and of the actions, and the top of the title, of the text
  /// and the space under the actions.
  static let side = 10
  static let titleTop = 6
  static let textTop = 20
  static let actionsGap = 2
  static let bottom = 6
  /// The space between the two actions.
  static let actionStep = 8
  /// A confirmation has room for three lines of text at least.
  static let leastLines = 3

  let title: String
  let skin: any Skin
  /// The lines of the text, or nil when the skin has no bitmap letters for the alphabet of a list.
  let lines: [String]?

  init(title: String, text: String, skin: any Skin) {
    self.title = title
    self.skin = skin
    lines = TextWrap.lines(text, font: .fontList, limit: Self.lineLimit, in: skin)
  }

  private func pixels(_ name: NumberName) -> Int { Int(skin.number(name).value) }

  var width: Int { pixels(.confirmWidth) }

  /// The count of lines that the text has room for.
  var roomLines: Int { max(Self.leastLines, lines?.count ?? Self.leastLines) }

  /// The height: that of three lines of text, and a line more for each line over three.
  var height: Int { pixels(.confirmHeight) + (roomLines - Self.leastLines) * pixels(.confirmLine) }

  /// The first letter of the title, which stands in the middle of the width.
  var titleAt: PixelPoint {
    let titleWidth = skin.textWidth(title, font: .fontTitle) ?? 0
    return PixelPoint((width - titleWidth) / 2, Self.titleTop)
  }

  var textAt: PixelPoint { PixelPoint(Self.side, Self.textTop) }

  /// The top of the actions: under the room for the text.
  var actionsTop: Int { Self.textTop + roomLines * pixels(.confirmLine) + Self.actionsGap }

  /// The place of the first and of the second action.
  func actionAt(_ index: Int) -> PixelPoint {
    PixelPoint(Self.side + index * (pixels(.confirmButtonWidth) + Self.actionStep), actionsTop)
  }

  /// The three frames of the window: a dark line, a lit line inside it and the face.
  func frame() -> [PixelOp] {
    [
      .fill(PixelRect(0, 0, width, height), .confirmEdgeDark),
      .fill(PixelRect(1, 1, width - 2, height - 2), .confirmEdgeLight),
      .fill(PixelRect(2, 2, width - 4, height - 4), .confirmFace),
    ]
  }
}

/// A confirmation (spec E-05, "The kit", Confirmation): a title, a text and two actions. It is a
/// small window that the study does not have, in the letters and the buttons of the study. One
/// action can carry the mark of an action that removes something.
///
/// The screen gives the title as it must be written, the text and the labels. VoiceOver reads the
/// title as a heading, the whole text as one element and each action as a button. The piece
/// stands at its top left corner: the screen puts it with `pixelPlaced`.
public struct KitConfirmation: View {
  /// An action of a confirmation: its text on the button, its label and what it does. `removes`
  /// gives it the mark of an action that removes something.
  public struct Action {
    public let text: String
    public let label: String
    public let removes: Bool
    public let perform: () -> Void

    public init(
      text: String, label: String, removes: Bool = false, perform: @escaping () -> Void = {}
    ) {
      self.text = text
      self.label = label
      self.removes = removes
      self.perform = perform
    }
  }

  private let title: String
  private let text: String
  private let cancel: Action
  private let proceed: Action

  @Environment(\.skin) private var skin
  @Environment(\.displayScale) private var displayScale

  /// `cancel` is the action at the start, and `proceed` the action at the end.
  public init(title: String, text: String, cancel: Action, proceed: Action) {
    self.title = title
    self.text = text
    self.cancel = cancel
    self.proceed = proceed
  }

  public var body: some View {
    let art = ConfirmationArt(title: title, text: text, skin: skin)
    let grid = PixelGrid(pixel: skin.points(.pixel), scale: displayScale)
    let size = grid.size(width: art.width, height: art.height)
    ZStack(alignment: .topLeading) {
      PixelSurface(drawing: PixelDrawing(width: art.width, height: art.height, ops: art.frame()))
        .accessibilityHidden(true)
      SpokenParagraph(
        lines: [title], label: title, font: .fontTitle, color: .confirmTitle,
        lineStep: AlphabetName.fontTitle.letterRows, isHeading: true
      )
      .pixelPlaced(x: art.titleAt.x, y: art.titleAt.y)
      SpokenParagraph(
        lines: art.lines ?? [text], label: text, font: .fontList, color: .confirmText,
        lineStep: Int(skin.number(.confirmLine).value)
      )
      .pixelPlaced(x: art.textAt.x, y: art.textAt.y)
      button(cancel).pixelPlaced(x: art.actionAt(0).x, y: art.actionAt(0).y)
      button(proceed).pixelPlaced(x: art.actionAt(1).x, y: art.actionAt(1).y)
    }
    .frame(width: size.width, height: size.height, alignment: .topLeading)
  }

  private func button(_ action: Action) -> some View {
    KitButton(
      .text(action.text, removes: action.removes, width: .confirm), label: action.label,
      action: action.perform)
  }
}
