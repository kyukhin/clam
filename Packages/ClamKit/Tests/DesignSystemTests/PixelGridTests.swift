import CoreGraphics
import Testing

@testable import DesignSystem

/// A pixel of the look lands on whole screen pixels, so no edge is soft (`docs/design/skin.md`,
/// "The windows and the pixel of the look"). The window is as wide as the screen, so `pixel` is not
/// a whole count of screen pixels and each edge moves to the nearest screen pixel.
@Suite struct PixelGridTests {
  /// The screen pixel of an edge, as the grid gives it.
  private func screen(_ points: CGFloat, _ phone: Phone) -> Int {
    Int((points * CGFloat(phone.scale)).rounded())
  }

  @Test(arguments: Phone.all)
  func eachEdgeIsOnAScreenPixel(phone: Phone) {
    let grid = phone.grid
    for n in 0...300 {
      let device = grid.edge(n) * CGFloat(phone.scale)
      #expect(abs(device - device.rounded()) < 1e-9, "\(n) \(phone)")
      #expect(screen(grid.edge(n), phone) == phone.edge(n), "\(n) \(phone)")
    }
  }

  @Test(arguments: Phone.all)
  func theWindowFillsTheWidthOfThePhoneToTheScreenPixel(phone: Phone) {
    let grid = phone.grid
    // 750, 1179 and 1320 screen pixels: the width of the phone, which is whole.
    #expect(screen(grid.edge(275), phone) == Int(phone.width * phone.scale))
    #expect(Int(phone.width * phone.scale) == [375.0: 750, 393: 1179, 440: 1320][phone.width])
  }

  @Test(arguments: Phone.all)
  func aPixelIsAWholeCountOfScreenPixelsOneMoreOrOneLessThanItsNeighbor(phone: Phone) {
    let grid = phone.grid
    var counts = Set<Int>()
    for n in 0..<275 {
      counts.insert(screen(grid.edge(n + 1) - grid.edge(n), phone))
    }
    // A pixel is 2.73, 4.29 or 4.8 screen pixels: two whole counts that differ by one.
    let low = Int((phone.pixel * phone.scale).rounded(.down))
    #expect(counts == [low, low + 1], "\(phone)")
  }

  @Test func aRectangleHasItsEdgesOnTheGrid() {
    let phone = Phone.reference
    let rect = phone.grid.rect(PixelRect(3, 5, 2, 1))
    #expect(screen(rect.minX, phone) == phone.edge(3))
    #expect(screen(rect.minY, phone) == phone.edge(5))
    #expect(screen(rect.width, phone) == phone.edge(5) - phone.edge(3))
    #expect(screen(rect.height, phone) == phone.edge(6) - phone.edge(5))
  }

  // MARK: A content over a picture

  @Test func aContentOverAPictureCountsFromTheTopLeftPixelOfThePicture() {
    // The lit word stereo stands at 241 of the main window and its top line 5 pixels later. On a
    // screen of 393 points `pixel` is 4.2873 screen pixels: the line is the edge 246 of the window,
    // 1054.67, so it starts at screen pixel 1055. Each of the two counted from its own top left
    // pixel gives 1033 and 21, which is 1054.
    let phone = Phone.reference
    let content = phone.grid.placed(at: PixelPoint(241, 41))
    #expect(screen(content.x(0), phone) == 0)
    #expect(screen(content.x(5), phone) + screen(phone.grid.edge(241), phone) == 1055)
    #expect(screen(phone.grid.edge(241), phone) == 1033)
    #expect(screen(phone.grid.edge(5), phone) == 21)
    #expect(screen(phone.grid.edge(246), phone) == 1055)
  }

  @Test(arguments: Phone.all)
  func theEdgesOfAContentAreTheEdgesOfThePictureUnderIt(phone: Phone) {
    let picture = phone.grid
    for start in [0, 1, 17, 241, 262] {
      let content = picture.placed(at: PixelPoint(start, start))
      for n in 0...40 {
        #expect(
          abs(picture.edge(start) + content.x(n) - picture.edge(start + n)) < 1e-9,
          "\(start) \(n) \(phone)")
        #expect(
          abs(picture.edge(start) + content.y(n) - picture.edge(start + n)) < 1e-9,
          "\(start) \(n) \(phone)")
      }
    }
  }

  @Test func aContentOfAContentCountsFromTheSamePicture() {
    let phone = Phone.smallest
    let inner = phone.grid.placed(at: PixelPoint(10, 3)).placed(at: PixelPoint(4, 8))
    #expect(inner.origin == PixelPoint(14, 11))
    #expect(abs(phone.grid.edge(14) + inner.x(6) - phone.grid.edge(20)) < 1e-9)
    #expect(abs(phone.grid.edge(11) + inner.y(2) - phone.grid.edge(13)) < 1e-9)
  }

  @Test func aSizeAndARectangleOfAContentUseTheEdgesOfThePicture() {
    let phone = Phone.reference
    let content = phone.grid.placed(at: PixelPoint(241, 41))
    let size = content.size(width: 27, height: 12)
    #expect(screen(size.width, phone) == phone.edge(268) - phone.edge(241))
    #expect(screen(size.height, phone) == phone.edge(53) - phone.edge(41))
    let rect = content.rect(PixelRect(5, 0, 3, 1))
    #expect(screen(rect.minX, phone) == phone.edge(246) - phone.edge(241))
    #expect(screen(rect.width, phone) == phone.edge(249) - phone.edge(246))
  }
}
