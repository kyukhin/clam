import SwiftUI

/// A skin: one value that gives the look. It answers each name of each of the five kinds of
/// `docs/design/skin.md` (spec E-05, "The skin contract"), and it names the look of what iOS draws.
///
/// The names of a kind are a closed list (`ColorName`, `NumberName`, `PlaceName`, `PictureName`
/// and `AlphabetName`). A skin answers colors, pictures and alphabets with a `switch` over the
/// list and no `default`, so the compiler refuses a skin that lacks a value. A skin has each number
/// and each place of `skin.md` when it gives no other, so it needs to answer neither.
public protocol Skin: Sendable {
  /// The look of what iOS draws: dark or light.
  var appearance: SkinAppearance { get }

  func color(_ name: ColorName) -> Color

  /// The value of `skin.md`, unless the skin gives another.
  func number(_ name: NumberName) -> Quantity

  /// The value of `skin.md`, unless the skin gives another.
  func place(_ name: PlaceName) -> Place

  /// The picture, with the count of pixels of `name.pixelSize`. Nil for a skin that has no picture.
  func picture(_ name: PictureName) -> Image?

  func alphabet(_ name: AlphabetName) -> Alphabet
}

extension Skin {
  public func number(_ name: NumberName) -> Quantity { name.standard }

  public func place(_ name: PlaceName) -> Place { name.standard }

  /// A number in points, for a `pixel` of points: a number in pixels of the look is that many times
  /// `pixel` (`PixelRule`). A number in another unit is the number itself.
  public func points(_ name: NumberName, pixel: Double) -> Double {
    let quantity = number(name)
    switch quantity.unit {
    case .pixels: return quantity.value * pixel
    case .points, .seconds, .count, .perSecond: return quantity.value
    }
  }
}

extension EnvironmentValues {
  /// The skin that a piece reads. The app target sets it at the root of the phone scene. The value
  /// of an environment that nobody set is the plain skin.
  @Entry public var skin: any Skin = PlainSkin()
}
