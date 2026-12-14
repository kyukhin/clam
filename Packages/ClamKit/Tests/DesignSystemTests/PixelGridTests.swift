import CoreGraphics
import Testing

@testable import DesignSystem

/// A pixel of the look lands on whole screen pixels, so no edge is soft (`docs/design/skin.md`,
/// "The windows and the pixel of the look").
@Suite struct PixelGridTests {
  @Test func onThreeScreenPixelsForAPointAPixelIsFourScreenPixels() {
    let grid = PixelGrid(pixel: 4.0 / 3.0, scale: 3)
    for n in [0, 1, 7, 100, 275] {
      #expect((grid.edge(n) * 3).rounded() == CGFloat(n * 4), "\(n)")
    }
    #expect((grid.rect(PixelRect(10, 14, 275, 116)).width * 3).rounded() == 1100)
  }

  @Test func onTwoScreenPixelsForAPointEachEdgeIsOnAScreenPixel() {
    let grid = PixelGrid(pixel: 4.0 / 3.0, scale: 2)
    for n in 0...300 {
      let device = grid.edge(n) * 2
      #expect(device == device.rounded(), "\(n)")
    }
  }

  @Test func onTwoScreenPixelsAPixelIsTwoOrThreeScreenPixelsAndTheWholeIsExact() {
    let grid = PixelGrid(pixel: 4.0 / 3.0, scale: 2)
    var widths = Set<Int>()
    for n in 0..<275 {
      widths.insert(Int((grid.edge(n + 1) - grid.edge(n)) * 2))
    }
    #expect(widths == [2, 3])
    // 275 pixels of 8/3 screen pixels are 733 and a third: the end is the nearest screen pixel.
    #expect(grid.edge(275) * 2 == 733)
    // One pixel of three is a screen pixel narrower: in 3 pixels the width is 8 screen pixels.
    #expect(Int((grid.edge(3) - grid.edge(0)) * 2) == 8)
  }

  @Test func aRectangleHasItsEdgesOnTheGrid() {
    let grid = PixelGrid(pixel: 4.0 / 3.0, scale: 3)
    let rect = grid.rect(PixelRect(3, 5, 2, 1))
    #expect((rect.minX * 3).rounded() == 12)
    #expect((rect.minY * 3).rounded() == 20)
    #expect((rect.width * 3).rounded() == 8)
    #expect((rect.height * 3).rounded() == 4)
  }
}
