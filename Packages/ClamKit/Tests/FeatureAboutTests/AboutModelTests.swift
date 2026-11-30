import Testing

@testable import FeatureAbout

@Suite struct AboutModelTests {
  private let version = "CFBundleShortVersionString"
  private let build = "CFBundleVersion"

  @Test func aBuiltAppGivesTheThreeLinesOfTheScreen() {
    let model = AboutModel(infoDictionary: [version: "0.1.0", build: "202612011530"])
    #expect(model.title == "Clam")
    #expect(model.versionLine == "Version 0.1.0")
    #expect(model.buildLine == "Build 202612011530")
  }

  @Test func otherKeysOfTheDictionaryDoNotMatter() {
    let model = AboutModel(
      infoDictionary: ["CFBundleName": "Other", version: "1.2.3", build: "7", "Extra": 1])
    #expect(model.title == "Clam")
    #expect(model.versionLine == "Version 1.2.3")
    #expect(model.buildLine == "Build 7")
  }

  @Test func withoutTheVersionTheLineSaysUnknownAndTheBuildStays() {
    let model = AboutModel(infoDictionary: [build: "202612011530"])
    #expect(model.title == "Clam")
    #expect(model.versionLine == "Version unknown")
    #expect(model.buildLine == "Build 202612011530")
  }

  @Test func withoutTheBuildTheLineSaysUnknownAndTheVersionStays() {
    let model = AboutModel(infoDictionary: [version: "0.1.0"])
    #expect(model.title == "Clam")
    #expect(model.versionLine == "Version 0.1.0")
    #expect(model.buildLine == "Build unknown")
  }

  @Test func withoutBothKeysBothLinesSayUnknown() {
    let model = AboutModel(infoDictionary: [:])
    #expect(model.title == "Clam")
    #expect(model.versionLine == "Version unknown")
    #expect(model.buildLine == "Build unknown")
  }

  @Test func aValueThatIsNoStringCountsAsMissing() {
    let model = AboutModel(infoDictionary: [version: 1.5, build: 202_612_011_530])
    #expect(model.versionLine == "Version unknown")
    #expect(model.buildLine == "Build unknown")
  }

  @Test func oneValueThatIsNoStringDoesNotSpoilTheOther() {
    let model = AboutModel(infoDictionary: [version: ["0.1.0"], build: "5"])
    #expect(model.versionLine == "Version unknown")
    #expect(model.buildLine == "Build 5")
  }

  @Test func anEmptyStringCountsAsMissing() {
    let model = AboutModel(infoDictionary: [version: "", build: ""])
    #expect(model.versionLine == "Version unknown")
    #expect(model.buildLine == "Build unknown")
  }

  @Test func theLinesFollowTheValuesOfTheDictionary() {
    let first = AboutModel(infoDictionary: [version: "0.1.0", build: "1"])
    let second = AboutModel(infoDictionary: [version: "0.2.0", build: "2"])
    #expect(first != second)
    #expect(first == AboutModel(infoDictionary: [version: "0.1.0", build: "1"]))
  }
}
