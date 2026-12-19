import SwiftUI

/// What a row of a list holds (spec E-05, "The kit", List and row): a number, a title, a second
/// text, a text at its end and a progress mark. Each but the title can be absent. The screen gives
/// every text, and `label`, the words that VoiceOver reads for the row.
public struct KitRowContent: Equatable, Sendable {
  public var number: String?
  public var title: String
  public var second: String?
  public var end: String?
  /// The share of the progress mark, from 0 to 100 percent.
  public var progress: Double?
  public var label: String

  public init(
    number: String? = nil, title: String, second: String? = nil, end: String? = nil,
    progress: Double? = nil, label: String
  ) {
    self.number = number
    self.title = title
    self.second = second
    self.end = end
    self.progress = progress
    self.label = label
  }
}

/// What a row draws, in pixels of the look over the top left corner of the place of the rows
/// (`list-rows`). The places and the numbers are those of `docs/design/skin.md` (`row-*`), and the
/// colors and the lines are those of `docs/design/screens/kit.html`, board K5.
///
/// A row has three looks: plain, marked (white texts on the bar of a row) and held, which is the
/// row under the finger (the texts of the plain row on the same bar).
@MainActor
struct RowArt {
  enum Look: Equatable, Sendable {
    case plain
    case marked
    case held
  }

  /// The three dots that stand at the end of a title that is cut.
  static let cutMark = "..."

  let content: KitRowContent
  let skin: any Skin
  /// The size of the row in pixels: the width of the rows and `row-height`.
  let size: PixelSize

  private let number: TextLayout?
  private let title: TextLayout?
  private let titleText: String
  private let second: TextLayout?
  private let end: TextLayout?
  private let titleAt: PixelPoint
  private let numberAt: PixelPoint
  private let secondAt: PixelPoint
  private let endAt: PixelPoint
  private let progressAt: PixelPoint
  private let bar: PixelRect

  init(_ content: KitRowContent, skin: any Skin) {
    self.content = content
    self.skin = skin
    func pixels(_ name: NumberName) -> Int { Int(skin.number(name).value) }
    let rows = skin.place(.listRows)
    let width = rows.width ?? 0
    size = PixelSize(width: width, height: pixels(.rowHeight))
    let left = pixels(.rowTextLeft)
    let rightEdge = width - pixels(.rowTextRight)
    let hasLines = content.second != nil || content.progress != nil
    let top = hasLines ? pixels(.rowTitleTop) : pixels(.rowSingleTop)
    // `list-bar` has two numbers, its start and its width, so the width is the second one.
    let barPlace = skin.place(.listBar)
    bar = PixelRect(barPlace.start - rows.start, 0, barPlace.top, size.height)

    let font = AlphabetName.fontList
    end = content.end.flatMap { TextLayout($0, font: font, in: skin) }
    endAt = PixelPoint(rightEdge - (end?.width ?? 0), top)
    let titleLimitEnd = end == nil ? rightEdge : endAt.x - pixels(.rowGap)

    number = content.number.flatMap { TextLayout($0, font: font, in: skin) }
    numberAt = PixelPoint(left, top)
    let titleStart = number.map { left + $0.advance + pixels(.rowNumberGap) } ?? left
    titleAt = PixelPoint(titleStart, top)
    let shown = Self.cut(
      content.title, limit: titleLimitEnd - titleStart, font: font, skin: skin)
    titleText = shown
    title = TextLayout(shown, font: font, in: skin)

    second = content.second.flatMap { TextLayout($0, font: font, in: skin) }
    secondAt = PixelPoint(left, pixels(.rowSecondTop))
    let lamps = pixels(.progressLamps)
    let progressWidth =
      (lamps - 1) * pixels(.progressLampStep) + pixels(.progressLampWidth)
    progressAt = PixelPoint(rightEdge - progressWidth, pixels(.rowProgressTop))
  }

  /// The title as the row draws it: the whole title when it fits `limit` pixels, otherwise its
  /// longest start with three dots after it that fits. The dots fit with their steps, as the page
  /// cuts a title: the third dot takes its step of 3 pixels too. A skin that has no bitmap letters
  /// gives the whole title.
  static func cut(_ title: String, limit: Int, font: AlphabetName, skin: any Skin) -> String {
    guard let whole = TextLayout(title, font: font, in: skin), whole.width > limit,
      let dots = TextLayout(cutMark, font: font, in: skin)
    else { return title }
    // A start of `count` letters ends where the letter number `count` would begin.
    var count = whole.items.count
    while count > 0 {
      count -= 1
      if whole.items[count].x + dots.advance <= limit { break }
    }
    let kept = String(String.UnicodeScalarView(title.unicodeScalars.prefix(count)))
    return kept + cutMark
  }

  /// Whether the skin has the letters of a list.
  var hasLook: Bool { title != nil }

  /// The title as drawn: cut with three dots, or whole.
  var shownTitle: String { titleText }

  /// What the row draws in a look, over the top left corner of the place of the rows.
  func ops(look: Look) -> [PixelOp] {
    var ops: [PixelOp] = []
    if look != .plain { ops.append(.fill(bar, .rowBar)) }
    let text: ColorName = look == .marked ? .displayTextMarked : .displayText
    let secondary: ColorName = look == .plain ? .displayTextDim : text
    if let number { ops += number.ops(at: numberAt, color: text) }
    if let title { ops += title.ops(at: titleAt, color: text) }
    if let second { ops += second.ops(at: secondAt, color: secondary) }
    if let end { ops += end.ops(at: endAt, color: text) }
    if let progress = content.progress {
      var mark = ProgressMark.drawing(percent: progress, in: skin)
      mark.ops = mark.ops.map { $0.moved(by: progressAt) }
      ops += mark.ops
    }
    return ops
  }
}
