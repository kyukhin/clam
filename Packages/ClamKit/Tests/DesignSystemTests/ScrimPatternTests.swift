import SwiftUI
import Testing
import UIKit

@testable import DesignSystem

/// The pattern behind a confirmation (spec E-07, C12; the rule of `scrim` in `docs/design/skin.md`,
/// "The windows and the pixel of the look"). The squares are one pixel of the look, they count from
/// the top left pixel of the screen, each edge follows the rule of a picture, and the square in
/// column `c` and row `r` has the color when `c` plus `r` is an even number.
@MainActor
@Suite struct ScrimPatternTests {
  /// A screen: its size in points and its screen pixels for a point.
  struct Screen: CustomStringConvertible, Sendable {
    let phone: Phone
    let height: Double
    var description: String { "\(phone), \(height) points high" }
    var size: CGSize { CGSize(width: phone.width, height: height) }
  }

  /// The three widths, each with the height of a phone that has it.
  nonisolated static let screens = [
    Screen(phone: .smallest, height: 667), Screen(phone: .reference, height: 852),
    Screen(phone: .widest, height: 956),
  ]

  private static let color: [UInt8] = [10, 20, 30, 255]

  private func pattern(_ screen: Screen) -> ScrimPattern {
    ScrimPattern(size: screen.size, scale: screen.phone.scale, columns: 275)
  }

  /// The bytes of the pixel at `x` and `y` of the bitmap.
  private func pixel(_ bytes: [UInt8], _ pattern: ScrimPattern, _ x: Int, _ y: Int) -> [UInt8] {
    let index = (y * pattern.width + x) * 4
    return Array(bytes[index..<index + 4])
  }

  @Test(arguments: screens)
  func thePatternHas275ColumnsAndAsManyRowsAsTheScreenNeedsWithTheLastOneCut(screen: Screen) {
    let found = pattern(screen)
    #expect(found.columns == 275, "\(screen)")
    #expect(found.width == screen.phone.edge(275), "\(screen)")
    #expect(found.height == Int((screen.height * screen.phone.scale).rounded()), "\(screen)")
    // The last row starts on the screen and ends on it or under it. The row before it ends on it.
    #expect(screen.phone.edge(found.rows - 1) < found.height, "\(screen)")
    #expect(screen.phone.edge(found.rows) >= found.height, "\(screen)")
  }

  @Test func aScreenOf393By852PointsHas275ColumnsAnd597RowsOfSquares() {
    let found = pattern(Self.screens[1])
    #expect(found.columns == 275)
    #expect(found.rows == 597)
    // A square is 4 or 5 screen pixels wide and high at 3 screen pixels for a point.
    for n in 0..<found.columns {
      #expect([4, 5].contains(found.edge(n + 1) - found.edge(n)), "\(n)")
    }
  }

  @Test(arguments: screens)
  func eachEdgeIsWhereTheRuleOfAPictureGivesIt(screen: Screen) {
    let found = pattern(screen)
    for n in stride(from: 0, through: found.rows, by: 7) {
      #expect(found.edge(n) == screen.phone.edge(n), "edge \(n), \(screen)")
    }
    #expect(found.edge(0) == 0)
    #expect(found.edge(275) == found.width, "\(screen)")
  }

  @Test(arguments: screens)
  func theSquareInColumn0AndRow0HasTheColorAndTheNextOnesAlternate(screen: Screen) {
    let found = pattern(screen)
    #expect(found.isColored(column: 0, row: 0))
    #expect(!found.isColored(column: 1, row: 0))
    #expect(!found.isColored(column: 0, row: 1))
    #expect(found.isColored(column: 1, row: 1))
    #expect(found.isColored(column: 274, row: 0) == (274 % 2 == 0))
    let bytes = found.bytes(color: Self.color)
    #expect(pixel(bytes, found, 0, 0) == Self.color, "\(screen)")
    #expect(pixel(bytes, found, found.edge(1), 0) == [0, 0, 0, 0], "\(screen)")
    #expect(pixel(bytes, found, 0, found.edge(1)) == [0, 0, 0, 0], "\(screen)")
    #expect(pixel(bytes, found, found.edge(1), found.edge(1)) == Self.color, "\(screen)")
  }

