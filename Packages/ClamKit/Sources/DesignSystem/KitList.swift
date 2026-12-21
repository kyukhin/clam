import SwiftUI

/// What the sides of a list window draw and where its thumb stands, in pixels of the look over the
/// top left corner of the window, from the top of the place of the rows. The lines of the frame are
/// those of `docs/design/screens/kit.html`, board K5: `skin.md` has no names for their widths.
@MainActor
struct ListArt {
  let skin: any Skin
  /// The height of the place of the rows in pixels.
  let rowsHeight: Int

  /// The lines of the frame at each side of the rows: where each starts, its width and its color.
  private static let sides: [(Int, Int, ColorName)] = [
    (0, 1, .frameDark), (1, 1, .frameLight), (2, 4, .frameDark), (6, 1, .frameLight),
    (7, 3, .frameFace), (10, 1, .frameDark),
    (256, 1, .frameLight), (257, 3, .frameFace), (260, 1, .frameDark), (261, 6, .frameFace),
    (267, 1, .frameLight), (268, 3, .frameFace), (271, 1, .frameLight), (272, 2, .frameFace),
    (274, 1, .frameDark),
  ]

  init(skin: any Skin, rowsHeight: Int) {
    self.skin = skin
    self.rowsHeight = rowsHeight
  }

  var width: Int { Int(skin.number(.windowWidth).value) }

  /// The place of the rows: its start and its width.
  var rows: (start: Int, width: Int) {
    let place = skin.place(.listRows)
    return (place.start, place.width ?? 0)
  }

  var thumbStart: Int { skin.place(.listThumb).start }

  /// The place of the top left pixel of the thumb in pixels of the window. From side to side the
  /// thumb is on the grid of the window, so its columns count from `thumbStart`. From top to bottom
  /// it is a picture: its rows count from its own top, at any place.
  var thumbOrigin: PixelPoint { PixelPoint(thumbStart, 0) }

  /// The size of the thumb: the size of its picture.
  var thumbSize: PixelSize { PictureName.thumbList.pixelSize }

  /// The frame at the sides and the black back of the rows.
  var frame: [PixelOp] {
    var ops: [PixelOp] = Self.sides.map { start, width, color in
      .fill(PixelRect(start, 0, width, rowsHeight), color)
    }
    ops.append(.fill(PixelRect(rows.start, 0, rows.width, rowsHeight), .displayBack))
    return ops
  }

  /// The thumb with its top left pixel at `at`: the picture, or a plain box where the skin has no
  /// picture.
  func thumb(at: PixelPoint) -> [PixelOp] {
    let size = thumbSize
    if skin.picture(.thumbList) != nil {
      return [.picture(.thumbList, source: PixelRect(0, 0, size.width, size.height), at: at)]
    }
    return [.fill(PixelRect(at.x, at.y, size.width, size.height), .frameLight)]
  }
}

/// The thumb of a list window, drawn at its place. `top` is the top of the thumb in screen pixels
/// from the top of the rows, as `ListThumb.place` gives it. The thumb is one picture, so it counts
/// its rows from its own top at each place. Only its columns stand on the grid of the window: its
/// origin is the start of its column and the top of its own picture. The thumb is a view of its own
/// so that a test can render it at a place, as a render of a scroll view has no offset.
struct ListThumbView: View {
  let art: ListArt
  /// The top of the thumb in screen pixels from the top of the rows.
  let top: Int

  @Environment(\.pictureGrid) private var grid

  var body: some View {
    let size = art.thumbSize
    PixelSurface(
      drawing: PixelDrawing(
        width: size.width, height: size.height, ops: art.thumb(at: PixelPoint(0, 0)))
    )
    .environment(\.pixelOrigin, art.thumbOrigin)
    .offset(
      x: grid.edge(art.thumbStart), y: grid.scale > 0 ? CGFloat(top) / CGFloat(grid.scale) : 0
    )
    .allowsHitTesting(false)
    .accessibilityHidden(true)
  }
}

/// What a row does for VoiceOver besides a tap: a name and what it performs.
public struct KitRowAction {
  public let name: String
  public let perform: () -> Void

  public init(_ name: String, perform: @escaping () -> Void) {
    self.name = name
    self.perform = perform
  }
}

