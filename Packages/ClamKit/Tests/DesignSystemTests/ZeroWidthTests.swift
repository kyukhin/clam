import SwiftUI
import Testing

@testable import DesignSystem

/// The rows of a system-font letter grid stand on the grid of the bitmap branch, and a stage of
/// width 0 (`pixel` 0) does not stop the app.
@MainActor
@Suite struct ZeroWidthTests {
  private let skin = PlainSkin()

  // MARK: The rows of the system font

  @Test func fourRowsOfTheSystemFontStandOnTheGridAt393PointsAnd3ScreenPixels() {
    let grid = Phone.reference.grid
    let lineStep = 12
    var top = 0
    var tops: [Int] = []
    for line in 0..<4 {
      tops.append(top)
      let height = PixelLetterGrid.rowHeight(line, lineStep: lineStep, grid: grid)
      top += Int((height * 3).rounded())
    }
    // The edges `grid.y` gives for the lines: 0, 51.45, 102.9 and 154.35 screen pixels, to the
    // nearest screen pixel.
    #expect(tops == [0, 51, 103, 154])
    #expect(top == 206)
    #expect(top == Int((grid.y(4 * lineStep) * 3).rounded()))
  }

  @Test(arguments: Phone.all)
  func eachRowOfTheSystemFontStartsWhereTheGridPutsItsLine(phone: Phone) {
    let grid = phone.grid
    var top: CGFloat = 0
    for line in 0..<9 {
      #expect(abs(top - grid.y(line * 12)) < 1e-9, "\(phone), row \(line)")
      top += PixelLetterGrid.rowHeight(line, lineStep: 12, grid: grid)
    }
    #expect(abs(top - grid.y(9 * 12)) < 1e-9, "\(phone)")
  }

  // MARK: A stage of width 0

  @Test(arguments: [0.0, -1, .infinity, .nan])
  func tapMinOfAPixelThatIsNotAboveZeroOrNotFiniteIsTheMostPixels(pixel: Double) {
    #expect(PixelRule.tapMinPixels(pixel: pixel, in: skin) == PixelRule.tapMinMostPixels)
  }

  @Test func tapMinOfPixel0IsNoPoints() {
    #expect(PixelRule.tapMinPoints(pixel: 0, in: skin) == 0)
  }

  @Test func tapMinStaysTheSameAtTheRealWidths() {
    let wanted = [320.0: 33, 375: 33, 393: 31, 440: 28]
    for (width, pixels) in wanted {
      #expect(PixelRule.tapMinPixels(pixel: width / 275, in: skin) == pixels, "\(width)")
    }
  }

  private func render(_ view: some View) {
    let renderer = ImageRenderer(content: view.environment(\.displayScale, 3))
    renderer.scale = 3
    _ = renderer.cgImage
  }

  @Test func aStageOfWidth0DoesNotStopTheApp() {
    render(PixelStage(height: 116) { Color.red }.frame(width: 0))
    render(PixelStage(width: 0, pixel: 0, height: 116) { Color.red }.frame(width: 0))
    #expect(PixelRule.pixel(width: 0, in: skin) == 0)
  }

  @Test func aListInAStageOfWidth0DoesNotStopTheApp() {
    let list = KitList(
      rowCount: 10, rowsHeight: 329,
      row: { index in KitRowContent(title: "Row \(index)", label: "Row \(index)") })
    render(
      PixelStage(width: 0, pixel: 0, height: 116) { list }.environment(\.skin, TestSkin.listWidths))
    render(
      PixelStage(height: 116) { list }.frame(width: 0).environment(\.skin, TestSkin.listWidths))
  }

  @Test func aTapAreaInAStageOfWidth0DoesNotStopTheApp() {
    render(
      PixelStage(width: 0, pixel: 0, height: 116) {
        Color.clear.frame(
          width: PixelRule.tapMinPoints(pixel: 0, in: PlainSkin()),
          height: PixelRule.tapMinPoints(pixel: 0, in: PlainSkin()))
      })
  }
}
