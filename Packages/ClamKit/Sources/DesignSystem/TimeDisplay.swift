import SwiftUI

/// What a time display shows: a time from 0 seconds to 99:59:59, with or without a minus sign, or no
/// time. A time over 99:59:59 shows as 99:59:59, and a time under 0 as 0 (`docs/design/screens/
/// player.html`, "How the time display writes a time").
public enum TimeReading: Equatable, Sendable {
  /// No time: two dashes, a colon and two dashes, dim.
  case none
  /// `value` seconds, with a minus sign before the first digit when `isNegative`.
  case seconds(Int, isNegative: Bool = false)

  /// The longest time that the display holds, 99:59:59, in seconds.
  public static let longest = 99 * 3600 + 59 * 60 + 59

  /// The time as plain text, for a skin that has no digits: `12:34`, `1:00:00`, `-12:34` or `--:--`.
  public var plainText: String {
    switch self {
    case .none: return "--:--"
    case .seconds(let value, let isNegative):
      let total = min(max(value, 0), Self.longest)
      let hours = total / 3600
      let minutes = total % 3600 / 60
      let seconds = total % 60
      let body =
        hours > 0
        ? "\(hours):\(Self.twoDigits(minutes)):\(Self.twoDigits(seconds))"
        : "\(Self.twoDigits(minutes)):\(Self.twoDigits(seconds))"
      return isNegative ? "-" + body : body
    }
  }

  private static func twoDigits(_ value: Int) -> String {
    value < 10 ? "0\(value)" : "\(value)"
  }
}

/// A picture of the time display, with the pixel it starts at in the main window and the color the
/// kit gives it: a digit gets `time-text`, a colon `time-colon`, and a dash of no time `time-text-dim`
/// (`docs/design/skin.md`, "Pictures").
struct TimeGlyph: Equatable, Sendable {
  let picture: PictureName
  let x: Int
  let color: ColorName
}

/// Where each digit of a time stands in the main window. The time ends at `main-time`: the last
/// digit ends at the pixel before it. A time below one hour has the wide digits and `digit-step`;
/// a time with hours has the narrow digits and `digit-narrow-step`. A colon takes `colon-step` (or
/// `colon-narrow-step`) between two digits and starts one pixel before it.
@MainActor
struct TimeLayout {
  /// A colon starts this many pixels before the width that it takes
  /// (`docs/design/skin.md`, "Numbers": `colon-step`).
  static let colonStart = -1
  /// The dashes and the colon of no time stand this many pixels after the digits that they replace.
  /// `skin.md` has no name for it: the page draws them so (`kit.html`, K3 and `player.html`, P1).
  static let noTimeShift = 1

  let glyphs: [TimeGlyph]
  /// The top of the digits in the main window.
  let top: Int

  private static let wideDigits: [PictureName] = [
    .digit0, .digit1, .digit2, .digit3, .digit4, .digit5, .digit6, .digit7, .digit8, .digit9,
  ]
  private static let narrowDigits: [PictureName] = [
    .digitNarrow0, .digitNarrow1, .digitNarrow2, .digitNarrow3, .digitNarrow4, .digitNarrow5,
    .digitNarrow6, .digitNarrow7, .digitNarrow8, .digitNarrow9,
  ]

  init(_ reading: TimeReading, skin: any Skin) {
    let place = skin.place(.mainTime)
    top = place.top
    let end = place.start
    switch reading {
    case .none:
      glyphs = Self.noTime(end: end, skin: skin)
    case .seconds(let value, let isNegative):
      glyphs = Self.time(
        min(max(value, 0), TimeReading.longest), isNegative: isNegative, end: end, skin: skin)
    }
  }

  private static func number(_ name: NumberName, _ skin: any Skin) -> Int {
    Int(skin.number(name).value)
  }

  /// `--:--`: four dashes and a colon in the places of the wide digits, one pixel later.
  private static func noTime(end: Int, skin: any Skin) -> [TimeGlyph] {
    let step = number(.digitStep, skin)
    let width = PictureName.digit0.pixelSize.width
    let last = end - width
    let third = last - step
    let colon = third - number(.colonStep, skin)
    let second = colon - step
    let first = second - step
    let shift = noTimeShift
    return [
      TimeGlyph(picture: .digitMinus, x: first + shift, color: .timeTextDim),
      TimeGlyph(picture: .digitMinus, x: second + shift, color: .timeTextDim),
      TimeGlyph(picture: .digitColon, x: colon + colonStart + shift, color: .timeTextDim),
      TimeGlyph(picture: .digitMinus, x: third + shift, color: .timeTextDim),
      TimeGlyph(picture: .digitMinus, x: last + shift, color: .timeTextDim),
    ]
  }

