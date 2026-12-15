import SwiftUI

/// The busy mark of a message and of a task window: two lamps that light in turn, each for
/// `busy-step` seconds. With Reduce Motion on, the first lamp is lit and stands
/// (`docs/design/screens/sign-in.html` and `library.html`, "Not in a picture").
enum BusyClock {
  /// Which of the two lamps is lit at `time`, in seconds, from 0: the first or the second.
  static func litLamp(at time: Double, step: Double, reduceMotion: Bool) -> Int {
    guard !reduceMotion, step > 0 else { return 0 }
    let turn = Int(floor(time / step))
    return ((turn % 2) + 2) % 2
  }

  /// The two lamps in pixels of the look, from the top left lamp, and the lit one.
  static func ops(lit: Int, size: Int, gap: Int) -> [PixelOp] {
    [
      .fill(PixelRect(0, 0, size, size), lit == 0 ? .lampOn : .lampOff),
      .fill(PixelRect(size + gap, 0, size, size), lit == 1 ? .lampOn : .lampOff),
    ]
  }
}

/// The lamps of a busy mark at their place, `size` pixels wide each. They run while `isRunning`;
/// the view that holds them gives the place with `pixelPlaced`. A decoration: VoiceOver does not
/// read it.
struct BusyLamps: View {
  let isRunning: Bool

  @Environment(\.skin) private var skin
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    let step = skin.number(.busyStep).value
    Group {
      if isRunning && !reduceMotion {
        TimelineView(.periodic(from: Date(timeIntervalSinceReferenceDate: 0), by: step)) {
          context in
          lamps(
            lit: BusyClock.litLamp(
              at: context.date.timeIntervalSinceReferenceDate, step: step, reduceMotion: false))
        }
      } else {
        lamps(lit: 0)
      }
    }
    .accessibilityHidden(true)
  }

  private func lamps(lit: Int) -> some View {
    let size = Int(skin.number(.lampSize).value)
    let gap = Int(skin.number(.lampGap).value)
    return PixelSurface(
      drawing: PixelDrawing(
        width: 2 * size + gap, height: size, ops: BusyClock.ops(lit: lit, size: size, gap: gap)))
  }
}
