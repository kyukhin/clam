import SwiftUI

/// The movement of a scrolling title and what it shows at each step (`docs/design/screens/
/// player.html`, "Not in a picture: what moves"). A text that fits its place stands. A longer text
/// stands at its start for `scroll-pause`, then moves to the left one letter at each step, at
/// `scroll-rate` steps a second. After its end come three stars, and then the text again.
@MainActor
struct TitleScroll {
  /// What stands between the end of a text and its start again: two spaces, three stars and two
  /// spaces. `player.html` says "three stars" and draws two spaces on each side of them.
  static let gap = "  ***  "

  /// The text as the title writes it, in capital letters.
  let text: String
  /// The width of the place in pixels: `letters` letters of `line-step` pixels each.
  let placeWidth: Int
  /// Whether the text fits its place, so that it never moves.
  let fits: Bool
  /// The count of letters of the text and the gap after it: one turn of the loop.
  let loopLength: Int
  /// The count of letters of the text.
  private let textLength: Int

  private let layout: TextLayout

  /// Nil when the skin has no bitmap letters for `font-display`.
  init?(_ text: String, letters: Int, skin: any Skin) {
    let capitals = text.uppercased()
    textLength = capitals.unicodeScalars.count
    let step = Int(skin.number(.lineStep).value)
    placeWidth = letters * step
    guard
      let alone = TextLayout(
        capitals, font: .fontDisplay, minimumStep: step, touching: true, in: skin),
      // The text, the gap and the text again: a window that starts inside the first text ends
      // inside the second one.
      let twice = TextLayout(
        capitals + Self.gap + capitals + Self.gap, font: .fontDisplay, minimumStep: step,
        touching: true, in: skin)
    else { return nil }
    self.text = capitals
    fits = alone.width <= placeWidth
    loopLength = textLength + Self.gap.unicodeScalars.count
    layout = twice
  }

  /// How many steps a title has made `elapsed` seconds after it came on the screen. It stands for
  /// `pause` seconds; then the first step comes, and one more after each `1 / rate` seconds.
  static func steps(elapsed: Double, rate: Double, pause: Double) -> Int {
    guard elapsed >= pause, rate > 0 else { return 0 }
    return Int(((elapsed - pause) * rate).rounded(.down)) + 1
  }

  /// The letters that the place shows after `steps` steps, with the first letter at pixel 0. A
  /// letter shows when all of it is in the place. A text that fits shows its letters and nothing
  /// after them.
  func visible(steps: Int) -> [TextLayout.Item] {
    let first = fits ? 0 : max(steps, 0) % loopLength
    guard first < layout.items.count else { return [] }
    let start = layout.items[first].x
    let end = fits ? textLength : layout.items.count
    var shown: [TextLayout.Item] = []
    for item in layout.items[first..<end] {
      let x = item.x - start
      guard x + item.width <= placeWidth else { break }
      shown.append(TextLayout.Item(x: x, width: item.width, kind: item.kind))
    }
    return shown
  }

  /// What to draw for the letters of `visible`, with the first letter at the top left pixel.
  func ops(steps: Int) -> [PixelOp] {
    visible(steps: steps).compactMap { item in
      let at = PixelPoint(item.x, 0)
      switch item.kind {
      case .bitmap(let shape):
        return shape.runs.isEmpty ? nil : .shape(shape, at: at, .displayText)
      case .system(let letter, let points):
        return .system(letter, points: points, at: at, .displayText)
      }
    }
  }
}

/// Whether a title moves. Only the title line moves, and only a text that does not fit its place;
/// with Reduce Motion on it stands, and so does a frame that the screen asks for with `step`.
enum TitleMotion {
  static func moves(
    _ place: ScrollingTitle.Place, fits: Bool, reduceMotion: Bool, step: Int?
  ) -> Bool {
    step == nil && place == .titleLine && !fits && !reduceMotion
  }
}