/// A list of rows (spec E-05, "The kit", List and row): the rows in the black place of a list
/// window, between its two sides, with a thumb at the side. It stands from the top of the place of
/// the rows, so it is put under the top of its window and over the bottom of it.
///
/// - The list builds a row when the row comes on the screen: a list of 3,000 rows holds the rows of
///   the screen and two more at each side (`ListWindow`). Each row is `row-height` pixels high and
///   as wide as the place of the rows. A row is a picture for the rule of the edges, so each row is
///   the same count of screen pixels high: 90, 141 and 158 at 375, 393 and 440 points wide. A list
///   moves by whole screen pixels.
/// - The thumb follows the list and answers no finger. A list with no row out of the screen has no
///   thumb.
/// - A row is plain, marked or under the finger. The screen says which rows are marked (a list has
///   one marked row, a page that draws two lists in one has two), and a row under the finger is a
///   tap that has not ended. VoiceOver reads a row as one element with the label of its content,
///   the trait of a button, the state "selected" for the marked row and the actions that the
///   screen gives.
///
/// `rowsHeight` is the height of the place of the rows in points. The place of the rows is a count
/// of screen pixels high, so the list takes the height down to a whole screen pixel: the rows take
/// the spare height of their window (`docs/design/skin.md`, "The phones").
///
/// `held` draws the rows of the set as rows under the finger and as nothing more: they answer no
/// tap and VoiceOver does not read them. The kit gallery draws a row under the finger with it.
/// `initialRow` is the row at the top of the list when it comes on the screen.
public struct KitList: View {
  private let rowCount: Int
  private let rowsHeight: CGFloat
  private let marked: Set<Int>
  private let held: Set<Int>
  private let initialRow: Int
  private let row: (Int) -> KitRowContent
  private let identifier: (Int) -> String?
  private let actions: (Int) -> [KitRowAction]
  private let select: (Int) -> Void

  @State private var firstRow: Int
  @State private var thumbTop: Int?
  @State private var position = ScrollPosition()
  @Environment(\.skin) private var skin
  @Environment(\.pictureGrid) private var grid

  /// `rowsHeight` is the height of the place of the rows in points.
  public init(
    rowCount: Int, rowsHeight: CGFloat, marked: Set<Int> = [], held: Set<Int> = [],
    initialRow: Int = 0,
    row: @escaping (Int) -> KitRowContent, identifier: @escaping (Int) -> String? = { _ in nil },
    actions: @escaping (Int) -> [KitRowAction] = { _ in [] },
    select: @escaping (Int) -> Void = { _ in }
  ) {
    self.rowCount = rowCount
    self.rowsHeight = rowsHeight
    self.marked = marked
    self.held = held
    self.initialRow = initialRow
    self.row = row
    self.identifier = identifier
    self.actions = actions
    self.select = select
    _firstRow = State(initialValue: initialRow)
  }

  public var body: some View {
    let rowPixels = Int(skin.number(.rowHeight).value)
    let rowHeight = grid.edge(rowPixels)
    let viewport =
      grid.scale > 0
      ? CGFloat(ListThumb.rowsScreenHeight(points: rowsHeight, scale: grid.scale))
        / CGFloat(grid.scale)
      : 0
    // The pixels of the look that cover the place of the rows: the part of the last one that is out
    // of the place is cut. A stage of width 0 has `pixel` 0 and no row height: nothing is covered,
    // and nothing divides.
    let coverPixels = grid.pixel > 0 ? Int((Double(viewport) / grid.pixel).rounded(.up)) : 0
    let art = ListArt(skin: skin, rowsHeight: coverPixels)
    let rows = art.rows
    let rowsX = grid.edge(rows.start)
    let rowsWidth = grid.edge(rows.start + rows.width) - rowsX
    let built = ListWindow.rows(
      first: firstRow, viewport: Double(viewport), rowHeight: Double(rowHeight), count: rowCount)
    let thumbPixels = art.thumbSize.height
    ZStack(alignment: .topLeading) {
      PixelSurface(
        drawing: PixelDrawing(width: art.width, height: coverPixels, ops: art.frame)
      )
      ScrollView {
        ZStack(alignment: .topLeading) {
          ForEach(built, id: \.self) { index in
            rowView(index, height: rowHeight, width: rowsWidth)
              .offset(y: CGFloat(index) * rowHeight)
          }
        }
        .frame(
          width: rowsWidth, height: CGFloat(rowCount) * rowHeight, alignment: .topLeading)
      }
      .scrollIndicators(.hidden)
      .scrollPosition($position)
      .onScrollGeometryChange(for: Int.self) { geometry in
        ListWindow.firstRow(
          offset: Double(geometry.contentOffset.y), rowHeight: Double(rowHeight), count: rowCount)
      } action: { _, first in
        firstRow = first
      }
      .onScrollGeometryChange(for: Int.self) { geometry in
        ListThumb.place(
          grid: grid, rowCount: rowCount, rowPixels: rowPixels, thumbPixels: thumbPixels,
          rowsHeight: rowsHeight, offset: Double(geometry.contentOffset.y))?.top ?? -1
      } action: { _, top in
        thumbTop = top < 0 ? nil : top
      }
      .frame(width: rowsWidth, height: viewport)
      .offset(x: rowsX)
      if let thumbTop {
        ListThumbView(art: art, top: thumbTop)
      }
    }
    .frame(width: grid.edge(art.width), height: viewport, alignment: .topLeading)
    .clipped()
    .pixelPicture()
    .onAppear {
      if initialRow > 0 { position.scrollTo(y: CGFloat(initialRow) * rowHeight) }
    }
  }

