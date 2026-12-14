import SwiftUI
import Testing

@testable import DesignSystem

/// What a panel draws under its content: the picture, or a plain box where the skin has none (spec
/// E-05, "The skin contract": a piece without a picture draws a plain box).
@MainActor
@Suite struct PanelDrawingTests {
  @Test func aSkinWithPicturesGivesThePartOfThePictureThePanelShows() {
    let crop = PixelRect(9, 20, 96, 46)
    let drawing = Panel<EmptyView>.drawing(of: .windowMain, crop: crop, in: TestSkin())
    #expect(drawing.width == 96)
    #expect(drawing.height == 46)
    #expect(drawing.ops == [.picture(.windowMain, source: crop, at: PixelPoint(0, 0))])
  }

  @Test func aSkinWithoutPicturesGivesAPlainBoxOfTheSameSize() {
    let crop = PixelRect(0, 0, 275, 116)
    let drawing = Panel<EmptyView>.drawing(of: .windowMain, crop: crop, in: PlainSkin())
    #expect(drawing.width == 275)
    #expect(drawing.height == 116)
    #expect(drawing.ops == [.fill(PixelRect(0, 0, 275, 116), .frameFace)])
  }
}
