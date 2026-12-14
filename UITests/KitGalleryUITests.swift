import XCTest

/// Starts the app and checks the controls of the kit gallery, which stands under the two stubs of
/// stage 1 (spec E-05, C8, C9 and C11). The controls are found by their label, with their trait and
/// their state, as VoiceOver finds them; the identifiers of `KitGalleryView.Identifier` are written
/// out here on purpose, so a changed identifier fails the test. The app is launched with
/// `-ClamOutputVolume 0`, as every launch is.
@MainActor
final class KitGalleryUITests: XCTestCase {
  /// A control of the boards: its label, how many of them there are with that label and state, and
  /// its state.
  private struct Control {
    let label: String
    let count: Int
    let isEnabled: Bool
    let isSelected: Bool
  }

  /// The ten buttons of the boards K1 to K14 that are built: the working buttons of K6. A button
  /// under the finger is a picture and no control.
  private let controls: [Control] = [
    Control(label: "Play", count: 1, isEnabled: true, isSelected: false),
    Control(label: "Play", count: 1, isEnabled: false, isSelected: false),
    Control(label: "Remove books", count: 1, isEnabled: true, isSelected: true),
    Control(label: "Back", count: 2, isEnabled: true, isSelected: false),
    Control(label: "Sort", count: 1, isEnabled: true, isSelected: false),
    Control(label: "Sort", count: 1, isEnabled: true, isSelected: true),
    Control(label: "Try again", count: 1, isEnabled: true, isSelected: false),
    Control(label: "Try again", count: 1, isEnabled: false, isSelected: false),
    Control(label: "Remove", count: 1, isEnabled: true, isSelected: false),
  ]

  /// The size of the tap target of PRD M13, in points.
  private let tapMin: CGFloat = 44
  /// The frame of an element is a float: a tap target of 44 points can read 43.99999999999997.
  private let tolerance: CGFloat = 0.01

  override func setUpWithError() throws {
    continueAfterFailure = false
  }

  private func launchApp(plain: Bool = false) -> XCUIApplication {
    let app = XCUIApplication()
    app.launchArguments = ["-ClamOutputVolume", "0"] + (plain ? ["-ClamSkin", "plain"] : [])
    app.launch()
    return app
  }

  /// The buttons with a label in a state: the buttons of the gallery are found as VoiceOver finds
  /// them, by label, and the state is that of the element.
  private func buttons(_ app: XCUIApplication, _ control: Control) -> [XCUIElement] {
    app.buttons.matching(
      NSPredicate(
        format: "label == %@ AND isEnabled == %@ AND isSelected == %@", control.label,
        NSNumber(value: control.isEnabled), NSNumber(value: control.isSelected))
    ).allElementsBoundByIndex
  }

  private func checkControls(of app: XCUIApplication) {
    XCTAssertTrue(app.buttons["soundcheck.button"].waitForExistence(timeout: 10))
    for control in controls {
      let found = buttons(app, control)
      XCTAssertEqual(
        found.count, control.count,
        "\(control.label), enabled \(control.isEnabled), selected \(control.isSelected)")
      for element in found {
        XCTAssertEqual(element.elementType, .button)
        let frame = element.frame
        XCTAssertGreaterThanOrEqual(
          frame.width, tapMin - tolerance, "\(control.label) is \(frame.width) points wide")
        XCTAssertGreaterThanOrEqual(
          frame.height, tapMin - tolerance, "\(control.label) is \(frame.height) points high")
      }
    }
    // The ten buttons and the button of the sound check are all the buttons, so no picture of a
    // button under the finger and no window picture is an element.
    XCTAssertEqual(app.buttons.count, 1 + 10)
  }

  func testEachControlOfTheGalleryHasItsLabelItsTraitItsStateAndATapTargetOf44Points() {
    let app = launchApp()
    checkControls(of: app)
  }

  func testTheGalleryHasNoDecorationThatVoiceOverReads() {
    let app = launchApp()
    XCTAssertTrue(app.buttons["soundcheck.button"].waitForExistence(timeout: 10))
    XCTAssertEqual(app.images.count, 0, "a picture is an element")
    XCTAssertEqual(app.switches.count, 0)
    XCTAssertEqual(app.sliders.count, 0)
    XCTAssertEqual(app.textFields.count, 0)
    // The captions of the boards, in the order of the page, are the headings of the gallery.
    let captions = ["k1", "k2", "k6", "k12", "k13", "k14"].map {
      app.staticTexts["kitgallery.caption.\($0)"]
    }
    for caption in captions {
      XCTAssertTrue(caption.exists, "\(caption) is not on the screen")
    }
    XCTAssertEqual(
      captions.map(\.label),
      [
        "K1. Panel", "K2. Title bar", "K6. Button", "K12. Letters: the small lit alphabet",
        "K13. Letters: the alphabet of a list", "K14. Letters: the alphabet of a title",
      ])
    let tops = captions.map(\.frame.minY)
    XCTAssertEqual(tops, tops.sorted(), "the boards are not in the order of the page")
    // The title bars of K2 are headings with the words the screen gives. The notes, the pictures
    // and the letters of the boards are nothing VoiceOver reads: the texts on the screen are the
    // three lines of the version screen, the six captions and the two headings.
    XCTAssertTrue(app.staticTexts["Playlist"].exists, "the title bar of the list is no heading")
    XCTAssertEqual(
      app.staticTexts.matching(NSPredicate(format: "label == 'Clam'")).count, 2,
      "the name of the app and the title bar of the main window")
    XCTAssertEqual(app.staticTexts.count, 3 + 6 + 2, "a decoration is a text of the screen")
  }

  func testTheAccessibilityAuditFindsNoElementWithoutADescription() throws {
    let app = launchApp()
    XCTAssertTrue(app.buttons["soundcheck.button"].waitForExistence(timeout: 10))
    // The audit looks at the elements on the screen, so it runs after each swipe over the gallery.
    for _ in 0..<9 {
      try app.performAccessibilityAudit(for: .sufficientElementDescription)
      app.swipeUp()
    }
  }

  func testAControlAnswersATap() {
    let app = launchApp()
    let play = app.buttons.matching(
      NSPredicate(format: "label == 'Try again' AND isEnabled == true")
    ).firstMatch
    XCTAssertTrue(play.waitForExistence(timeout: 10))
    for _ in 0..<12 where !play.isHittable { app.swipeUp() }
    XCTAssertTrue(play.isHittable, "the button cannot be tapped")
    play.tap()
    XCTAssertTrue(play.exists)
    XCTAssertTrue(play.isEnabled)
  }

  func testWithThePlainSkinTheGalleryHasTheSameControls() {
    let app = launchApp(plain: true)
    checkControls(of: app)
  }
}
