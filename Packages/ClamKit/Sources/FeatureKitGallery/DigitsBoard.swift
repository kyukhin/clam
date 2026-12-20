import DesignSystem
import Localization
import SwiftUI

/// K15. The digits of the time display, the narrow digits of a time with hours, and the two numbers
/// and the two words of the main window for a file of 128 kbps and 44 kHz with two channels, of 64
/// and 22 with one channel, of 8 and 8 with two, and for no file.
struct DigitsBoard: View {
  private typealias Strings = KitGalleryStrings

  private let readoutCrop = PixelRect(107, 39, 163, 15)

  private let wide: [PictureName] = [
    .digit0, .digit1, .digit2, .digit3, .digit4, .digit5, .digit6, .digit7, .digit8, .digit9,
  ]
  private let narrow: [PictureName] = [
    .digitNarrow0, .digitNarrow1, .digitNarrow2, .digitNarrow3, .digitNarrow4, .digitNarrow5,
    .digitNarrow6, .digitNarrow7, .digitNarrow8, .digitNarrow9,
  ]

  var body: some View {
    PixelStage(width: boardWidth, pixel: boardPixel, height: 180) {
      Note(Strings.digitsStudy).pixelPlaced(x: 12, y: 4)
      ForEach(wide.indices, id: \.self) { index in
        FlatPicture(wide[index], color: .timeText).pixelPlaced(x: 14 + 12 * index, y: 16)
      }
      FlatPicture(.digitColon, color: .timeColon).pixelPlaced(x: 135, y: 16)
      FlatPicture(.digitMinus, color: .timeText).pixelPlaced(x: 141, y: 16)

      Note(Strings.digitsNarrow).pixelPlaced(x: 12, y: 36)
      ForEach(narrow.indices, id: \.self) { index in
        FlatPicture(narrow[index], color: .timeText).pixelPlaced(x: 14 + 9 * index, y: 48)
      }
      FlatPicture(.digitNarrowColon, color: .timeColon).pixelPlaced(x: 105, y: 48)
      FlatPicture(.digitNarrowMinus, color: .timeText).pixelPlaced(x: 109, y: 48)

      readout(Strings.digitsStereo, bitRate: 128, sampleRate: 44, lit: .stereo, y: 68)
      readout(Strings.digitsMono, bitRate: 64, sampleRate: 22, lit: .mono, y: 95)
      readout(Strings.digitsSmall, bitRate: 8, sampleRate: 8, lit: .stereo, y: 122)
      readout(Strings.digitsNone, bitRate: nil, sampleRate: nil, lit: .none, y: 149)
    }
  }

  /// A note and, 10 pixels under it, the part of the main window with the numbers and the words.
  private func readout(
    _ note: String, bitRate: Int?, sampleRate: Int?, lit: ChannelWords.Lit, y: Int
  ) -> some View {
    ZStack(alignment: .topLeading) {
      Note(note).pixelPlaced(x: 12, y: y)
      Panel(.windowMain, crop: readoutCrop) {
        ReadoutNumber(
          .bitRate, value: bitRate, label: Strings.readoutBitRate(bitRate ?? 0))
        ReadoutNumber(
          .sampleRate, value: sampleRate, label: Strings.readoutSampleRate(sampleRate ?? 0))
        ChannelWords(lit, label: lit == .mono ? Strings.readoutMono : Strings.readoutStereo)
      }
      .pixelPlaced(x: 10, y: y + 10)
    }
  }
}
