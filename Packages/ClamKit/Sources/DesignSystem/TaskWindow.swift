import SwiftUI

/// The three task windows of `docs/design/skin.md`: sign in, add a book and About. Each has a top
/// picture with its own title. Sign in and add a book are as high as `task-height`.
public enum TaskWindowKind: Equatable, Sendable, CaseIterable {
  case signIn
  case addBook
  case about

  /// The top picture of the window.
  public var top: PictureName {
    switch self {
    case .signIn: .windowSignInTop
    case .addBook: .windowAddBookTop
    case .about: .windowAboutTop
    }
  }
}

/// What a task window draws and where its parts stand, in pixels of the look, over its own top
/// left corner. The numbers are `task-*` and `about-buttons` of `skin.md` and the places of
/// `docs/design/screens/kit.html`, board K17.
@MainActor
struct TaskWindowArt {
  /// The height of the About window and of the black panel in it: `skin.md` gives them in the
  /// text of `task-height` and `task-panel`, not as names.
  static let aboutHeight = 210
  static let aboutPanelHeight = 142
  /// The step from a line of the black panel to the next line (`skin.md`, `task-line`).
  static let lineStep = 13
  /// The text of a busy line starts this many pixels after the start of its mark (`task-busy`).
  static let busyIndent = 9

  let kind: TaskWindowKind
  let skin: any Skin

  private func pixels(_ name: NumberName) -> Int { Int(skin.number(name).value) }

  var width: Int { pixels(.windowWidth) }

  var height: Int { kind == .about ? Self.aboutHeight : pixels(.taskHeight) }

  var topHeight: Int { pixels(.taskTopHeight) }

  var bottomHeight: Int { pixels(.taskBottomHeight) }

  /// The black panel with the lines of text.
  var panel: PixelRect {
    let place = skin.place(.taskPanel)
    return PixelRect(
      place.start, place.top, place.width ?? 0,
      kind == .about ? Self.aboutPanelHeight : (place.height ?? 0))
  }

  /// The area of the square with the cross that closes the window.
  var closeRect: PixelRect {
    let place = skin.place(.taskClose)
    return PixelRect(place.start, place.top, place.width ?? 0, place.height ?? 0)
  }

  /// The top of the two actions.
  var actionsTop: Int {
    kind == .about ? skin.place(.aboutButtons).top : skin.place(.taskButtons).top
  }

  func lineAt(_ index: Int) -> PixelPoint {
    let place = skin.place(.taskLine)
    return PixelPoint(place.start, place.top + index * Self.lineStep)
  }

  /// The top left lamp of the busy mark of a line. `task-busy` gives it for the third line.
  func busyAt(_ index: Int) -> PixelPoint {
    let place = skin.place(.taskBusy)
    return PixelPoint(place.start, place.top + (index - 2) * Self.lineStep)
  }

  /// The face of the window under its top: the rows of its body, its bottom and the sunken black
  /// panel. A skin without pictures gets a plain box of the same size.
  func frame() -> [PixelOp] {
    var ops: [PixelOp] = []
    if skin.picture(.windowTaskBody) != nil, skin.picture(.windowTaskBottom) != nil {
      for row in topHeight..<(height - bottomHeight) {
        ops.append(
          .picture(.windowTaskBody, source: PixelRect(0, 0, width, 1), at: PixelPoint(0, row)))
      }
      ops.append(
        .picture(
          .windowTaskBottom, source: PixelRect(0, 0, width, bottomHeight),
          at: PixelPoint(0, height - bottomHeight)))
    } else {
      ops.append(.fill(PixelRect(0, topHeight, width, height - topHeight), .frameFace))
    }
    let x = panel.x
    let y = panel.y
    ops += [
      .fill(PixelRect(x - 1, y - 1, panel.width + 1, 1), .displayEdgeDark),
      .fill(PixelRect(x - 1, y, 1, panel.height + 1), .displayEdgeDark),
      .fill(PixelRect(x + panel.width, y, 1, panel.height), .displayEdgeLight),
      .fill(PixelRect(x, y + panel.height, panel.width + 1, 1), .displayEdgeLight),
      .fill(panel, .displayBack),
    ]
    return ops
  }
}

/// A task window (spec E-05, "The kit", Panel: "A task window is a panel of parts of the main
/// window, with its own title and with lines of text"): sign in, add a book and About. It has a
/// top with its own title, the face of the main window, a black panel with lines of text, a place
/// for a text field and two actions. The square with the cross in the top closes the window, on an
/// area of 44 by 44 points, with the label that the screen gives.
///
/// A line is a text, with the tone that says what it is, or a text with a busy mark. A line that
/// says what is wrong has the color `display-text-warn`. The screen gives each text and each
/// label. The piece stands at the top left corner of its window: the screen puts it with
/// `pixelPlaced`. A text field or another piece of the screen goes in `content`, over the window,
/// at its own place (`KitTextField` takes `task-field`).
public struct TaskWindow<Content: View>: View {
  /// A line of the black panel.
  public enum Line: Equatable, Sendable {
    /// What a line of text is: its color.
    public enum Tone: Equatable, Sendable {
      /// A text of the display.
      case plain
      /// The first line, in the color of the marked row.
      case marked
      /// A line that says what is wrong.
      case warn

