import DesignSystem
import Localization
import SwiftUI

/// K7. The slider: the long kind at 0, the middle, 1, under the finger and disabled, and the small
/// kind at the same states and the green one. A slider is a working slider when its area of 44
/// points does not touch the area of another: the page stands the sliders closer than that, so the
/// others are pictures. A thumb under the finger is a picture too, as a finger holds it for a moment.
/// The area of the disabled long slider stands 7 points higher than its thumb's middle, so it does
/// not touch the areas of the two sliders under it.
struct SliderBoard: View {
  private typealias Strings = KitGalleryStrings
  private typealias Identifier = KitGalleryView.Identifier

  private let longCrop = PixelRect(12, 70, 256, 14)
  private let smallCrop = PixelRect(105, 56, 70, 15)
  private let greenCrop = PixelRect(175, 56, 42, 15)

  @State private var longStart = 0.0
  @State private var longEnd = 1.0
  @State private var longDisabled = 0.5
  @State private var volumeStart = 0.0
  @State private var volumeMiddle = 0.5
  @State private var balance = 0.5

  var body: some View {
    PixelStage(width: boardWidth, pixel: boardPixel, height: 196) {
      Note(Strings.sliderZero).pixelPlaced(x: 12, y: 4)
      long(y: 14) {
        KitSlider(
          .long, value: $longStart, label: Strings.sliderPosition, valueText: percent
        )
        .accessibilityIdentifier(Identifier.sliderLongStart)
      }
      Note(Strings.sliderMiddle).pixelPlaced(x: 12, y: 30)
      long(y: 40) { KitSliderSample(.long, share: 0.5) }
      Note(Strings.sliderOne).pixelPlaced(x: 12, y: 56)
      long(y: 66) {
        KitSlider(.long, value: $longEnd, label: Strings.sliderPosition, valueText: percent)
          .accessibilityIdentifier(Identifier.sliderLongEnd)
      }
      Note(Strings.sliderHeld).pixelPlaced(x: 12, y: 82)
      long(y: 92) { KitSliderSample(.long, share: 0.5, state: .held) }
      Note(Strings.sliderDisabled).pixelPlaced(x: 12, y: 108)
      long(y: 118) {
        KitSlider(
          .long, value: $longDisabled, label: Strings.sliderPosition, valueText: percent,
          bandShift: -7
        )
        .disabled(true)
        .accessibilityIdentifier(Identifier.sliderLongDisabled)
      }

      Note(Strings.sliderZero).pixelPlaced(x: 12, y: 136)
      small(x: 12, y: 146) {
        KitSlider(.volume, value: $volumeStart, label: Strings.sliderVolume, valueText: percent)
          .accessibilityIdentifier(Identifier.sliderVolumeStart)
      }
      Note(Strings.sliderMiddle).pixelPlaced(x: 104, y: 136)
      small(x: 104, y: 146) {
        KitSlider(.volume, value: $volumeMiddle, label: Strings.sliderVolume, valueText: percent)
          .accessibilityIdentifier(Identifier.sliderVolumeMiddle)
      }
      Note(Strings.sliderOne).pixelPlaced(x: 196, y: 136)
      small(x: 196, y: 146) { KitSliderSample(.volume, share: 1) }

      Note(Strings.sliderHeld).pixelPlaced(x: 12, y: 164)
      small(x: 12, y: 174) { KitSliderSample(.volume, share: 0.5, state: .held) }
      Note(Strings.sliderDisabled).pixelPlaced(x: 104, y: 164)
      small(x: 104, y: 174) { KitSliderSample(.volume, share: 0.5, state: .disabled) }
      Note(Strings.sliderGreen).pixelPlaced(x: 200, y: 164)
      Panel(.windowMain, crop: greenCrop) {
        KitSlider(.balance, value: $balance, label: Strings.sliderBalance, valueText: percent)
          .accessibilityIdentifier(Identifier.sliderBalance)
      }
      .pixelPlaced(x: 200, y: 174)
    }
  }

  private func percent(_ share: Double) -> String {
    Strings.sliderPercent(Int((share * 100).rounded()))
  }

  private func long<Content: View>(y: Int, @ViewBuilder content: () -> Content) -> some View {
    Panel(.windowMain, crop: longCrop, content: content).pixelPlaced(x: 10, y: y)
  }

  private func small<Content: View>(
    x: Int, y: Int, @ViewBuilder content: () -> Content
  ) -> some View {
    Panel(.windowMain, crop: smallCrop, content: content).pixelPlaced(x: x, y: y)
  }
}