  private static func time(
    _ total: Int, isNegative: Bool, end: Int, skin: any Skin
  ) -> [TimeGlyph] {
    let hours = total / 3600
    let minutes = total % 3600 / 60
    let seconds = total % 60
    let hasHours = hours > 0
    let digits = hasHours ? narrowDigits : wideDigits
    let colonPicture: PictureName = hasHours ? .digitNarrowColon : .digitColon
    let minus: PictureName = hasHours ? .digitNarrowMinus : .digitMinus
    let digitStep = number(hasHours ? .digitNarrowStep : .digitStep, skin)
    let colonStep = number(hasHours ? .colonNarrowStep : .colonStep, skin)
    let width = digits[0].pixelSize.width

    // The digits from the last one, each one `digitStep` before the digit after it, and a colon
    // between the groups.
    var glyphs: [TimeGlyph] = []
    var next = end
    var isFirstDigit = true
    func put(digit: Int) {
      let x = isFirstDigit ? next - width : next - digitStep
      glyphs.append(TimeGlyph(picture: digits[digit], x: x, color: .timeText))
      next = x
      isFirstDigit = false
    }
    func putColon() {
      let at = next - colonStep
      glyphs.append(TimeGlyph(picture: colonPicture, x: at + colonStart, color: .timeColon))
      next = at
    }
    put(digit: seconds % 10)
    put(digit: seconds / 10)
    putColon()
    put(digit: minutes % 10)
    put(digit: minutes / 10)
    if hasHours {
      putColon()
      put(digit: hours % 10)
      if hours >= 10 { put(digit: hours / 10) }
    }
    if isNegative, let first = glyphs.last {
      glyphs.append(TimeGlyph(picture: minus, x: first.x - digitStep, color: .timeText))
    }
    return glyphs.sorted { $0.x < $1.x }
  }
}

/// The sign before the time: the book plays, the book is paused, or nothing.
public enum TimeSign: Equatable, Sendable {
  case none
  case playing
  case paused
}

/// What a time display draws, in pixels of the main window: the two lamps, the sign and the digits.
@MainActor
struct TimeArt {
  let reading: TimeReading
  let sign: TimeSign
  let playLamp: Bool
  let busyLamp: Bool
  let skin: any Skin
  let layout: TimeLayout

  /// The part of the main window that the display draws in: a pixel rectangle that holds the
  /// lamps, the sign and the widest time, with its minus sign.
  let area: PixelRect

  init(
    _ reading: TimeReading, sign: TimeSign, playLamp: Bool, busyLamp: Bool, skin: any Skin
  ) {
    self.reading = reading
    self.sign = sign
    self.playLamp = playLamp
    self.busyLamp = busyLamp
    self.skin = skin
    layout = TimeLayout(reading, skin: skin)
    let lamp = skin.place(.mainLampPlay)
    let time = skin.place(.mainTime)
    let right = time.start
    let bottom = layout.top + PictureName.digit0.pixelSize.height
    area = PixelRect(lamp.start, layout.top, right - lamp.start, bottom - layout.top)
  }

  /// Whether the skin has the digits.
  var hasLook: Bool { skin.picture(.digit0) != nil }

  /// What to draw, over the top left pixel of `area`.
  var drawing: PixelDrawing {
    var ops: [PixelOp] = []
    for (place, isLit, on, off) in [
      (PlaceName.mainLampPlay, playLamp, ColorName.lampPlayOn, ColorName.lampPlayOff),
      (PlaceName.mainLampBusy, busyLamp, ColorName.lampBusyOn, ColorName.lampBusyOff),
    ] {
      let lamp = skin.place(place)
      ops.append(
        .fill(
          PixelRect(lamp.start, lamp.top, lamp.width ?? 0, lamp.height ?? 0),
          isLit ? on : off))
    }
    let signPlace = skin.place(.mainSign)
    switch sign {
    case .none: break
    case .playing:
      ops += flatOps(
        .signPlay, in: skin, at: PixelPoint(signPlace.start, signPlace.top), color: .sign)
    case .paused:
      ops += flatOps(
        .signPause, in: skin, at: PixelPoint(signPlace.start, signPlace.top), color: .sign)
    }
    for glyph in layout.glyphs {
      ops += flatOps(
        glyph.picture, in: skin, at: PixelPoint(glyph.x, layout.top), color: glyph.color)
    }
    var drawing = PixelDrawing(width: area.width, height: area.height)
    drawing.add(ops, at: PixelPoint(-area.x, -area.y))
    return drawing
  }
}

/// A time display (spec E-05, "The kit", Time display): a time from 0 seconds to 99:59:59, with or
/// without a minus sign, with a sign and two lamps before it. A time below one hour has the digits
/// of the study, a time with hours has the narrow digits, and no time has dashes.
///
/// The display stands over the picture of the main window at the places of the skin, so it is put
/// inside a `Panel` of `window-main`. VoiceOver reads `label`, the words that the screen gives, as
/// text. The screen sets the lamps and, for the second lamp, makes it blink while Clam loads or
/// waits. A skin that has no digits gets the time as plain text.
public struct TimeDisplay: View {
  private let reading: TimeReading
  private let label: String
  private let sign: TimeSign
  private let playLamp: Bool
  private let busyLamp: Bool

  @Environment(\.skin) private var skin
  @Environment(\.displayScale) private var displayScale

  public init(
    _ reading: TimeReading, label: String, sign: TimeSign = .none, playLamp: Bool = false,
    busyLamp: Bool = false
  ) {
    self.reading = reading
    self.label = label
    self.sign = sign
    self.playLamp = playLamp
    self.busyLamp = busyLamp
  }

  public var body: some View {
    let art = TimeArt(reading, sign: sign, playLamp: playLamp, busyLamp: busyLamp, skin: skin)
    let grid = PixelGrid(pixel: skin.points(.pixel), scale: displayScale)
    let origin = grid.point(PixelPoint(art.area.x, art.area.y))
    Group {
      if art.hasLook {
        PixelSurface(drawing: art.drawing)
      } else {
        Text(verbatim: reading.plainText).foregroundStyle(skin.color(.timeText))
      }
    }
    .offset(x: origin.x, y: origin.y)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(label)
    .accessibilityAddTraits(.isStaticText)
  }
}
