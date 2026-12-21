import SwiftUI
import UIKit

/// The kinds of slider of the kit: the long one over the chapter, and the small one, which the main
/// window has twice, orange for the volume and green for the balance.
public enum SliderKind: Equatable, Sendable {
  /// The long slider: the gold thumb in the groove of the main window (`main-slider`).
  case long
  /// The small slider on the orange groove (`main-volume`).
  case volume
  /// The small slider on the green groove (`main-balance`).
  case balance
}

/// The look of a slider, and what its place and its steps are, in pixels of the main window
/// (`docs/design/skin.md`, "Places" and "Numbers"). The thumb stands `share` of its travel from the
/// start of the place, to the nearest pixel. The picture of the main window holds the groove only:
/// the thumb is drawn over it.
@MainActor
struct SliderArt {
  /// The travel of the thumb of the balance, in pixels. `skin.md` writes it in the row of
  /// `main-balance` ("it moves 24 pixels") and has no name for it.
  static let balanceTravel = 24

  /// What the finger does to a slider.
  enum Look: Equatable, Sendable {
    case plain
    case held
    case disabled
  }

  let kind: SliderKind
  let skin: any Skin

  init(_ kind: SliderKind, skin: any Skin) {
    self.kind = kind
    self.skin = skin
  }

  /// The place of the thumb at 0: its start and its top.
  var start: PixelPoint {
    let place: Place
    switch kind {
    case .long: place = skin.place(.mainSlider)
    case .volume: place = skin.place(.mainVolume)
    case .balance: place = skin.place(.mainBalance)
    }
    return PixelPoint(place.start, place.top)
  }

  /// How far the thumb moves, in pixels.
  var travel: Int {
    switch kind {
    case .long: Int(skin.number(.sliderTravel).value)
    case .volume: Int(skin.number(.levelTravel).value)
    case .balance: Self.balanceTravel
    }
  }

  func picture(_ look: Look) -> PictureName {
    switch (kind, look) {
    case (.long, .plain): .thumbSlider
    case (.long, .held): .thumbSliderHeld
    case (.long, .disabled): .thumbSliderDisabled
    case (_, .plain): .thumbLevel
    case (_, .held): .thumbLevelHeld
    case (_, .disabled): .thumbLevelDisabled
    }
  }

  /// The size of the thumb, the same in each look.
  var thumbSize: PixelSize { picture(.plain).pixelSize }

  /// The share, cut to 0...1.
  static func clamped(_ share: Double) -> Double { min(max(share, 0), 1) }

  /// The first pixel of the thumb for a share.
  func thumbX(share: Double) -> Int {
    start.x + Int((Self.clamped(share) * Double(travel)).rounded())
  }

  /// The share for a finger at `x` pixels from the start of the area of the slider: the thumb stands
  /// under the finger, so the finger is at the middle of the thumb.
  func share(atFinger x: Double) -> Double {
    guard travel > 0 else { return 0 }
    return Self.clamped((x - Double(thumbSize.width) / 2) / Double(travel))
  }

  /// The width of the area of the slider in pixels: the travel and the thumb.
  var areaWidth: Int { travel + thumbSize.width }

  /// The share after a step of VoiceOver: one `step` up or down, cut to 0...1.
  static func stepped(_ share: Double, by step: Double, increasing: Bool) -> Double {
    clamped(share + (increasing ? step : -step))
  }

  /// The share after iOS asks for `asked` while the share is `share`: iOS asks for a step by
  /// writing the value a step away, and the share goes one `step` that way, whatever `asked` is.
  static func step(_ share: Double, toward asked: Double, by step: Double) -> Double {
    guard asked != share else { return share }
    return stepped(share, by: step, increasing: asked > share)
  }

  /// Whether the skin has the pictures of the thumbs.
  var hasLook: Bool { skin.picture(picture(.plain)) != nil }
}

/// A slider of the kit (spec E-05, "The kit", Slider): a share from 0 to 1, a long kind and a small
/// kind. The user drags it, and the thumb follows the finger and shows its held look. A slider that
/// is disabled with `.disabled(_:)` shows its disabled thumb and answers no finger.
///
/// The slider stands over the picture of the main window at the place of the skin, so it is put
/// inside a `Panel` of `window-main`. It answers a finger on the width of its thumb and its travel
/// and on a band of `tap-min` points around the middle of its thumb: the band goes over the
/// decoration next to it; `bandShift` moves that band down by points where it would touch the band
/// of another control. VoiceOver moves it in steps of `step`; the screen gives the label, the
/// text of the value and the step, as a piece holds no text of its own.
public struct KitSlider: View {
  private let kind: SliderKind
  private let value: Binding<Double>
  private let label: String
  private let valueText: (Double) -> String
  private let step: Double
  private let bandShift: CGFloat

