import SwiftUI
import Testing

@testable import DesignSystem

/// `pixel` is a rule: the width of the window divided by `window-width`, which is 275 (`docs/design/
/// skin.md`, "The windows and the pixel of the look"; spec E-05, "The skin contract", C3, C6 and C8).
/// The numbers are those of the table of widths of the document.
@MainActor
@Suite struct PixelRuleTests {
  private let document: SkinDocument
  private let skin = PlainSkin()

  init() throws {
    document = try SkinDocument.load()
  }

  // MARK: The table of widths

  @Test func theTableOfWidthsHasThirteenRows() {
    #expect(document.phones.count == 13)
  }

  @Test func eachRowOfTheTableOfWidthsHasItsPixelItsColumnsAndItsRow() throws {
    for row in document.phones {
      let phone = Phone(width: Double(row.width), scale: Double(row.scale))
      let name = Comment(rawValue: "\(row.width) points, \(row.scale) screen pixels for a point")
      #expect(abs(phone.pixel - row.pixel) < 0.001, name)
      // The 275 columns: how many of them have each count of screen pixels.
      var counts: [Int: Int] = [:]
      for column in 0..<275 { counts[phone.screenPixels(1, from: column), default: 0] += 1 }
      let given = Dictionary(uniqueKeysWithValues: row.columns.map { ($0.screen, $0.count) })
      #expect(counts == given, name)
      #expect(row.columns.map(\.count).reduce(0, +) == 275, name)
      // A row: 33 pixels of the look, in screen pixels and in points.
      let grid = phone.grid
      let screen = Int((grid.edge(33) * CGFloat(phone.scale)).rounded())
      #expect(screen == row.rowScreenPixels, name)
      #expect(abs(Double(grid.edge(33)) - row.rowPoints) < 0.01, name)
    }
  }

  // MARK: The rule

  @Test func pixelIsTheWidthOfTheWindowDividedByTheWidthOfTheWindowInPixels() {
    #expect(NumberName.windowWidth.standard == .pixels(275))
    for width in [320.0, 375, 393, 440] {
      #expect(PixelRule.pixel(width: width, in: skin) == width / 275)
    }
  }

  @Test func outsideAStagePixelIsThatOfTheReferencePhone() {
    #expect(PixelRule.referencePixel == 393.0 / 275.0)
    #expect(EnvironmentValues().pixel == PixelRule.referencePixel)
  }

  @Test func theWindowIsAsWideAsTheScreenOnEachPhone() {
    let widths = [375.0: 750, 393: 1179, 440: 1320]
    for phone in Phone.all {
      #expect(phone.edge(275) == widths[phone.width], "\(phone)")
    }
  }

  // MARK: A stage

  /// What a piece in a stage reads from its environment.
  private final class Seen {
    var pixel: Double?
  }

  private struct Probe: View {
    let seen: Seen
    @Environment(\.pixel) private var pixel

    var body: some View {
      seen.pixel = pixel
      return Color.clear.frame(width: 10, height: 10)
    }
  }

  private func render(_ view: some View, phone: Phone) throws -> CGImage {
    let renderer = ImageRenderer(content: view.environment(\.displayScale, phone.scale))
    renderer.scale = phone.scale
    return try #require(renderer.cgImage)
  }

  @Test(arguments: Phone.all)
  func inAStagePixelIsTheWidthOfTheStageDividedBy275InTheFirstFrame(phone: Phone) throws {
    let seen = Seen()
    let image = try render(
      PixelStage(height: 116) { Probe(seen: seen) }.frame(width: phone.width), phone: phone)
    #expect(seen.pixel == phone.width / 275, "\(phone)")
    // The stage is as wide as the phone, and as high as 116 pixels of the look to a screen pixel.
    #expect(image.width == Int(phone.width * phone.scale), "\(phone)")
    #expect(image.height == phone.edge(116), "\(phone)")
  }

  @Test func aStageOfAnotherWidthHasAnotherPixel() throws {
    let seen = Seen()
    _ = try render(
      PixelStage(height: 20) { Probe(seen: seen) }.frame(width: 320), phone: .smallest)
    #expect(seen.pixel == 320.0 / 275)
  }