  @Test(arguments: screens)
  func eachScreenPixelHasTheColorOfItsSquareAndTheLastRowIsCut(screen: Screen) {
    let found = pattern(screen)
    let bytes = found.bytes(color: Self.color)
    #expect(bytes.count == found.width * found.height * 4, "\(screen)")
    // The first and the last screen pixel of each square, in every 5th column and row of squares,
    // and the whole last row, which the screen cuts.
    var rows = Set(stride(from: 0, to: found.rows, by: 5))
    rows.insert(found.rows - 1)
    for row in rows {
      for column in stride(from: 0, to: 275, by: 5) {
        let want = found.isColored(column: column, row: row) ? Self.color : [0, 0, 0, 0]
        let left = found.edge(column)
        let right = found.edge(column + 1) - 1
        let top = found.edge(row)
        let bottom = min(found.edge(row + 1), found.height) - 1
        for (x, y) in [(left, top), (right, top), (left, bottom), (right, bottom)] {
          #expect(pixel(bytes, found, x, y) == want, "square \(column), \(row), \(screen)")
        }
      }
    }
  }

  @Test(arguments: screens)
  func halfOfTheSquaresHaveTheColor(screen: Screen) {
    let found = pattern(screen)
    let bytes = found.bytes(color: Self.color)
    let colored = stride(from: 3, to: bytes.count, by: 4).filter { bytes[$0] == 255 }.count
    let share = Double(colored) / Double(found.width * found.height)
    #expect(abs(share - 0.5) < 0.01, "\(screen): \(share)")
  }

  @Test func aScreenWithNoWidthHasNoRowAndNoBitmap() {
    let found = ScrimPattern(size: CGSize(width: 0, height: 800), scale: 3, columns: 275)
    #expect(found.rows == 0)
    #expect(found.bytes(color: Self.color).isEmpty)
    #expect(found.image(color: Self.color) == nil)
  }

  // MARK: The view

  /// The render of the view over a screen, in screen pixels.
  private func render(_ screen: Screen) throws -> (bytes: [UInt8], width: Int, height: Int) {
    let renderer = ImageRenderer(
      content: KitScrim().frame(width: screen.phone.width, height: screen.height)
        .environment(\.skin, TestSkin()).environment(\.displayScale, screen.phone.scale))
    renderer.scale = screen.phone.scale
    let image = try #require(renderer.cgImage)
    var bytes = [UInt8](repeating: 0, count: image.width * image.height * 4)
    let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
    try bytes.withUnsafeMutableBytes { buffer in
      let context = try #require(
        CGContext(
          data: buffer.baseAddress, width: image.width, height: image.height, bitsPerComponent: 8,
          bytesPerRow: image.width * 4, space: space,
          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
      context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    }
    return (bytes, image.width, image.height)
  }

  @Test(arguments: screens)
  func theViewDrawsThePatternOverTheWholeScreenInTheColorOfTheSkin(screen: Screen) throws {
    let found = pattern(screen)
    let drawn = try render(screen)
    #expect(drawn.width == found.width && drawn.height == found.height, "\(screen)")
    // The skin of the tests gives the gray 0.5 to each color: 128 is 0.5 of 255, rounded.
    let colored: [UInt8] = [128, 128, 128, 255]
    func read(_ x: Int, _ y: Int) -> [UInt8] {
      let index = (y * drawn.width + x) * 4
      return Array(drawn.bytes[index..<index + 4])
    }
    for (column, row) in [(0, 0), (1, 0), (0, 1), (1, 1), (273, 5), (274, 5), (100, 300)] {
      let x = found.edge(column) + 1
      let y = found.edge(row) + 1
      let want = found.isColored(column: column, row: row) ? colored : [0, 0, 0, 0]
      let got = read(x, y)
      #expect(got[3] == want[3], "square \(column), \(row), \(screen): alpha \(got)")
      for part in 0..<3 {
        #expect(abs(Int(got[part]) - Int(want[part])) <= 1, "square \(column), \(row), \(screen)")
      }
    }
    // The last screen row belongs to a square that the screen cuts.
    let last = drawn.height - 1
    #expect(read(0, last)[3] == (found.isColored(column: 0, row: found.rows - 1) ? 255 : 0))
  }
}
