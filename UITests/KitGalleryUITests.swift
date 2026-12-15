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

  /// The buttons of the boards that are built: the working buttons of K6, and the actions of K9,
  /// K10 and K17, the controls that clear a text (K8 and K17) and the square with the cross of the
  /// task window. A button under the finger is a picture and no control.
  private let controls: [Control] = [
    Control(label: "Play", count: 1, isEnabled: true, isSelected: false),
    Control(label: "Play", count: 1, isEnabled: false, isSelected: false),
    Control(label: "Remove books", count: 1, isEnabled: true, isSelected: true),
    Control(label: "Back", count: 2, isEnabled: true, isSelected: false),
    Control(label: "Sort", count: 1, isEnabled: true, isSelected: false),
    Control(label: "Sort", count: 1, isEnabled: true, isSelected: true),
    Control(label: "Try again", count: 1, isEnabled: true, isSelected: false),
    Control(label: "Try again", count: 1, isEnabled: false, isSelected: false),
    // The action of K6 that removes something, and the action of the confirmation of K10.
    Control(label: "Remove", count: 2, isEnabled: true, isSelected: false),
    Control(label: "Clear the text", count: 2, isEnabled: true, isSelected: false),
    Control(label: "Add a book", count: 1, isEnabled: true, isSelected: false),
    Control(label: "Cancel", count: 2, isEnabled: true, isSelected: false),
    Control(label: "No", count: 1, isEnabled: true, isSelected: false),
    Control(label: "Yes", count: 1, isEnabled: true, isSelected: false),
    Control(label: "Next", count: 1, isEnabled: true, isSelected: false),
    Control(label: "Close", count: 1, isEnabled: true, isSelected: false),
  ]

  /// A field of the boards: its label, its value as VoiceOver reads it, and whether it hides its
  /// letters. A secure field has the type `secureTextField`.
  private struct Field {
    let label: String
    let value: String
    let isSecure: Bool
    /// The plain skin shows the prompt in an empty field, and VoiceOver reads it as the value.
    var plainValue: String? = nil
  }

  private let fields: [Field] = [
    Field(label: "Search", value: "", isSecure: false, plainValue: "Search"),
    Field(label: "Search", value: "sea", isSecure: false),
    Field(
      label: "Password", value: "\u{2022}\u{2022}\u{2022}\u{2022}\u{2022}\u{2022}\u{2022}\u{2022}",
      isSecure: true),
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

  private func checkControls(of app: XCUIApplication, plain: Bool = false) {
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
    // These buttons and the button of the sound check are all the buttons, so no picture of a
    // button under the finger and no window picture is an element.
    XCTAssertEqual(app.buttons.count, 1 + controls.reduce(0) { $0 + $1.count })
    checkFields(of: app, plain: plain)
  }

  /// The fields are found by their label and their value, with the type that VoiceOver gives them,
  /// and each has an area of 44 points high and 44 wide at least.
  private func checkFields(of app: XCUIApplication, plain: Bool) {
    XCTAssertEqual(app.textFields.count, 2, "the fields that show their letters")
    XCTAssertEqual(app.secureTextFields.count, 1, "the field that hides its letters")
    for field in fields {
      let query = field.isSecure ? app.secureTextFields : app.textFields
      let value = (plain ? field.plainValue : nil) ?? field.value
      let found = query.matching(NSPredicate(format: "label == %@", field.label))
        .allElementsBoundByIndex.filter { (($0.value as? String) ?? "") == value }
      XCTAssertEqual(found.count, 1, "\(field.label), value \(value)")
      for element in found {
        XCTAssertTrue(element.isEnabled)
        let frame = element.frame
        XCTAssertGreaterThanOrEqual(
          frame.width, tapMin - tolerance, "\(field.label) is \(frame.width) points wide")
        XCTAssertGreaterThanOrEqual(
          frame.height, tapMin - tolerance, "\(field.label) is \(frame.height) points high")
      }
    }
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
    // The captions of the boards, in the order of the page, are the headings of the gallery.
    let captions = ["k1", "k2", "k6", "k8", "k9", "k10", "k11", "k12", "k13", "k14", "k17"].map {
      app.staticTexts["kitgallery.caption.\($0)"]
    }
    for caption in captions {
      XCTAssertTrue(caption.exists, "\(caption) is not on the screen")
    }
    XCTAssertEqual(
      captions.map(\.label),
      [
        "K1. Panel", "K2. Title bar", "K6. Button", "K8. Text field", "K9. Message",
        "K10. Confirmation", "K11. Progress mark", "K12. Letters: the small lit alphabet",
        "K13. Letters: the alphabet of a list", "K14. Letters: the alphabet of a title",
        "K17. Task window",
      ])
    let tops = captions.map(\.frame.minY)
    XCTAssertEqual(tops, tops.sorted(), "the boards are not in the order of the page")
    // The title bars of K2 are headings with the words the screen gives. The notes, the pictures,
    // the lamps and the letters of the boards are nothing VoiceOver reads: the texts on the screen
    // are the three lines of the version screen, the eleven captions, the two headings of K2, the
    // three messages of K9, the two titles and the two texts of K10, and the four headings and the
    // three lines of K17.
    XCTAssertTrue(app.staticTexts["Playlist"].exists, "the title bar of the list is no heading")
    XCTAssertEqual(
      app.staticTexts.matching(NSPredicate(format: "label == 'Clam'")).count, 2,
      "the name of the app and the title bar of the main window")
    let spoken = [
      "No book has \"zzz\" in its title.", "Loading the books...", "REMOVE THE BOOK?", "A TITLE",
      "Telegram sent a code to your Telegram app.", "Type the code.",
      "The code is wrong. Type it again.", "About",
    ]
    for label in spoken {
      XCTAssertEqual(
        app.staticTexts.matching(NSPredicate(format: "label == %@", label)).count, 1, label)
    }
    // The top of the sign-in window is in K17 twice: alone, and as the top of the window.
    XCTAssertEqual(
      app.staticTexts.matching(NSPredicate(format: "label == 'Sign in'")).count, 2)
    XCTAssertEqual(
      app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Clam plays'")).count, 1)
    XCTAssertEqual(
      app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Robert Louis'")).count, 1)
    XCTAssertEqual(
      app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'The text of'")).count, 1)
    XCTAssertEqual(
      app.staticTexts.matching(NSPredicate(format: "label == 'Add a book'")).count, 1,
      "the top of the add-a-book window: the action of K9 is a button")
    XCTAssertEqual(
      app.staticTexts.count, 3 + 11 + 2 + 3 + 4 + 7, "a decoration is a text of the screen")
  }

  func testTheAccessibilityAuditFindsNoElementWithoutADescription() throws {
    let app = launchApp()
    XCTAssertTrue(app.buttons["soundcheck.button"].waitForExistence(timeout: 10))
    // The audit looks at the elements on the screen, so it runs after each swipe over the gallery.
    for _ in 0..<14 {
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

  /// Scrolls the gallery up until the element can be tapped.
  private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
    XCTAssertTrue(element.waitForExistence(timeout: 10))
    for _ in 0..<16 where !element.isHittable { app.swipeUp() }
    XCTAssertTrue(element.isHittable, "the element cannot be tapped")
  }

  func testTheFieldTakesATextAndTheControlThatClearsItEmptiesTheField() {
    let app = launchApp()
    let field = app.textFields.matching(NSPredicate(format: "label == 'Search'")).element(
      boundBy: 0)
    reveal(field, in: app)
    XCTAssertEqual((field.value as? String) ?? "", "")
    field.tap()
    field.typeText("abc")
    XCTAssertEqual(field.value as? String, "abc")
    let clears = app.buttons.matching(NSPredicate(format: "label == 'Clear the text'"))
    XCTAssertEqual(clears.count, 3, "the field has a control that clears its text now")
    // The control of that field stands at the height of the field.
    let clear = clears.allElementsBoundByIndex.first {
      abs($0.frame.midY - field.frame.midY) < 3
    }
    XCTAssertNotNil(clear)
    clear?.tap()
    XCTAssertEqual((field.value as? String) ?? "", "")
    XCTAssertEqual(clears.count, 2)
  }

  /// The kit draws the caret after the last letter, so the typing must land there whatever the tap.
  func testTheTypingLandsAfterTheLastLetterWhereverTheUserTaps() {
    let app = launchApp()
    let searches = app.textFields.matching(NSPredicate(format: "label == 'Search'"))
    let typed = searches.element(boundBy: 0)
    reveal(typed, in: app)
    typed.tap()
    typed.typeText("sea")
    XCTAssertEqual(typed.value as? String, "sea")
    // A tap on the start of the text, and then a key.
    typed.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.5)).tap()
    typed.typeText("X")
    XCTAssertEqual(typed.value as? String, "seaX")
    // A double tap on the text selects a word in a field of iOS. Here the typing still lands at
    // the end.
    typed.coordinate(withNormalizedOffset: CGVector(dx: 0.05, dy: 0.5)).doubleTap()
    typed.typeText("Y")
    XCTAssertEqual(typed.value as? String, "seaXY")
  }

  /// The same for a field that holds a text and has no focus: the sample "sea" of the second field.
  func testTheTypingLandsAfterTheLastLetterOfAFieldThatHasATextAndNoFocus() {
    let app = launchApp()
    let sample = app.textFields.matching(NSPredicate(format: "label == 'Search'")).element(
      boundBy: 1)
    reveal(sample, in: app)
    XCTAssertEqual(sample.value as? String, "sea")
    sample.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.5)).tap()
    sample.typeText("Z")
    XCTAssertEqual(sample.value as? String, "seaZ")
  }

  func testAFieldThatHidesItsLettersTakesALetterForEachKeyPressed() {
    let app = launchApp()
    let field = app.secureTextFields["Password"]
    reveal(field, in: app)
    let before = (field.value as? String)?.count ?? 0
    XCTAssertEqual(before, 8, "the sample has eight letters")
    // iOS empties a field that hides its letters when the user starts to type in it.
    field.tap()
    field.typeText("xyz")
    XCTAssertEqual((field.value as? String)?.count, 3, "one letter for each key pressed")
  }

  func testWithThePlainSkinTheGalleryHasTheSameControls() {
    let app = launchApp(plain: true)
    checkControls(of: app, plain: true)
  }
}
