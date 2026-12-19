import SwiftUI

/// The lamps of a progress mark that are lit for a share. One lamp lights for each 10 percent, to
/// the nearest lamp: the pages light 4 lamps for 37, 1 for 12, 6 for 64 and 8 for 81 percent
/// (`docs/design/screens/kit.html`, boards K5 and K11, and `library.html`, frame L2). A share over
/// 0 lights one lamp at least, and only 100 percent lights all of them. Under 0 and over 100
/// percent the share is cut to that range.
enum ProgressLamps {
  static func lit(percent: Double, of count: Int) -> Int {
    guard percent > 0 else { return 0 }
    guard percent < 100 else { return count }
    let nearest = Int((percent * Double(count) / 100).rounded())
    return min(count - 1, max(1, nearest))
  }
}

/// A progress mark (spec E-05, "The kit", Progress mark): ten lamps for a share from 0 to 100
/// percent. It is a decoration: VoiceOver does not read it, and the row or the screen that holds
/// it says the share in words.
public struct ProgressMark: View {
  private let percent: Double

  @Environment(\.skin) private var skin

  public init(percent: Double) {
    self.percent = percent
  }

  public var body: some View {
    PixelSurface(drawing: Self.drawing(percent: percent, in: skin))
      .accessibilityHidden(true)
  }

  /// The lamps over their own top left corner: the lit ones, then the ones that are not lit.
  static func drawing(percent: Double, in skin: any Skin) -> PixelDrawing {
    let count = Int(skin.number(.progressLamps).value)
    let width = Int(skin.number(.progressLampWidth).value)
    let height = Int(skin.number(.progressLampHeight).value)
    let step = Int(skin.number(.progressLampStep).value)
    let lit = ProgressLamps.lit(percent: percent, of: count)
    let ops = (0..<count).map { index in
      PixelOp.fill(
        PixelRect(index * step, 0, width, height), index < lit ? .lampOn : .lampOff)
    }
    return PixelDrawing(width: (count - 1) * step + width, height: height, ops: ops)
  }
}