  @State private var isHeld = false
  @Environment(\.skin) private var skin
  @Environment(\.pixelGrid) private var grid
  @Environment(\.pixel) private var pixel
  @Environment(\.isEnabled) private var isEnabled

  public init(
    _ kind: SliderKind, value: Binding<Double>, label: String,
    valueText: @escaping (Double) -> String, step: Double = 0.1, bandShift: CGFloat = 0
  ) {
    self.kind = kind
    self.value = value
    self.label = label
    self.valueText = valueText
    self.step = step
    self.bandShift = bandShift
  }

  public var body: some View {
    let art = SliderArt(kind, skin: skin)
    let share = SliderArt.clamped(value.wrappedValue)
    let area = SliderArea(art: art, grid: grid, pixel: pixel, skin: skin, bandShift: bandShift)
    let look: SliderArt.Look = !isEnabled ? .disabled : (isHeld ? .held : .plain)
    ZStack(alignment: .topLeading) {
      SliderThumb(art: art, look: look, at: PixelPoint(art.thumbX(share: share), art.start.y))
        .offset(
          x: grid.edge(art.thumbX(share: share)) - area.frame.minX,
          y: area.thumbTop - area.frame.minY)
    }
    .frame(width: area.frame.width, height: area.frame.height, alignment: .topLeading)
    .contentShape(Rectangle())
    .gesture(
      SliderDrag(
        isEnabled: isEnabled,
        moved: { x in value.wrappedValue = art.share(atFinger: Double(x) / pixel) },
        held: { isHeld = $0 })
    )
    .simultaneousGesture(
      SpatialTapGesture().onEnded { tap in
        guard isEnabled else { return }
        value.wrappedValue = art.share(atFinger: Double(tap.location.x) / pixel)
      }
    )
    .offset(x: area.frame.minX, y: area.frame.minY)
    // VoiceOver and XCUITest see a slider of iOS: the thumb is drawn here, but what the element is
    // is what iOS has for a slider. iOS asks for a step up or down by writing a value. The value is
    // not used: the share goes one `step` up or down with `SliderArt.stepped`.
    .accessibilityRepresentation {
      Slider(
        value: Binding(
          get: { share },
          set: { asked in
            value.wrappedValue = SliderArt.step(share, toward: asked, by: step)
          }),
        in: 0...1, step: step
      ) { Text(verbatim: label) }
      .accessibilityLabel(label)
      .accessibilityValue(valueText(share))
    }
  }
}

/// The area of a slider that answers a finger, in points from the top left corner of the picture
/// that the slider stands over. It is as wide as the travel and the thumb and `tap-min` high around
/// the middle of the thumb, or as high as the thumb when that is more. `bandShift` moves it down.
@MainActor
struct SliderArea: Equatable {
  /// The area.
  let frame: CGRect
  /// The top of the thumb.
  let thumbTop: CGFloat

  init(art: SliderArt, grid: PixelGrid, pixel: Double, skin: any Skin, bandShift: CGFloat = 0) {
    let thumbTop = grid.edge(art.start.y)
    let thumbHeight = grid.edge(art.start.y + art.thumbSize.height) - thumbTop
    let height = max(PixelRule.tapMinPoints(pixel: pixel, in: skin), thumbHeight)
    let left = grid.edge(art.start.x)
    let width = grid.edge(art.start.x + art.areaWidth) - left
    let top = thumbTop + thumbHeight / 2 - height / 2 + bandShift
    self.frame = CGRect(x: left, y: top, width: width, height: height)
    self.thumbTop = thumbTop
  }
}

/// The drag of a slider: a pan of one finger that begins on a horizontal move only. A move that
/// begins upward or downward is left to the scroll view that holds the slider, as the slider of
/// UIKit leaves it, so a finger that scrolls the screen does not move a slider under it.
private struct SliderDrag: UIGestureRecognizerRepresentable {
  let isEnabled: Bool
  /// The place of the finger in the area of the slider, in points from its start.
  let moved: (CGFloat) -> Void
  /// Whether a finger holds the slider.
  let held: (Bool) -> Void

