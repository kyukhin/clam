import SwiftUI

/// What a message draws and where its parts stand, in pixels of the look, over the top left corner
/// of the place of the rows of a list (`list-rows`). The numbers are those of `skin.md`
/// (`message-*`) and the lines of `docs/design/screens/kit.html`, board K9.
@MainActor
struct MessageArt {
  /// The most pixels of a line of text. `skin.md` has no name for it: the pages break the lines of
  /// the same texts at this width (K9 of `kit.html`, L3 and L4 of `library.html`), so a line of 173
  /// pixels stands and one of 175 does not.
  static let lineLimit = 174
  /// The space that the busy mark takes before the text: the mark, and the space after it.
  static let busyIndent = 12
  /// The mark stands this many pixels under the top of the first line.
  static let busyDrop = 3

  let text: String
  let isBusy: Bool
  let hasAction: Bool
  let skin: any Skin

  /// The lines of the text, or nil when the skin has no bitmap letters for the alphabet of a list.
  let lines: [String]?

  init(text: String, isBusy: Bool, hasAction: Bool, skin: any Skin) {
    self.text = text
    self.isBusy = isBusy
    self.hasAction = hasAction
    self.skin = skin
    lines = TextWrap.lines(
      text, font: .fontList, limit: Self.lineLimit - (isBusy ? Self.busyIndent : 0), in: skin)
  }

  private func pixels(_ name: NumberName) -> Int { Int(skin.number(name).value) }

  var lineCount: Int { lines?.count ?? 1 }

  /// The first letter of the text.
  var textAt: PixelPoint {
    PixelPoint(
      pixels(.messagePaddingSide) + (isBusy ? Self.busyIndent : 0), pixels(.messagePaddingTop))
  }

  /// The top left lamp of the busy mark.
  var busyAt: PixelPoint {
    PixelPoint(pixels(.messagePaddingSide), pixels(.messagePaddingTop) + Self.busyDrop)
  }

  /// The top left corner of the action: under the last line, a gap lower.
  var actionAt: PixelPoint {
    PixelPoint(
      pixels(.messagePaddingSide),
      pixels(.messagePaddingTop) + lineCount * pixels(.messageLine) + pixels(.messageGap))
  }

  /// The width is the width of the rows of a list. The height ends with the action, or with the
  /// last line.
  var size: PixelSize {
    let rows = skin.place(.listRows).width ?? 0
    let top = pixels(.messagePaddingTop) + lineCount * pixels(.messageLine)
    let action = hasAction ? pixels(.messageGap) + pixels(.buttonHeight) : 0
    return PixelSize(width: rows, height: top + action)
  }
}

/// A message (spec E-05, "The kit", Message): a text of up to three sentences that stands in the
/// place of the rows of a list. It can have an action, which is a button with a text, and a busy
/// mark. The screen gives the text and the label of the action.
///
/// VoiceOver reads the whole text as one element, and the action as a button. The piece stands
/// at the top left corner of the place of the rows: the screen puts it with `pixelPlaced`.
public struct KitMessage: View {
  /// The action of a message: its text on the button, its label and what it does.
  public struct Action {
    public let text: String
    public let label: String
    public let perform: () -> Void

    public init(text: String, label: String, perform: @escaping () -> Void = {}) {
      self.text = text
      self.label = label
      self.perform = perform
    }
  }

  private let text: String
  private let isBusy: Bool
  private let action: Action?

  @Environment(\.skin) private var skin
  @Environment(\.displayScale) private var displayScale

  public init(_ text: String, isBusy: Bool = false, action: Action? = nil) {
    self.text = text
    self.isBusy = isBusy
    self.action = action
  }

  public var body: some View {
    let art = MessageArt(text: text, isBusy: isBusy, hasAction: action != nil, skin: skin)
    let grid = PixelGrid(pixel: skin.points(.pixel), scale: displayScale)
    let size = grid.size(width: art.size.width, height: art.size.height)
    ZStack(alignment: .topLeading) {
      if let lines = art.lines {
        SpokenParagraph(
          lines: lines, label: text, font: .fontList, color: .displayText,
          lineStep: Int(skin.number(.messageLine).value)
        )
        .pixelPlaced(x: art.textAt.x, y: art.textAt.y)
      } else {
        Text(verbatim: text).foregroundStyle(skin.color(.displayText))
      }
      if isBusy {
        BusyLamps(isRunning: true).pixelPlaced(x: art.busyAt.x, y: art.busyAt.y)
      }
      if let action {
        KitButton(
          .text(action.text, removes: false, width: .fitsText), label: action.label,
          action: action.perform
        )
        .pixelPlaced(x: art.actionAt.x, y: art.actionAt.y)
      }
    }
    .frame(width: size.width, height: size.height, alignment: .topLeading)
  }
}
