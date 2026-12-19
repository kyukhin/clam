import SwiftUI

/// A picture of one color, drawn in a color of the skin: a digit of the time display, its colon, the
/// sign before the time and the control that clears a text are such pictures. The kit gallery draws
/// the digits on its own with it (`docs/design/skin.md`, "Pictures": "A picture of one color gets
/// its color from the kit"). The picture is a decoration: VoiceOver does not read it. A skin that
/// has no picture gets nothing.
public struct FlatPicture: View {
  private let picture: PictureName
  private let color: ColorName

  @Environment(\.skin) private var skin

  public init(_ picture: PictureName, color: ColorName) {
    self.picture = picture
    self.color = color
  }

  public var body: some View {
    let size = picture.pixelSize
    PixelSurface(
      drawing: PixelDrawing(
        width: size.width, height: size.height,
        ops: flatOps(picture, in: skin, at: PixelPoint(0, 0), color: color))
    )
    .accessibilityHidden(true)
  }
}

/// A number of the main window that ends at the end of its box: the bit rate in kbps, of 3 digits,
/// and the sample rate in kHz, of 2 digits (`docs/design/skin.md`, "Places": `main-number-1` and
/// `main-number-2`). A shorter number ends at the same place, and no number leaves the box empty.
///
/// The number stands over the picture of the main window, so it is put inside a `Panel` of
/// `window-main`. VoiceOver reads `label`, the words that the screen gives, and nothing when the
/// box is empty. A skin that has no bitmap letters gets the number as plain text.
public struct ReadoutNumber: View {
  /// Which of the two numbers of the main window.
  public enum Number: Equatable, Sendable {
    case bitRate
    case sampleRate

    var place: PlaceName {
      switch self {
      case .bitRate: .mainNumber1
      case .sampleRate: .mainNumber2
      }
    }

    /// The count of digits of the box.
    public var digits: Int {
      switch self {
      case .bitRate: 3
      case .sampleRate: 2
      }
    }
  }

  private let value: Int?
  private let number: Number
  private let label: String

  @Environment(\.skin) private var skin
  @Environment(\.displayScale) private var displayScale

  public init(_ number: Number, value: Int?, label: String) {
    self.number = number
    self.value = value
    self.label = label
  }

  public var body: some View {
    if let value {
      let art = ReadoutArt(number, value: value, skin: skin)
      let grid = PixelGrid(pixel: skin.points(.pixel), scale: displayScale)
      let origin = grid.point(PixelPoint(art.origin.x, art.origin.y))
      Group {
        if let drawing = art.drawing {
          PixelSurface(drawing: drawing)
        } else {
          Text(verbatim: art.text).foregroundStyle(skin.color(.displayText))
        }
      }
      .offset(x: origin.x, y: origin.y)
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(label)
      .accessibilityAddTraits(.isStaticText)
    }
  }
}

/// Where a number of the readout starts and what it draws, in pixels of the main window.
@MainActor
struct ReadoutArt {
  /// The digits as they are drawn: a number over the box is cut to its largest value, and a
  /// number under 0 is 0.
  let text: String
  /// The first letter of the number.
  let origin: PixelPoint
  let layout: TextLayout?

  init(_ number: ReadoutNumber.Number, value: Int, skin: any Skin) {
    let digits = number.digits
    var largest = 1
    for _ in 0..<digits { largest *= 10 }
    text = String(min(max(value, 0), largest - 1))
    let place = skin.place(number.place)
    let laid = TextLayout(text, font: .fontDisplay, touching: true, in: skin)
    layout = laid
    // The box ends where its digits would end, so a shorter number stands at the end of it.
    let zero = TextLayout("0", font: .fontDisplay, touching: true, in: skin)
    let boxEnd = place.start + digits * (zero?.advance ?? 0) - 1
    origin = PixelPoint(boxEnd - (laid?.width ?? 0), place.top)
  }

  var drawing: PixelDrawing? {
    guard let layout else { return nil }
    return PixelDrawing(
      width: layout.width, height: layout.rows,
      ops: layout.ops(at: PixelPoint(0, 0), color: .displayText))
  }
}

/// The two words of the main window, mono and stereo, one of them lit: the lit word gives the
/// channels of the file that plays, and no word is lit while no file plays (`docs/design/skin.md`,
/// "Places": `main-word-mono` and `main-word-stereo`).
///
/// The words stand over the picture of the main window, so they are put inside a `Panel` of
/// `window-main`. VoiceOver reads `label`, the lit word, as text, and nothing while no word is lit.
/// A skin that has no picture of the words gets the lit word as plain text.
public struct ChannelWords: View {
  /// Which word is lit.
  public enum Lit: Equatable, Sendable {
    case none
    case mono
    case stereo
  }

  private let lit: Lit
  private let label: String

  @Environment(\.skin) private var skin
  @Environment(\.displayScale) private var displayScale

  public init(_ lit: Lit, label: String) {
    self.lit = lit
    self.label = label
  }

  public var body: some View {
    let art = ChannelArt(lit, skin: skin)
    let grid = PixelGrid(pixel: skin.points(.pixel), scale: displayScale)
    let origin = grid.point(PixelPoint(art.area.x, art.area.y))
    Group {
      if art.hasLook {
        PixelSurface(drawing: art.drawing)
      } else if lit != .none {
        Text(verbatim: label).foregroundStyle(skin.color(.displayText))
      }
    }
    .offset(x: origin.x, y: origin.y)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(label)
    .accessibilityAddTraits(.isStaticText)
    .accessibilityHidden(lit == .none)
  }
}

/// The pictures of the two words, in pixels of the main window.
@MainActor
struct ChannelArt {
  let lit: ChannelWords.Lit
  let skin: any Skin
  /// The part of the main window that holds both words.
  let area: PixelRect

  private let monoAt: PixelPoint
  private let stereoAt: PixelPoint

  init(_ lit: ChannelWords.Lit, skin: any Skin) {
    self.lit = lit
    self.skin = skin
    let mono = skin.place(.mainWordMono)
    let stereo = skin.place(.mainWordStereo)
    monoAt = PixelPoint(mono.start, mono.top)
    stereoAt = PixelPoint(stereo.start, stereo.top)
    let left = min(mono.start, stereo.start)
    let top = min(mono.top, stereo.top)
    let right = max(
      mono.start + PictureName.wordMonoOn.pixelSize.width,
      stereo.start + PictureName.wordStereoOn.pixelSize.width)
    let bottom = max(
      mono.top + PictureName.wordMonoOn.pixelSize.height,
      stereo.top + PictureName.wordStereoOn.pixelSize.height)
    area = PixelRect(left, top, right - left, bottom - top)
  }

  var hasLook: Bool { skin.picture(.wordMonoOn) != nil }

  /// The picture of each word, in its place over the top left pixel of `area`.
  var pictures: [(PictureName, PixelPoint)] {
    [
      (
        lit == .mono ? .wordMonoOn : .wordMonoOff,
        PixelPoint(monoAt.x - area.x, monoAt.y - area.y)
      ),
      (
        lit == .stereo ? .wordStereoOn : .wordStereoOff,
        PixelPoint(stereoAt.x - area.x, stereoAt.y - area.y)
      ),
    ]
  }

  var drawing: PixelDrawing {
    PixelDrawing(
      width: area.width, height: area.height,
      ops: pictures.map { name, at in
        .picture(
          name, source: PixelRect(0, 0, name.pixelSize.width, name.pixelSize.height), at: at)
      })
  }
}
