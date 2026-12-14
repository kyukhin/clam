import DesignSystem
import SwiftUI
import Testing

@testable import SkinRetro

/// The kit draws a window picture larger by `pixel`, with hard edges (spec E-05, C6). On a phone of
/// 3 screen pixels for a point a pixel of the look is 4 by 4 screen pixels.
@MainActor
@Suite struct RetroPanelTests {
  private let skin = RetroSkin()

  /// The render of a view on a phone of `scale` screen pixels for a point.
  private func render(_ view: some View, scale: CGFloat) throws -> Pixels {
    let renderer = ImageRenderer(
      content: view.environment(\.skin, skin).environment(\.displayScale, scale))
    renderer.scale = scale
    return try Pixels.fromImage(try #require(renderer.cgImage))
  }

  /// The first block of 4 by 4 screen pixels that is not the one color of its pixel of the file,
  /// as a text, or nil.
  private func firstBlockDifference(of picture: String, in screen: Pixels) throws -> String? {
    let file = try Pixels.fromSVG(named: picture)
    guard screen.width == file.width * 4, screen.height == file.height * 4 else {
      return
        "the screen is \(screen.width) by \(screen.height), the file \(file.width) by \(file.height)"
    }
    for y in 0..<file.height {
      for x in 0..<file.width {
        for dy in 0..<4 {
          for dx in 0..<4 where screen.color(x: x * 4 + dx, y: y * 4 + dy) != file.color(x: x, y: y)
          {
            return "file pixel \(x), \(y), screen offset \(dx), \(dy)"
          }
        }
      }
    }
    return nil
  }

  @Test func windowMainIsDrawnFourByFourScreenPixelsForEachPixelOfItsFile() throws {
    let screen = try render(Panel(.windowMain), scale: 3)
    #expect(try firstBlockDifference(of: "window-main", in: screen) == nil)
  }

  @Test func theOtherWindowPicturesAreDrawnTheSameWay() throws {
    for (name, picture) in [
      ("window-list-top", PictureName.windowListTop),
      ("window-list-bottom", .windowListBottom),
      ("window-sign-in-top", .windowSignInTop),
    ] {
      let screen = try render(Panel(picture), scale: 3)
      #expect(try firstBlockDifference(of: name, in: screen) == nil, "\(name)")
    }
  }

  @Test func aPartOfAPictureHasTheSamePixels() throws {
    let part = PixelRect(9, 20, 96, 46)
    let screen = try render(Panel(.windowMain, crop: part), scale: 3)
    let file = try Pixels.fromSVG(named: "window-main")
    #expect(screen.width == 96 * 4)
    #expect(screen.height == 46 * 4)
    for y in 0..<part.height {
      for x in 0..<part.width {
        let expected = file.color(x: part.x + x, y: part.y + y)
        #expect(screen.color(x: x * 4 + 2, y: y * 4 + 1) == expected, "at \(x), \(y)")
      }
    }
  }
}
