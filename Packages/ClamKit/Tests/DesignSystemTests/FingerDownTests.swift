import CoreGraphics
import Testing

@testable import DesignSystem

/// The pressed look of a button or a row from the touch of the finger (spec E-05, "The kit",
/// Button: pressed). The finger presses the piece while it stays on the area, and a scroll view
/// that takes the finger for a scroll ends the press.
@MainActor
@Suite struct FingerDownTests {
  private let area = CGRect(x: 0, y: 0, width: 44, height: 44)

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

  @Test func theRecordCountsTheLooksAndTheTaps() {
    let recorder = PressRecorder()
    #expect(recorder.summary == "pressed 0, last 0 ms, taps 0")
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
