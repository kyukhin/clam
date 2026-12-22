import CoreGraphics
import Testing
import UIKit

@testable import DesignSystem

/// The pressed look of a button or a row from the touch of the finger (spec E-05, "The kit",
/// Button: pressed). The finger presses the piece while it stays on the area, and a scroll view
/// that takes the finger for a scroll ends the press. A press that begins asks the port for one
/// vibration (spec E-05, "The vibration"); a counter stands in for the port.
@MainActor
@Suite struct FingerDownTests {
  private let area = CGRect(x: 0, y: 0, width: 44, height: 44)

  /// A port that counts the asks and keeps the view of each.
  private final class CountingPort: PressPort {
    private(set) var views: [UIView] = []
    var count: Int { views.count }

    func pressBegan(on view: UIView) { views.append(view) }
  }

  private func touch(
    _ tracker: inout PressTracker, at point: CGPoint, port: CountingPort, on view: UIView,
    isVoiceOverRunning: Bool = false
  ) {
    tracker.down(
      at: point, in: area, asking: port, on: view, isVoiceOverRunning: isVoiceOverRunning)
  }

  @Test func aFingerThatGoesDownOnTheAreaPressesAtOnce() {
    var tracker = PressTracker()
    #expect(!tracker.isPressed)
    tracker.down(at: CGPoint(x: 22, y: 22), in: area)
    #expect(tracker.isPressed)
  }

  @Test func aFingerThatGoesDownOutsideTheAreaDoesNotPress() {
    var tracker = PressTracker()
    tracker.down(at: CGPoint(x: 50, y: 22), in: area)
    #expect(!tracker.isPressed)
    tracker.move(to: CGPoint(x: 20, y: 22), in: area)
    #expect(!tracker.isPressed, "a finger that comes onto the area from outside does not press")
  }

  @Test func theEdgesOfTheAreaPress() {
    var tracker = PressTracker()
    tracker.down(at: CGPoint(x: 0, y: 0), in: area)
    #expect(tracker.isPressed)
    tracker.down(at: CGPoint(x: 43.9, y: 43.9), in: area)
    #expect(tracker.isPressed)
  }

  @Test func aSmallMoveOnTheAreaKeepsThePress() {
    var tracker = PressTracker()
    tracker.down(at: CGPoint(x: 22, y: 22), in: area)
    tracker.move(to: CGPoint(x: 26, y: 24), in: area)
    #expect(tracker.isPressed, "the finger of a tap wobbles a little")
  }

  @Test func aMoveFartherThanTheScrollDistanceEndsThePress() {
    var tracker = PressTracker()
    tracker.down(at: CGPoint(x: 10, y: 10), in: CGRect(x: 0, y: 0, width: 300, height: 300))
    tracker.move(
      to: CGPoint(x: 10, y: 10 + PressTracker.releaseDistance + 1),
      in: CGRect(x: 0, y: 0, width: 300, height: 300))
    #expect(!tracker.isPressed, "the scroll view has the finger")
  }

  @Test func aMoveOffTheAreaEndsThePress() {
    var tracker = PressTracker()
    tracker.down(at: CGPoint(x: 40, y: 22), in: area)
    tracker.move(to: CGPoint(x: 46, y: 22), in: area)
    #expect(!tracker.isPressed)
  }

  @Test func aFingerThatStoppedPressingDoesNotPressAgainWhenItComesBack() {
    var tracker = PressTracker()
    tracker.down(at: CGPoint(x: 22, y: 22), in: area)
    tracker.move(to: CGPoint(x: 60, y: 22), in: area)
    tracker.move(to: CGPoint(x: 22, y: 22), in: area)
    #expect(!tracker.isPressed)
  }

  @Test func theLiftEndsThePressAndTheNextTouchStartsAgain() {
    var tracker = PressTracker()
    tracker.down(at: CGPoint(x: 22, y: 22), in: area)
    tracker.end()
    #expect(!tracker.isPressed)
    tracker.down(at: CGPoint(x: 22, y: 22), in: area)
    #expect(tracker.isPressed)
  }

  @Test func aTouchThatBeginsAPressAsksOnceForTheViewThatWasPressed() {
    let port = CountingPort()
    let view = UIView()
    var tracker = PressTracker()
    touch(&tracker, at: CGPoint(x: 22, y: 22), port: port, on: view)
    #expect(port.count == 1)
    #expect(port.views.first === view)
  }

  @Test func aMoveAScrollAndTheLiftAskNoMore() {
    let port = CountingPort()
    var tracker = PressTracker()
    touch(&tracker, at: CGPoint(x: 22, y: 22), port: port, on: UIView())
    tracker.move(to: CGPoint(x: 24, y: 23), in: area)
    tracker.move(to: CGPoint(x: 22, y: 22 + PressTracker.releaseDistance + 20), in: area)
    #expect(!tracker.isPressed, "the finger scrolls")
    tracker.move(to: CGPoint(x: 22, y: 22), in: area)
    tracker.end()
    #expect(port.count == 1, "a touch that becomes a scroll vibrated once, at the touch")
  }

  @Test func eachNewTouchAsksAgain() {
    let port = CountingPort()
    var tracker = PressTracker()
    for _ in 0..<3 {
      touch(&tracker, at: CGPoint(x: 22, y: 22), port: port, on: UIView())
      tracker.end()
    }
    #expect(port.count == 3)
  }

  @Test func aTouchOutsideTheAreaAsksNothing() {
    let port = CountingPort()
    var tracker = PressTracker()
    touch(&tracker, at: CGPoint(x: 50, y: 22), port: port, on: UIView())
    tracker.move(to: CGPoint(x: 20, y: 22), in: area)
    tracker.end()
    #expect(port.count == 0)
  }

  @Test func withVoiceOverOnATouchAsksNothingAndStillPresses() {
    let port = CountingPort()
    var tracker = PressTracker()
    touch(&tracker, at: CGPoint(x: 22, y: 22), port: port, on: UIView(), isVoiceOverRunning: true)
    #expect(port.count == 0)
    #expect(tracker.isPressed, "VoiceOver changes the vibration and not the look")
  }

  @Test func theRecordIsAPortAndCountsTheVibrationsInItsSummary() {
    let recorder = PressRecorder()
    var tracker = PressTracker()
    tracker.down(
      at: CGPoint(x: 22, y: 22), in: area, asking: recorder, on: UIView(),
      isVoiceOverRunning: false)
    #expect(recorder.vibrations == 1)
    #expect(recorder.summary == "pressed 0, last 0 ms, taps 0, vibrations 1")
  }

  /// A `UIWindow` needs a scene (`init(windowScene:)`), and a unit test has none. The port with a
  /// window is run in the app: `KitGalleryUITests` and the device check.
  @Test func theRealPortAsksNothingOfIOSForAViewThatHasNoWindow() {
    let port = ImpactPressPort()
    port.pressBegan(on: UIView())
    #expect(port.windowCount == 0)
  }

  @Test func theRecordCountsTheLooksAndTheTaps() {
    let recorder = PressRecorder()
    #expect(recorder.summary == "pressed 0, last 0 ms, taps 0, vibrations 0")
    recorder.report(isShown: true)
    recorder.report(isShown: false)
    recorder.reportTap()
    #expect(recorder.looks == 1)
    #expect(recorder.taps == 1)
    #expect(recorder.lastDuration >= 0)
    recorder.report(isShown: false)
    #expect(recorder.looks == 1, "a look that was not shown is not counted")
  }
}