      var color: ColorName {
        switch self {
        case .plain: .displayText
        case .marked: .displayTextMarked
        case .warn: .displayTextWarn
        }
      }
    }

    case text(String, tone: Tone)
    /// A text with the busy mark before it: two lamps that light in turn.
    case busy(String)
  }

  /// An action of the window: its text on the button, its label, whether it works and what it does.
  public struct Action {
    public let text: String
    public let label: String
    public let isEnabled: Bool
    public let perform: () -> Void

    public init(
      text: String, label: String, isEnabled: Bool = true, perform: @escaping () -> Void = {}
    ) {
      self.text = text
      self.label = label
      self.isEnabled = isEnabled
      self.perform = perform
    }
  }

  private let kind: TaskWindowKind
  private let heading: String
  private let closeLabel: String
  private let lines: [Line]
  private let leave: Action?
  private let proceed: Action?
  private let close: () -> Void
  private let content: Content

  @Environment(\.skin) private var skin
  @Environment(\.pictureGrid) private var grid
  @Environment(\.pixel) private var pixel
  @Environment(\.isEnabled) private var isEnabled

  /// `leave` is the action that leaves, at the start of the row, and `proceed` the action that goes
  /// on, at its end.
  public init(
    _ kind: TaskWindowKind, heading: String, closeLabel: String, lines: [Line],
    leave: Action? = nil, proceed: Action? = nil, close: @escaping () -> Void = {},
    @ViewBuilder content: () -> Content
  ) {
    self.kind = kind
    self.heading = heading
    self.closeLabel = closeLabel
    self.lines = lines
    self.leave = leave
    self.proceed = proceed
    self.close = close
    self.content = content()
  }

  public var body: some View {
    let art = TaskWindowArt(kind: kind, skin: skin)
    let size = grid.size(width: art.width, height: art.height)
    let tap = PixelRule.tapMinPoints(pixel: pixel, in: skin)
    let close = grid.rect(art.closeRect)
    let closeWidth = max(close.width, tap)
    let closeHeight = max(close.height, tap)
    ZStack(alignment: .topLeading) {
      PixelSurface(drawing: PixelDrawing(width: art.width, height: art.height, ops: art.frame()))
        .accessibilityHidden(true)
      TitleBar(kind.top, heading: heading)
      ForEach(Array(lines.enumerated()), id: \.offset) { index, line in
        lineView(line, at: index, art: art)
      }
      content
      if let leave { actionView(leave, end: .leaving, art: art) }
      if let proceed { actionView(proceed, end: .proceeding, art: art) }
      Button(action: self.close) {
        Group {
          if case .bitmap = skin.alphabet(.fontDisplay) {
            Color.clear
          } else {
            Text(verbatim: "x")
          }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
      }
      .buttonStyle(.plain)
      .frame(width: closeWidth, height: closeHeight)
      .fingerDown(in: CGSize(width: closeWidth, height: closeHeight), isEnabled: isEnabled)
      .offset(x: close.midX - closeWidth / 2, y: close.midY - closeHeight / 2)
      .accessibilityLabel(closeLabel)
    }
    .frame(width: size.width, height: size.height, alignment: .topLeading)
    .pixelPicture()
  }

  @ViewBuilder
  private func lineView(_ line: Line, at index: Int, art: TaskWindowArt) -> some View {
    let at = art.lineAt(index)
    let step = TaskWindowArt.lineStep
    switch line {
    case .text(let text, let tone):
      SpokenParagraph(
        lines: [text], label: text, font: .fontList, color: tone.color, lineStep: step
      )
      .pixelPlaced(x: at.x, y: at.y)
    case .busy(let text):
      BusyLamps(isRunning: true).pixelPlaced(x: art.busyAt(index).x, y: art.busyAt(index).y)
      SpokenParagraph(
        lines: [text], label: text, font: .fontList, color: .displayText, lineStep: step
      )
      .pixelPlaced(x: art.busyAt(index).x + TaskWindowArt.busyIndent, y: at.y)
    }
  }

  private func actionView(_ action: Action, end: KitButton.TaskEnd, art: TaskWindowArt)
    -> some View
  {
    KitButton(
      .taskAction(action.text, end: end, top: art.actionsTop), label: action.label,
      action: action.perform
    )
    .disabled(!action.isEnabled)
  }
}

extension TaskWindow where Content == EmptyView {
  public init(
    _ kind: TaskWindowKind, heading: String, closeLabel: String, lines: [Line],
    leave: Action? = nil, proceed: Action? = nil, close: @escaping () -> Void = {}
  ) {
    self.init(
      kind, heading: heading, closeLabel: closeLabel, lines: lines, leave: leave, proceed: proceed,
      close: close
    ) { EmptyView() }
  }
}
