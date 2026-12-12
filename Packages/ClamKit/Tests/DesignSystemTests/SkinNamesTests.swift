import Testing

@testable import DesignSystem

/// The names of the contract are the names of `docs/design/skin.md` (spec E-05, C3), but for
/// `window-equalizer`, which a later release adds.
@Suite struct SkinNamesTests {
  private let document: SkinDocument

  init() throws {
    document = try SkinDocument.load()
  }

  @Test func theDocumentHasEachTable() {
    #expect(document.colors.count == 47)
    #expect(document.alphabets.count == 4)
    #expect(document.numbers.count == 50)
    #expect(document.places.count == 37)
    #expect(document.pictures.count == 52)
  }

  @Test func eachColorNameIsACaseAndEachCaseIsAName() {
    #expect(Set(ColorName.allCases.map(\.skinName)) == Set(document.colors.map(\.name)))
    #expect(ColorName.allCases.count == document.colors.count)
  }

  @Test func eachAlphabetNameIsACaseAndEachCaseIsAName() {
    #expect(Set(AlphabetName.allCases.map(\.skinName)) == Set(document.alphabets.map(\.name)))
    #expect(AlphabetName.allCases.count == document.alphabets.count)
  }

  @Test func eachNumberNameIsACaseAndEachCaseIsAName() {
    #expect(Set(NumberName.allCases.map(\.skinName)) == Set(document.numbers.map(\.name)))
    #expect(NumberName.allCases.count == document.numbers.count)
  }

  @Test func eachPlaceNameIsACaseAndEachCaseIsAName() {
    #expect(Set(PlaceName.allCases.map(\.skinName)) == Set(document.places.map(\.name)))
    #expect(PlaceName.allCases.count == document.places.count)
  }

  @Test func thePictureNamesAreThoseOfTheDocumentButTheEqualizerWindow() {
    let names = Set(document.pictures.map(\.name)).subtracting(["window-equalizer"])
    #expect(Set(PictureName.allCases.map(\.skinName)) == names)
    #expect(PictureName.allCases.count == document.pictures.count - 1)
    #expect(!PictureName.allCases.map(\.skinName).contains("window-equalizer"))
  }

  @Test func aNameIsTheNameOfTheDocumentInCamelCase() {
    #expect(ColorName.displayText.skinName == "display-text")
    #expect(NumberName.windowWidth.skinName == "window-width")
    #expect(PlaceName.mainNumber1.skinName == "main-number-1")
    #expect(PictureName.digitNarrow0.skinName == "digit-narrow-0")
    #expect(PictureName.digit0.skinName == "digit-0")
    #expect(AlphabetName.fontDisplay.skinName == "font-display")
  }

  @Test func noNameHasTwoCases() {
    #expect(Set(ColorName.allCases.map(\.skinName)).count == ColorName.allCases.count)
    #expect(Set(NumberName.allCases.map(\.skinName)).count == NumberName.allCases.count)
    #expect(Set(PlaceName.allCases.map(\.skinName)).count == PlaceName.allCases.count)
    #expect(Set(PictureName.allCases.map(\.skinName)).count == PictureName.allCases.count)
  }
}