  @ViewBuilder
  private func rowView(_ index: Int, height: CGFloat, width: CGFloat) -> some View {
    let content = row(index)
    if held.contains(index) {
      KitRowFace(content: content, look: .held)
        .frame(width: width, height: height, alignment: .topLeading)
        .accessibilityHidden(true)
    } else {
      KitRow(
        content: content, isMarked: marked.contains(index), identifier: identifier(index),
        actions: actions(index), area: CGSize(width: width, height: height),
        select: { select(index) }
      )
      .frame(width: width, height: height, alignment: .topLeading)
    }
  }
}

/// A row in a look, as a picture, or as plain text where the skin has no letters of a list.
struct KitRowFace: View {
  let content: KitRowContent
  let look: RowArt.Look

  @Environment(\.skin) private var skin

  var body: some View {
    let art = RowArt(content, skin: skin)
    if art.hasLook {
      // A row is a picture for the rule of the edges: it counts from its own top left pixel.
      PixelSurface(
        drawing: PixelDrawing(
          width: art.size.width, height: art.size.height, ops: art.ops(look: look))
      )
      .pixelPicture()
    } else {
      plain
    }
  }

  /// The row of a skin without letters: the texts in the system font on the back of the look.
  private var plain: some View {
    let text = skin.color(look == .marked ? .displayTextMarked : .displayText)
    let secondary = skin.color(
      look == .plain ? .displayTextDim : look == .marked ? .displayTextMarked : .displayText)
    return VStack(alignment: .leading, spacing: 0) {
      HStack {
        Text(verbatim: [content.number, content.title].compactMap { $0 }.joined(separator: " "))
          .foregroundStyle(text)
        Spacer(minLength: 4)
        if let end = content.end { Text(verbatim: end).foregroundStyle(text) }
      }
      if let second = content.second {
        Text(verbatim: second).font(.caption).foregroundStyle(secondary)
      }
    }
    .lineLimit(1)
    .padding(.horizontal, 4)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    .background(look == .plain ? skin.color(.displayBack) : skin.color(.rowBar))
  }
}

/// A row that answers a tap: a button with the label of its content.
private struct KitRow: View {
  let content: KitRowContent
  let isMarked: Bool
  let identifier: String?
  let actions: [KitRowAction]
  /// The size of the row in points.
  let area: CGSize
  let select: () -> Void

  @State private var isTouched = false
  @Environment(\.pressRecorder) private var recorder

  var body: some View {
    Button(action: {
      recorder?.reportTap()
      select()
    }) { EmptyView() }
    .buttonStyle(KitRowStyle(content: content, isMarked: isMarked, isTouched: isTouched))
    .fingerDown($isTouched, in: area)
    .accessibilityLabel(content.label)
    .accessibilityAddTraits(isMarked ? .isSelected : [])
    .accessibilityActions {
      ForEach(actions.indices, id: \.self) { index in
        Button(actions[index].name, action: actions[index].perform)
      }
    }
    .accessibilityIdentifier(identifier ?? "")
  }
}

private struct KitRowStyle: ButtonStyle {
  let content: KitRowContent
  let isMarked: Bool
  /// Whether a finger is on the row from its touch: `configuration.isPressed` is late in a scroll
  /// view (`FingerDown`).
  let isTouched: Bool

  func makeBody(configuration: Configuration) -> some View {
    PressedRow(
      content: content, isMarked: isMarked, isPressed: configuration.isPressed || isTouched)
  }

  private struct PressedRow: View {
    let content: KitRowContent
    let isMarked: Bool
    let isPressed: Bool

    @Environment(\.pressRecorder) private var recorder

    var body: some View {
      KitRowFace(content: content, look: isPressed ? .held : (isMarked ? .marked : .plain))
        .contentShape(Rectangle())
        .reportPressedLook(isPressed, to: recorder)
    }
  }
}
