import SwiftUI
import UIKit

/// Whether a finger that went down on a piece still presses it. The finger presses the piece from
/// the moment it touches the area, and stops pressing it when it leaves the area, when it moves
/// farther than `releaseDistance` (the move after which a scroll view takes the finger for a
/// scroll), or when it lifts. A finger that has stopped pressing does not press again.
struct PressTracker: Equatable {
  /// How far the finger moves, in points, before it is no longer a press. The scroll view of iOS
  /// starts to scroll after a move of this size.
  static let releaseDistance: CGFloat = 10

  private(set) var isPressed = false
  private var start = CGPoint.zero

  /// The finger goes down at `point`, in the space of `area`.
  mutating func down(at point: CGPoint, in area: CGRect) {
    start = point
    isPressed = area.contains(point)
  }

  /// The finger goes down at `point`, and a press that begins asks `port` once for the vibration of
  /// `view`. A touch outside the area asks nothing, and nothing asks with VoiceOver on, which has
  /// haptics of its own. A move and the lift ask no more.
  @MainActor
  mutating func down(
    at point: CGPoint, in area: CGRect, asking port: any PressPort, on view: UIView,
    isVoiceOverRunning: Bool
  ) {
    down(at: point, in: area)
    if isPressed && !isVoiceOverRunning { port.pressBegan(on: view) }
  }

  /// The finger moves to `point`.
  mutating func move(to point: CGPoint, in area: CGRect) {
    guard isPressed else { return }
    if !area.contains(point) || hypot(point.x - start.x, point.y - start.y) > Self.releaseDistance {
      isPressed = false
    }
  }

  /// The finger lifts, or the touch is cancelled.
  mutating func end() {
    isPressed = false
  }
}

/// A recognizer that begins at the touch of a finger, and not after the delay with which a scroll
/// view hands a touch to its content: it follows the finger and nothing more. It never stops
/// another recognizer and never cancels a touch, so a tap, a scroll and a slider work as before.
final class FingerDownRecognizer: UIGestureRecognizer {
  private var tracked: UITouch?

  override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
    guard tracked == nil, let touch = touches.first else {
      for touch in touches { ignore(touch, for: event) }
      return
    }
    tracked = touch
    state = .began
  }

  override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
    guard let tracked, touches.contains(tracked) else { return }
    state = .changed
  }

  override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
    guard let tracked, touches.contains(tracked) else { return }
    state = .ended
  }

  override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
    guard let tracked, touches.contains(tracked) else { return }
    state = .cancelled
  }

  override func reset() {
    tracked = nil
  }
}

/// The finger on a piece, from its first touch. A SwiftUI `Button` that stands in a scroll view
/// gets its touch about 0.15 s late, as the scroll view waits to see whether the touch is a scroll,
/// and for a quick tap it gets the touch and the lift together, so its `isPressed` never shows. This
/// gesture is told at once, so a piece shows its pressed look from the touch.
private struct FingerDown: UIGestureRecognizerRepresentable {
  let isEnabled: Bool
  /// The area that presses, in points from the top left corner of the piece.
  let area: CGSize
  /// The binding that follows the finger, or nil for a piece that has no pressed look.
  let isDown: Binding<Bool>?
  /// The port that a press that begins asks for a vibration.
  let port: any PressPort

  final class Coordinator: NSObject, UIGestureRecognizerDelegate {
    var tracker = PressTracker()

    func gestureRecognizer(
      _ gestureRecognizer: UIGestureRecognizer,
      shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
    ) -> Bool { true }
  }

