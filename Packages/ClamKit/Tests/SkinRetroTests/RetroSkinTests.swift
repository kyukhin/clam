import DesignSystem
import Foundation
import Testing

@testable import SkinRetro

/// What the retro skin is as a whole: the dark look of iOS, the standard numbers and places, and
/// the `switch` without `default` (spec E-05, "The retro skin"; the follow-up of #142, F3).
@Suite struct RetroSkinTests {
  private let skin = RetroSkin()

  @Test func theSkinAsksForTheDarkLookOfWhatIOSDraws() {
    #expect(skin.appearance == .dark)
  }

  @Test func theSkinGivesNoOtherNumberAndNoOtherPlaceThanTheStandardOnes() {
    for name in NumberName.allCases { #expect(skin.number(name) == name.standard, "\(name)") }
    for name in PlaceName.allCases { #expect(skin.place(name) == name.standard, "\(name)") }
  }

  @Test func eachAlphabetIsABitmapAlphabet() {
    for name in AlphabetName.allCases {
      if case .bitmap = skin.alphabet(name) { continue }
      Issue.record("\(name.skinName) is not a bitmap alphabet")
    }
  }

  @Test func aSwitchOfTheSkinHasNoDefault() throws {
    let files = Repository.files(below: "Packages/ClamKit/Sources/SkinRetro")
      .filter { $0.hasSuffix(".swift") }
    #expect(files.count >= 4)
    for path in files {
      let text = try String(contentsOf: Repository.url(path), encoding: .utf8)
      let lines = text.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
      #expect(!lines.contains { $0.hasPrefix("default:") || $0.hasPrefix("default :") }, "\(path)")
    }
  }

  @Test func theModuleImportsNoModuleOfTheProjectButTheDesignSystem() throws {
    let others = [
      "Localization", "FeatureAbout", "SourceAPI", "ContractSuite", "SourceFake", "PlayerCore",
      "FeatureSoundCheck", "CarPlayUI",
    ]
    for path in Repository.files(below: "Packages/ClamKit/Sources/SkinRetro")
    where path.hasSuffix(".swift") {
      let text = try String(contentsOf: Repository.url(path), encoding: .utf8)
      for other in others {
        #expect(!text.contains("import \(other)"), "\(path) imports \(other)")
      }
    }
  }
}
