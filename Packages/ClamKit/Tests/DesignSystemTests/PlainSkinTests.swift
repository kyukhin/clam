import SwiftUI
import Testing

@testable import DesignSystem

/// The plain skin has system colors, the system font in place of each alphabet and no picture. It
/// is the value of the environment when nobody sets a skin (spec E-05, C3).
@Suite struct PlainSkinTests {
  private let skin = PlainSkin()

  private func resolved(_ name: ColorName, in scheme: ColorScheme) -> Color.Resolved {
    var environment = EnvironmentValues()
    environment.colorScheme = scheme
    return skin.color(name).resolve(in: environment)
  }

  @Test func theEnvironmentHasThePlainSkinWhenNobodySetsOne() {
    #expect(EnvironmentValues().skin is PlainSkin)
  }

  @Test func aSkinSetInTheEnvironmentIsTheOneThatIsRead() {
    struct Other: Skin {
      var appearance: SkinAppearance { .dark }
      func color(_ name: ColorName) -> Color { .pink }
      func picture(_ name: PictureName) -> Image? { nil }
      func alphabet(_ name: AlphabetName) -> Alphabet { .system(.title) }
    }
    var environment = EnvironmentValues()
    environment.skin = Other()
    #expect(environment.skin is Other)
    #expect(environment.skin.appearance == .dark)
  }

  @Test func thePlainSkinHasNoPicture() {
    for name in PictureName.allCases {
      #expect(skin.picture(name) == nil, "\(name.skinName)")
    }
  }

  @Test func thePlainSkinHasTheSystemFontInPlaceOfEachAlphabet() {
    for name in AlphabetName.allCases {
      guard case .system(let font) = skin.alphabet(name) else {
        Issue.record("\(name.skinName) is not a font of the system")
        continue
      }
      #expect(font == .body, "\(name.skinName)")
    }
  }

  @Test func theTextsAndTheBacksFollowTheLightAndTheDarkSetting() {
    for name in [ColorName.displayText, .displayBack, .displayTextDim, .screenBack] {
      #expect(
        resolved(name, in: .light) != resolved(name, in: .dark), "\(name.skinName)")
    }
  }

  @Test func theTextIsNotTheColorOfItsBack() {
    for scheme in [ColorScheme.light, .dark] {
      #expect(resolved(.displayText, in: scheme) != resolved(.displayBack, in: scheme))
    }
  }

  @Test func eachColorOfTheContractResolves() {
    for name in ColorName.allCases {
      let color = resolved(name, in: .light)
      #expect(color.opacity > 0, "\(name.skinName)")
    }
  }

  @Test func thePlainSkinAsksForTheLightLookOfIOS() {
    #expect(skin.appearance == .light)
    #expect(skin.appearance.colorScheme == .light)
    #expect(SkinAppearance.dark.colorScheme == .dark)
  }
}
