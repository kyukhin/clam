import SwiftUI

@testable import DesignSystem

/// A skin of the tests that gives one place another value and everything else as `TestSkin` does,
/// so a test can tell a piece that reads its place from the skin from one that holds its numbers.
struct MovedPlaceSkin: Skin {
  let name: PlaceName
  let place: Place
  private let base = TestSkin()

  var appearance: SkinAppearance { base.appearance }

  func color(_ name: ColorName) -> Color { base.color(name) }

  func picture(_ name: PictureName) -> Image? { base.picture(name) }

  func alphabet(_ name: AlphabetName) -> Alphabet { base.alphabet(name) }

  func place(_ asked: PlaceName) -> Place { asked == name ? place : asked.standard }
}
