import Testing

@testable import DesignSystem

/// The lamps of a progress mark (spec E-05, "The kit", Progress mark, C10): one lamp for each 10
/// percent, to the nearest lamp, a share over 0 lights one lamp at least, and only 100 percent
/// lights all ten.
@MainActor
@Suite struct ProgressMarkTests {
  @Test func theThreeStatesOfThePageLightNoneFourAndTenLamps() {
    #expect(ProgressLamps.lit(percent: 0, of: 10) == 0)
    #expect(ProgressLamps.lit(percent: 37, of: 10) == 4)
    #expect(ProgressLamps.lit(percent: 100, of: 10) == 10)
  }

  @Test func aShareOverZeroLightsOneLampAtLeast() {
    #expect(ProgressLamps.lit(percent: 0.001, of: 10) == 1)
    #expect(ProgressLamps.lit(percent: 1, of: 10) == 1)
    #expect(ProgressLamps.lit(percent: 10, of: 10) == 1)
    #expect(ProgressLamps.lit(percent: 14, of: 10) == 1)
    #expect(ProgressLamps.lit(percent: 15, of: 10) == 2)
  }

  /// The rows of the pages: 37, 92, 12, 64, 5 and 81 percent (`kit.html`, K5, and `library.html`,
  /// L2). A rule that rounds up lights 2 lamps for 12, 7 for 64 and 9 for 81 percent.
  @Test func theSharesOfTheRowsOfThePagesLightTheLampsThePagesDraw() {
    let page: [(Double, Int)] = [
      (0, 0), (5, 1), (12, 1), (37, 4), (64, 6), (81, 8), (92, 9), (100, 10),
    ]
    for (percent, lit) in page {
      #expect(ProgressLamps.lit(percent: percent, of: 10) == lit, "\(percent) percent")
    }
  }

  @Test func onlyAHundredPercentLightsAllTheLamps() {
    #expect(ProgressLamps.lit(percent: 99, of: 10) == 9)
    #expect(ProgressLamps.lit(percent: 99.9, of: 10) == 9)
    #expect(ProgressLamps.lit(percent: 95, of: 10) == 9)
    #expect(ProgressLamps.lit(percent: 100, of: 10) == 10)
    for percent in stride(from: 0.5, to: 100, by: 0.5) {
      #expect(ProgressLamps.lit(percent: percent, of: 10) < 10, "\(percent)")
    }
  }

  @Test func aShareOutsideTheRangeIsCutToIt() {
    #expect(ProgressLamps.lit(percent: -5, of: 10) == 0)
    #expect(ProgressLamps.lit(percent: 250, of: 10) == 10)
  }

  @Test func eachTenPercentAddsALampAndTheCountNeverFalls() {
    var before = 0
    for percent in 0...100 {
      let lit = ProgressLamps.lit(percent: Double(percent), of: 10)
      #expect(lit >= before, "\(percent)")
      #expect(lit - before <= 1, "\(percent)")
      before = lit
    }
  }

  @Test func theDrawingHasTenLampsOf3By5AtAStepOf4WithTheLitOnesFirst() {
    let drawing = ProgressMark.drawing(percent: 37, in: TestSkin())
    #expect(drawing.width == 39)
    #expect(drawing.height == 5)
    #expect(drawing.ops.count == 10)
    #expect(drawing.ops[0] == .fill(PixelRect(0, 0, 3, 5), .lampOn))
    #expect(drawing.ops[3] == .fill(PixelRect(12, 0, 3, 5), .lampOn))
    #expect(drawing.ops[4] == .fill(PixelRect(16, 0, 3, 5), .lampOff))
    #expect(drawing.ops[9] == .fill(PixelRect(36, 0, 3, 5), .lampOff))
  }

  @Test func theLampsOfTheDrawingMatchTheCount() {
    for (percent, lit) in [(0.0, 0), (37, 4), (100, 10)] {
      let ops = ProgressMark.drawing(percent: percent, in: TestSkin()).ops
      let on = ops.filter {
        if case .fill(_, .lampOn) = $0 { return true }
        return false
      }
      #expect(on.count == lit, "\(percent) percent")
    }
  }
}
