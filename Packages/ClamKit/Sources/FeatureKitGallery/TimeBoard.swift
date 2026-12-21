import DesignSystem
import Localization
import SwiftUI

/// K3. The time display in its six states: 0 seconds, 59:59, 1:00:00, 99:59:59, a minus sign and no
/// time. The lamps are not lit and no sign stands, as the page draws it.
struct TimeBoard: View {
  /// The part of the main window around the time, as the page crops it.
  private let crop = PixelRect(9, 20, 96, 46)

  var body: some View {
    PixelStage(height: 184) {
      sample(
        KitGalleryStrings.timeZero, .seconds(0), KitGalleryStrings.timeZeroLabel, x: 2, y: 4)
      sample(
        KitGalleryStrings.timeMinute, .seconds(59 * 60 + 59), KitGalleryStrings.timeMinuteLabel,
        x: 140, y: 4)
      sample(
        KitGalleryStrings.timeHour, .seconds(3600), KitGalleryStrings.timeHourLabel, x: 2, y: 64)
      sample(
        KitGalleryStrings.timeLongest, .seconds(TimeReading.longest),
        KitGalleryStrings.timeLongestLabel, x: 140, y: 64)
      sample(
        KitGalleryStrings.timeMinus, .seconds(12 * 60 + 34, isNegative: true),
        KitGalleryStrings.timeMinusLabel, x: 2, y: 124)
      sample(KitGalleryStrings.timeNone, .none, KitGalleryStrings.timeNoneLabel, x: 140, y: 124)
    }
  }

  /// A note and, 10 pixels under it, the part of the window with the time.
  private func sample(
    _ note: String, _ reading: TimeReading, _ label: String, x: Int, y: Int
  ) -> some View {
    ZStack(alignment: .topLeading) {
      Note(note).pixelPlaced(x: x, y: y)
      Panel(.windowMain, crop: crop) {
        TimeDisplay(reading, label: label)
      }
      .pixelPlaced(x: x, y: y + 10)
    }
  }
}