  @Test func aStageTakesTheWidthOfItsParentAndAViewOutsideItDoesNot() throws {
    let inside = Seen()
    let outside = Seen()
    _ = try render(
      VStack(spacing: 0) {
        PixelStage(height: 20) { Probe(seen: inside) }
        Probe(seen: outside)
      }
      .frame(width: 440), phone: .widest)
    #expect(inside.pixel == 440.0 / 275)
    #expect(outside.pixel == PixelRule.referencePixel)
  }

  @Test func aStageWithAGivenWidthAndPixelGivesItToItsContent() throws {
    let seen = Seen()
    let image = try render(
      PixelStage(width: 393, pixel: 1.25, height: 100) { Probe(seen: seen) }, phone: .reference)
    #expect(seen.pixel == 1.25)
    #expect(image.width == 393 * 3)
    #expect(image.height == 375)
  }

  // MARK: tap-min

  @Test func tapMinIs33And31And28PixelsOnThePhonesAnd33OnDisplayZoom() {
    #expect(PixelRule.tapMinPixels(pixel: 375.0 / 275, in: skin) == 33)
    #expect(PixelRule.tapMinPixels(pixel: 393.0 / 275, in: skin) == 31)
    #expect(PixelRule.tapMinPixels(pixel: 440.0 / 275, in: skin) == 28)
    // 44 points are 37.8 pixels at 320 points wide, and `tap-min` has 33 pixels at most there.
    #expect(PixelRule.tapMinPixels(pixel: 320.0 / 275, in: skin) == 33)
  }

  @Test func aTapAreaIsAtLeast44PointsOnThePhonesAnd384OnDisplayZoom() {
    for width in [375.0, 390, 393, 402, 414, 420, 428, 430, 440] {
      let points = PixelRule.tapMinPoints(pixel: width / 275, in: skin)
      #expect(points >= 44, "\(width)")
      #expect(points < 46, "\(width)")
    }
    let zoom = PixelRule.tapMinPoints(pixel: 320.0 / 275, in: skin)
    #expect(abs(zoom - 38.4) < 0.05)
  }

  @Test func tapMinIsAWholeCountOfPixelsAtEachWidthOfTheTable() {
    for row in document.phones {
      let pixel = Double(row.width) / 275
      let count = PixelRule.tapMinPixels(pixel: pixel, in: skin)
      #expect(count <= 33, "\(row.width)")
      #expect(Double(count) * pixel >= min(44, 33 * pixel) - 1e-9, "\(row.width)")
      // One pixel fewer is under 44 points, unless the count is the most.
      #expect(count == 33 || Double(count - 1) * pixel < 44, "\(row.width)")
    }
  }

  // MARK: A row of a list

  @Test func aRowIsAWholeCountOfScreenPixelsHighAtEachWidthOfTheTable() {
    for row in document.phones {
      let phone = Phone(width: Double(row.width), scale: Double(row.scale))
      let screen = phone.grid.edge(33) * CGFloat(phone.scale)
      #expect(abs(screen - screen.rounded()) < 1e-9, "\(row.width) \(row.scale)")
    }
  }

  @Test(arguments: Phone.all)
  func aRowIs90Or141Or158ScreenPixelsAndSevenRowsAre630Or987Or1106(phone: Phone) {
    let rowPoints = phone.grid.edge(33)
    let rowScreen = Int((rowPoints * CGFloat(phone.scale)).rounded())
    #expect(rowScreen == [375.0: 90, 393: 141, 440: 158][phone.width], "\(phone)")
    #expect(7 * rowScreen == [375.0: 630, 393: 987, 440: 1106][phone.width], "\(phone)")
    // A list moves by whole screen pixels: at each offset each row stands on a whole screen pixel.
    for offset in 0..<(2 * rowScreen) {
      for index in 0..<8 {
        let top =
          (CGFloat(index) * rowPoints - CGFloat(offset) / CGFloat(phone.scale))
          * CGFloat(phone.scale)
        if abs(top - top.rounded()) > 1e-6 {
          Issue.record("row \(index) at offset \(offset) is not on a screen pixel, \(phone)")
          return
        }
      }
    }
  }
}