  func makeUIGestureRecognizer(context: Context) -> HorizontalPan {
    let recognizer = HorizontalPan()
    recognizer.maximumNumberOfTouches = 1
    return recognizer
  }

  func updateUIGestureRecognizer(_ recognizer: HorizontalPan, context: Context) {
    recognizer.isEnabled = isEnabled
  }

  func handleUIGestureRecognizerAction(_ recognizer: HorizontalPan, context: Context) {
    switch recognizer.state {
    case .began:
      held(true)
      moved(context.converter.localLocation.x)
    case .changed:
      moved(context.converter.localLocation.x)
    case .ended, .cancelled, .failed:
      held(false)
    default:
      break
    }
  }
}

/// A pan that fails when the finger first moves more up or down than sideways. It judges the first
/// move from the place of the finger, as the translation and the velocity are zero while the
/// finger is still, however slow the move is.
final class HorizontalPan: UIPanGestureRecognizer {
  /// How far the finger goes, in points, before the pan judges its direction.
  static let judgingDistance: CGFloat = 4

  private var origin = CGPoint.zero

  override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
    origin = touches.first?.location(in: view) ?? .zero
    super.touchesBegan(touches, with: event)
  }

  override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
    if state == .possible, let point = touches.first?.location(in: view) {
      let across = abs(point.x - origin.x)
      let along = abs(point.y - origin.y)
      if max(across, along) >= Self.judgingDistance,
        !Self.isHorizontal(across: across, along: along)
      {
        state = .failed
        return
      }
    }
    super.touchesMoved(touches, with: event)
  }

  /// Whether a move of `across` points sideways and `along` points up or down is a horizontal move.
  static func isHorizontal(across: CGFloat, along: CGFloat) -> Bool { across > along }
}

/// The thumb of a slider in a look, as a picture, or a plain box where the skin has no picture.
private struct SliderThumb: View {
  let art: SliderArt
  let look: SliderArt.Look
  /// The place of the top left pixel of the thumb in the pixels of its window.
  let at: PixelPoint

  @Environment(\.skin) private var skin
  @Environment(\.pixelGrid) private var grid

  var body: some View {
    let size = art.thumbSize
    // The thumb counts its pixels from the top left pixel of its window.
    let inner = grid.placed(at: at)
    if art.hasLook {
      PixelSurface(
        drawing: PixelDrawing(
          width: size.width, height: size.height,
          ops: [
            .picture(
              art.picture(look), source: PixelRect(0, 0, size.width, size.height),
              at: PixelPoint(0, 0))
          ])
      )
      .environment(\.pixelOrigin, inner.origin)
    } else {
      let box = inner.size(width: size.width, height: size.height)
      Rectangle()
        .fill(skin.color(look == .disabled ? .buttonTextDisabled : .buttonFace))
        .overlay(Rectangle().stroke(skin.color(.buttonDark), lineWidth: 1))
        .frame(width: box.width, height: box.height)
    }
  }
}

/// A slider in a state, as a picture and nothing more: it answers no finger and VoiceOver does not
/// read it. The kit gallery draws the states that a finger holds for a moment, such as a thumb under
/// the finger, and the sliders that stand too close to a working one, with it. A screen uses
/// `KitSlider`.
public struct KitSliderSample: View {
  /// The look of the thumb.
  public enum State: Equatable, Sendable {
    case plain
    case held
    case disabled
  }

  private let kind: SliderKind
  private let share: Double
  private let state: State

  @Environment(\.skin) private var skin
  @Environment(\.pixelGrid) private var grid

  public init(_ kind: SliderKind, share: Double, state: State = .plain) {
    self.kind = kind
    self.share = share
    self.state = state
  }

  public var body: some View {
    let art = SliderArt(kind, skin: skin)
    SliderThumb(art: art, look: look, at: PixelPoint(art.thumbX(share: share), art.start.y))
      .offset(x: grid.edge(art.thumbX(share: share)), y: grid.edge(art.start.y))
      .accessibilityHidden(true)
  }

  private var look: SliderArt.Look {
    switch state {
    case .plain: .plain
    case .held: .held
    case .disabled: .disabled
    }
  }
}