  func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }

  func makeUIGestureRecognizer(context: Context) -> FingerDownRecognizer {
    let recognizer = FingerDownRecognizer()
    recognizer.cancelsTouchesInView = false
    recognizer.delaysTouchesBegan = false
    recognizer.delaysTouchesEnded = false
    recognizer.delegate = context.coordinator
    return recognizer
  }

  func updateUIGestureRecognizer(_ recognizer: FingerDownRecognizer, context: Context) {
    recognizer.isEnabled = isEnabled
  }

  func handleUIGestureRecognizerAction(_ recognizer: FingerDownRecognizer, context: Context) {
    let rect = CGRect(origin: .zero, size: area)
    var tracker = context.coordinator.tracker
    switch recognizer.state {
    case .began:
      if let view = recognizer.view {
        tracker.down(
          at: context.converter.localLocation, in: rect, asking: port,
          on: view, isVoiceOverRunning: UIAccessibility.isVoiceOverRunning)
      } else {
        tracker.down(at: context.converter.localLocation, in: rect)
      }
    case .changed:
      tracker.move(to: context.converter.localLocation, in: rect)
    default:
      tracker.end()
    }
    context.coordinator.tracker = tracker
    if let isDown, isDown.wrappedValue != tracker.isPressed {
      isDown.wrappedValue = tracker.isPressed
    }
  }
}

/// Puts `FingerDown` on a view, with the port that the environment holds at that view.
private struct FingerDownModifier: ViewModifier {
  let isDown: Binding<Bool>?
  let area: CGSize
  let isEnabled: Bool

  @Environment(\.pressPort) private var port

  func body(content: Content) -> some View {
    content.gesture(FingerDown(isEnabled: isEnabled, area: area, isDown: isDown, port: port))
  }
}

extension View {
  /// Sets `isDown` while a finger presses the view, from the touch of the finger. The view has the
  /// size `area` in points, and a finger outside it does not press. A disabled view is pressed by
  /// no finger. The touch asks the port of the environment for a vibration.
  func fingerDown(_ isDown: Binding<Bool>, in area: CGSize, isEnabled: Bool = true) -> some View {
    modifier(FingerDownModifier(isDown: isDown, area: area, isEnabled: isEnabled))
  }

  /// A view that only asks for the vibration at the touch, with no pressed look to show. The
  /// square with the cross of a task window is one. A disabled view asks for none.
  func fingerDown(in area: CGSize, isEnabled: Bool) -> some View {
    modifier(FingerDownModifier(isDown: nil, area: area, isEnabled: isEnabled))
  }
}

/// A record of the pressed look of the pieces, for the UI test of the gallery: how long each pressed
/// look stood, how many taps a piece answered and how many vibrations it asked for. It is set in the
/// environment by a screen that wants it, and a piece reports to it when it is there. It is the port
/// of the vibration too, and asks iOS for nothing. It changes no look and no action.
@MainActor
@Observable
public final class PressRecorder: PressPort {
  public private(set) var looks = 0
  public private(set) var lastDuration: Double = 0
  public private(set) var taps = 0
  public private(set) var vibrations = 0
  private var shownAt: Double?

  public init() {}

  /// The summary a test reads: how many pressed looks were shown, how long the last one stood in
  /// milliseconds, how many taps were answered and how many vibrations were asked for.
  public var summary: String {
    "pressed \(looks), last \(Int((lastDuration * 1000).rounded())) ms, taps \(taps), "
      + "vibrations \(vibrations)"
  }

  public func pressBegan(on view: UIView) {
    vibrations += 1
  }

  func reportTap() {
    taps += 1
  }

  func report(isShown: Bool) {
    let now = ProcessInfo.processInfo.systemUptime
    if isShown {
      shownAt = now
    } else if let shownAt {
      looks += 1
      lastDuration = now - shownAt
      self.shownAt = nil
    }
  }
}

extension EnvironmentValues {
  /// The record of the pressed looks, or nil when no screen asks for it.
  @Entry public var pressRecorder: PressRecorder?
}

extension View {
  /// Reports to the record of the environment each time `isShown` changes.
  func reportPressedLook(_ isShown: Bool, to recorder: PressRecorder?) -> some View {
    onChange(of: isShown) { _, now in recorder?.report(isShown: now) }
  }
}
