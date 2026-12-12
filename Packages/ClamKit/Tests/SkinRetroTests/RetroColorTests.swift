import DesignSystem
import SwiftUI
import Testing
import UIKit

@testable import SkinRetro

/// The retro skin gives each color the value of `docs/design/skin.md` (spec E-05, C4).
@Suite struct RetroColorTests {
  private let document: SkinDocument
  private let skin = RetroSkin()

  init() throws {
    document = try SkinDocument.load()
  }

  /// The red, green and blue of a color as whole numbers of 0 to 255, and its alpha.
  private func channels(_ color: Color) -> (red: Int, green: Int, blue: Int, alpha: Double) {
    var red: CGFloat = 0
    var green: CGFloat = 0
    var blue: CGFloat = 0
    var alpha: CGFloat = 0
    UIColor(color).getRed(&red, green: &green, blue: &blue, alpha: &alpha)
    return (
      Int((red * 255).rounded()), Int((green * 255).rounded()), Int((blue * 255).rounded()), alpha
    )
  }

  @Test func theDocumentHasTheColorsOfTheContract() {
    #expect(document.colors.count == 47)
    #expect(Set(ColorName.allCases.map(\.skinName)) == Set(document.colors.map(\.name)))
  }

  @Test func eachColorHasTheValueOfTheDocument() throws {
    for row in document.colors {
      let name = try #require(ColorName.allCases.first { $0.skinName == row.name })
      #expect(row.value.count == 7 && row.value.hasPrefix("#"), "\(row.name)")
      let expected = try #require(UInt32(row.value.dropFirst(), radix: 16))
      let color = channels(skin.color(name))
      #expect(color.red == Int(expected >> 16 & 255), "\(row.name) red")
      #expect(color.green == Int(expected >> 8 & 255), "\(row.name) green")
      #expect(color.blue == Int(expected & 255), "\(row.name) blue")
    }
  }

  @Test func eachColorIsFlat() {
    for name in ColorName.allCases {
      #expect(channels(skin.color(name)).alpha == 1, "\(name.skinName)")
    }
  }

  @Test func theColorsDoNotFollowTheLightAndDarkSettingOfIOS() {
    for name in ColorName.allCases {
      let color = UIColor(skin.color(name))
      let inLight = components(
        of: color.resolvedColor(with: UITraitCollection(userInterfaceStyle: .light)))
      let inDark = components(
        of: color.resolvedColor(with: UITraitCollection(userInterfaceStyle: .dark)))
      #expect(inLight == inDark, "\(name.skinName)")
    }
  }

  private func components(of color: UIColor) -> [CGFloat] {
    var red: CGFloat = 0
    var green: CGFloat = 0
    var blue: CGFloat = 0
    var alpha: CGFloat = 0
    color.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
    return [red, green, blue, alpha]
  }
}