/// A scrolling title (spec E-05, "The kit", Scrolling title): one line of text of any length, in the
/// small lit letters and in capital letters, at a step of `line-step` pixels. A text that fits its
/// place stands. A longer text moves, as `TitleScroll` says. With Reduce Motion on, it stands at its
/// start and its end is cut. VoiceOver reads the whole text once.
///
/// The title stands over the picture of its window at the place of the skin, so it is put inside a
/// `Panel`: the title line of the main window (31 letters), or the black box under the list (18
/// letters, which cuts its text and never moves). A skin that has no bitmap letters gets the text
/// as one line of plain text.
public struct ScrollingTitle: View {
  /// Where the title stands.
  public enum Place: Equatable, Sendable {
    /// The title line of the main window, `main-line`, which moves a text that does not fit.
    case titleLine
    /// The black box under the list, `list-field-text`, which cuts the text after `field-letters`
    /// letters (`docs/design/screens/library.html`, "Not in a picture": "It is cut after 18
    /// letters").
    case listBox
  }

  private let text: String
  private let place: Place
  private let step: Int?

  @Environment(\.skin) private var skin
  @Environment(\.displayScale) private var displayScale
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  /// `step` draws the title after that many steps and does not move it: the kit gallery draws a
  /// frame of the movement with it.
  public init(_ text: String, place: Place = .titleLine, step: Int? = nil) {
    self.text = text
    self.place = place
    self.step = step
  }

  public var body: some View {
    let art = TitleArt(text, place: place, skin: skin)
    let grid = PixelGrid(pixel: skin.points(.pixel), scale: displayScale)
    let origin = grid.point(art.origin)
    Group {
      if let scroll = art.scroll {
        if TitleMotion.moves(place, fits: scroll.fits, reduceMotion: reduceMotion, step: step) {
          MovingTitle(scroll: scroll, rate: art.rate, pause: art.pause)
            .id(text)
        } else {
          surface(scroll, steps: step ?? 0)
        }
      } else {
        Text(verbatim: text).lineLimit(1).foregroundStyle(skin.color(.displayText))
      }
    }
    .offset(x: origin.x, y: origin.y)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(text)
    .accessibilityAddTraits(.isStaticText)
  }

  private func surface(_ scroll: TitleScroll, steps: Int) -> some View {
    PixelSurface(
      drawing: PixelDrawing(
        width: scroll.placeWidth, height: AlphabetName.fontDisplay.letterRows,
        ops: scroll.ops(steps: steps)))
  }
}

/// A title that moves: it counts the steps from the moment it comes on the screen. In a scroll view
/// it comes on the screen when the user scrolls it into view, and it stands at its start while it
/// is out of view; a title outside a scroll view is on the screen from the start.
private struct MovingTitle: View {
  let scroll: TitleScroll
  let rate: Double
  let pause: Double

  @State private var start = Date()
  @State private var isOnScreen = true

  var body: some View {
    Group {
      if isOnScreen {
        TimelineView(.periodic(from: start, by: 1 / rate)) { context in
          surface(
            steps: TitleScroll.steps(
              elapsed: context.date.timeIntervalSince(start), rate: rate, pause: pause))
        }
      } else {
        surface(steps: 0)
      }
    }
    .onScrollVisibilityChange(threshold: 0.5) { isVisible in
      if isVisible { start = Date() }
      isOnScreen = isVisible
    }
  }

  private func surface(steps: Int) -> some View {
    PixelSurface(
      drawing: PixelDrawing(
        width: scroll.placeWidth, height: AlphabetName.fontDisplay.letterRows,
        ops: scroll.ops(steps: steps)))
  }
}

/// What a title is made of for its place and the skin.
@MainActor
struct TitleArt {
  /// The first letter, in pixels of the window that the title stands in.
  let origin: PixelPoint
  let scroll: TitleScroll?
  let rate: Double
  let pause: Double

  init(_ text: String, place: ScrollingTitle.Place, skin: any Skin) {
    let letters: Int
    let position: Place
    switch place {
    case .titleLine:
      letters = Int(skin.number(.lineLetters).value)
      position = skin.place(.mainLine)
    case .listBox:
      letters = Int(skin.number(.fieldLetters).value)
      position = skin.place(.listFieldText)
    }
    origin = PixelPoint(position.start, position.top)
    scroll = TitleScroll(text, letters: letters, skin: skin)
    rate = skin.number(.scrollRate).value
    pause = skin.number(.scrollPause).value
  }
}
