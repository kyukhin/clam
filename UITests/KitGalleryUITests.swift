import XCTest

/// Starts the app and checks the controls of the kit gallery, which stands under the two stubs of
/// stage 1 (spec E-05, C7 to C9 and C11). The controls are found by their label, with their trait and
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
  /// task window. A button under the finger is a picture and no control. The rows of the list of K5
  /// are buttons too: `rows` has them.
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

  /// A row of the list of K5: its label as VoiceOver reads it, and whether it is marked.
  private struct Row {
    let label: String
    let isMarked: Bool
  }

  /// The rows of the page that are not under the finger, and the sample rows that stand within two
  /// rows of the screen of the list. The list holds 23 rows and builds 10 of them.
  private let pageRows: [Row] = [
    Row(label: "Robert Louis Stevenson - Treasure Island, 34 chapters, 0%", isMarked: false),
    Row(
      label: "Jules Verne - Twenty Thousand Leagues Under the Sea, 80 chapters, 37%",
      isMarked: true),
    Row(label: "1, Chapter 01. A Shifting Reef, 21:07", isMarked: false),
    Row(label: "3, Chapter 03. I Form My Resolution, 42:10", isMarked: true),
    Row(label: "A row with a title only", isMarked: false),
  ]
  private let sampleRows = [
    "Sample row 2", "Sample row 3", "Sample row 11", "Sample row 12", "Sample row 13",
  ]
  /// The two rows of the page that are under the finger: pictures, so VoiceOver does not read them.
  private let heldRows = [
    "Jerome K. Jerome - Three Men in a Boat (To Say Nothing of the Dog), 19 chapters, 12%",
    "8, Chapter 08. Mobilis in Mobili (second recording), 38:54",
  ]

  /// A slider: its label, its value as VoiceOver reads it and whether it works.
  private struct Slider {
    let label: String
    let value: String
    let isEnabled: Bool
  }

  /// The sliders of K7 that work or are disabled. A thumb under the finger and the sliders that
  /// stand too close to a working one are pictures.
  private let sliders: [Slider] = [
    Slider(label: "Position in the chapter", value: "0 percent", isEnabled: true),
    Slider(label: "Position in the chapter", value: "100 percent", isEnabled: true),
    Slider(label: "Position in the chapter", value: "50 percent", isEnabled: false),
    Slider(label: "Volume", value: "0 percent", isEnabled: true),
    Slider(label: "Volume", value: "50 percent", isEnabled: true),
    Slider(label: "Balance", value: "50 percent", isEnabled: true),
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
    // These buttons, the rows of the list and the button of the sound check are all the buttons,
    // so no picture of a button under the finger and no window picture is an element.
    XCTAssertEqual(
      app.buttons.count - rowButtons(app).count, 1 + controls.reduce(0) { $0 + $1.count })
    checkFields(of: app, plain: plain)
    checkRows(of: app)
    checkSliders(of: app)
  }

  /// The buttons that are rows of the list of K5.
  private func rowButtons(_ app: XCUIApplication) -> XCUIElementQuery {
    app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'kitgallery.k5.row.'"))
  }

  /// Each row of the page is found by its label, with the trait of a button, and it is marked when
  /// the page marks it. A row has an area of 44 points high and as wide as the list. The list
  /// builds the rows of its screen and two rows at each end, so it holds 10 of its 23 rows, and the
  /// two rows under the finger are no element.
  private func checkRows(of app: XCUIApplication) {
    for row in pageRows + sampleRows.map({ Row(label: $0, isMarked: false) }) {
      let found = app.buttons.matching(
        NSPredicate(
          format: "label == %@ AND isSelected == %@", row.label, NSNumber(value: row.isMarked)))
      XCTAssertEqual(found.count, 1, "\(row.label), marked \(row.isMarked)")
      let element = found.firstMatch
      XCTAssertEqual(element.elementType, .button)
      XCTAssertTrue(element.isEnabled)
      XCTAssertGreaterThanOrEqual(element.frame.height, tapMin - tolerance, row.label)
      XCTAssertGreaterThanOrEqual(element.frame.width, tapMin - tolerance, row.label)
    }
    for label in heldRows {
      XCTAssertEqual(
        app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).count,
        0, "a row under the finger is no element: \(label)")
    }
    XCTAssertEqual(rowButtons(app).count, pageRows.count + sampleRows.count)
  }

  /// Each slider is found by its label and its value, with the type that VoiceOver gives an
  /// adjustable element, and has an area of 44 points high and 44 wide at least.
  private func checkSliders(of app: XCUIApplication) {
    XCTAssertEqual(app.sliders.count, sliders.count)
    for slider in sliders {
      let found = app.sliders.matching(
        NSPredicate(
          format: "label == %@ AND value == %@ AND isEnabled == %@", slider.label, slider.value,
          NSNumber(value: slider.isEnabled)))
      XCTAssertEqual(found.count, 1, "\(slider.label), \(slider.value), \(slider.isEnabled)")
      let frame = found.firstMatch.frame
      XCTAssertGreaterThanOrEqual(frame.width, tapMin - tolerance, "\(slider.label) is narrow")
      XCTAssertGreaterThanOrEqual(frame.height, tapMin - tolerance, "\(slider.label) is low")
    }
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
    XCTAssertEqual(app.sliders.count, 6, "the sliders that work or are disabled")
    // The captions of the boards, in the order of the page, are the headings of the gallery.
    let captions = [
      "k1", "k2", "k3", "k4", "k5", "k6", "k7", "k8", "k9", "k10", "k11", "k12", "k13", "k14",
      "k15", "k17",
    ].map {
      app.staticTexts["kitgallery.caption.\($0)"]
    }
    for caption in captions {
      XCTAssertTrue(caption.exists, "\(caption) is not on the screen")
    }
    XCTAssertEqual(
      captions.map(\.label),
      [
        "K1. Panel", "K2. Title bar", "K3. Time display", "K4. Scrolling title",
        "K5. List and row", "K6. Button", "K7. Slider", "K8. Text field", "K9. Message",
        "K10. Confirmation", "K11. Progress mark", "K12. Letters: the small lit alphabet",
        "K13. Letters: the alphabet of a list", "K14. Letters: the alphabet of a title",
        "K15. Digits of the time display, the two numbers and the two words",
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
    let times = [
      "0 seconds", "59 minutes 59 seconds", "1 hour 0 minutes 0 seconds",
      "99 hours 59 minutes 59 seconds", "Minus 12 minutes 34 seconds", "No time",
    ]
    for label in times {
      XCTAssertEqual(
        app.staticTexts.matching(NSPredicate(format: "label == %@", label)).count, 1, label)
    }
    // The long text of K4 stands twice: at its start and 31 letters on its way.
    let titles = [
      ("Chapter 01. A Shifting Reef", 1),
      ("3. Chapter 03. I Form My Resolution <42:10>  ***  Jules Verne", 2),
      ("Jules Verne - Twenty Thousand Leagues Under the Sea", 1),
    ]
    for (label, count) in titles {
      XCTAssertEqual(
        app.staticTexts.matching(NSPredicate(format: "label == %@", label)).count, count, label)
    }
    // K15: the numbers and the lit words. The last sample has no file, so it has no element.
    let readout = [
      ("128 kilobits per second", 1), ("44 kilohertz", 1), ("64 kilobits per second", 1),
      ("22 kilohertz", 1), ("8 kilobits per second", 1), ("8 kilohertz", 1), ("Stereo", 2),
      ("Mono", 1),
    ]
    for (label, count) in readout {
      XCTAssertEqual(
        app.staticTexts.matching(NSPredicate(format: "label == %@", label)).count, count, label)
    }
    XCTAssertEqual(
      app.staticTexts.count, 3 + 16 + 2 + 6 + 4 + 3 + 4 + 7 + 9,
      "a decoration is a text of the screen")
  }

  func testTheAccessibilityAuditFindsNoElementWithoutADescription() throws {
    let app = launchApp()
    XCTAssertTrue(app.buttons["soundcheck.button"].waitForExistence(timeout: 10))
    // The audit looks at the elements on the screen, so it runs after each swipe over the gallery.
    for _ in 0..<24 {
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
    for _ in 0..<30 where !play.isHittable { app.swipeUp() }
    XCTAssertTrue(play.isHittable, "the button cannot be tapped")
    play.tap()
    XCTAssertTrue(play.exists)
    XCTAssertTrue(play.isEnabled)
  }

  /// Scrolls the gallery up until the element can be tapped.
  private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
    XCTAssertTrue(element.waitForExistence(timeout: 10))
    for _ in 0..<30 where !element.isHittable { app.swipeUp() }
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

  /// The thumb of a slider goes where the finger goes: a tap on the middle of its area gives the
  /// middle, and a drag to each end gives 0 and 1.
  func testASliderFollowsTheFinger() {
    let app = launchApp()
    for (identifier, label) in [
      ("kitgallery.k7.long.start", "Position in the chapter"),
      ("kitgallery.k7.volume.start", "Volume"),
    ] {
      let slider = app.sliders[identifier]
      reveal(slider, in: app)
      XCTAssertEqual(slider.label, label)
      XCTAssertEqual(slider.value as? String, "0 percent")
      let middle = slider.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
      middle.tap()
      XCTAssertEqual(slider.value as? String, "50 percent", identifier)
      middle.press(
        forDuration: 0.1,
        thenDragTo: slider.coordinate(withNormalizedOffset: CGVector(dx: 1, dy: 0.5)))
      XCTAssertEqual(slider.value as? String, "100 percent", identifier)
      slider.coordinate(withNormalizedOffset: CGVector(dx: 1, dy: 0.5)).press(
        forDuration: 0.1,
        thenDragTo: slider.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0.5)))
      XCTAssertEqual(slider.value as? String, "0 percent", identifier)
    }
  }

  /// A finger that rests on a slider for a moment and then moves up slowly scrolls the gallery, as
  /// a finger on a slider of iOS does, and leaves the slider as it was. This holds for each kind.
  func testASlowVerticalDragFromAWorkingSliderScrollsTheGalleryAndLeavesTheSlider() {
    let app = launchApp()
    for (identifier, value) in [
      ("kitgallery.k7.long.start", "0 percent"),
      ("kitgallery.k7.volume.start", "0 percent"),
      ("kitgallery.k7.balance", "50 percent"),
    ] {
      let slider = app.sliders[identifier]
      reveal(slider, in: app)
      // The finger moves up by 150 points, so the slider must stand low enough on the screen.
      for _ in 0..<6 where slider.frame.midY < 400 {
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 5, dy: 300)).press(
          forDuration: 0.05,
          thenDragTo: app.coordinate(withNormalizedOffset: .zero).withOffset(
            CGVector(dx: 5, dy: 500)),
          withVelocity: .slow, thenHoldForDuration: 0.4)
      }
      let before = slider.frame.minY
      let start = slider.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5))
      start.press(
        forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -150)),
        withVelocity: .slow, thenHoldForDuration: 0.4)
      XCTAssertEqual(slider.value as? String, value, "\(identifier) moved with a vertical drag")
      XCTAssertLessThan(slider.frame.minY, before - 20, "\(identifier): the gallery did not scroll")
    }
  }

  func testTheGreenSliderMovesAndADisabledSliderDoesNot() {
    let app = launchApp()
    let balance = app.sliders["kitgallery.k7.balance"]
    reveal(balance, in: app)
    XCTAssertEqual(balance.value as? String, "50 percent")
    balance.coordinate(withNormalizedOffset: CGVector(dx: 1, dy: 0.5)).tap()
    XCTAssertEqual(balance.value as? String, "100 percent")
    let disabled = app.sliders["kitgallery.k7.long.disabled"]
    reveal(disabled, in: app)
    XCTAssertFalse(disabled.isEnabled)
    disabled.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.5)).tap()
    XCTAssertEqual(disabled.value as? String, "50 percent", "a disabled slider answers no finger")
  }

  /// The list holds 23 rows and builds the rows of its screen: the rows far from the screen are not
  /// there until the list scrolls to them, and the first rows leave when it scrolls away.
  func testTheListBuildsARowWhenItComesOnTheScreen() {
    let app = launchApp()
    let marked = app.buttons["kitgallery.k5.row.4"]
    reveal(marked, in: app)
    XCTAssertTrue(marked.isSelected)
    let last = app.buttons["kitgallery.k5.row.22"]
    XCTAssertFalse(last.exists, "the last row is built before it comes on the screen")
    let first = app.buttons["kitgallery.k5.row.3"]
    XCTAssertTrue(first.exists)
    // The whole list stands on the screen first: a finger at the side of the windows, in the black
    // of the screen, scrolls the gallery and not the list.
    let origin = app.coordinate(withNormalizedOffset: .zero)
    let screen = app.windows.firstMatch.frame
    for _ in 0..<8 {
      let frame = first.frame
      if frame.minY < 100 {
        origin.withOffset(CGVector(dx: 5, dy: 300)).press(
          forDuration: 0.05, thenDragTo: origin.withOffset(CGVector(dx: 5, dy: 500)),
          withVelocity: .slow, thenHoldForDuration: 0.4)
      } else if frame.minY + 308 > screen.height - 60 {
        origin.withOffset(CGVector(dx: 5, dy: 500)).press(
          forDuration: 0.05, thenDragTo: origin.withOffset(CGVector(dx: 5, dy: 300)),
          withVelocity: .slow, thenHoldForDuration: 0.4)
      }
    }
    XCTAssertGreaterThanOrEqual(first.frame.minY, 100)
    XCTAssertLessThanOrEqual(first.frame.minY + 308, screen.height - 60)
    // The finger drags the list up over the 308 points of its screen, many times.
    let x = first.frame.midX
    let top = first.frame.minY
    for _ in 0..<14 where !last.exists {
      origin.withOffset(CGVector(dx: x, dy: top + 280)).press(
        forDuration: 0.05, thenDragTo: origin.withOffset(CGVector(dx: x, dy: top + 30)),
        withVelocity: .fast, thenHoldForDuration: 0.3)
    }
    XCTAssertTrue(last.exists, "the list does not scroll to its last row")
    XCTAssertEqual(last.label, "Sample row 23")
    XCTAssertFalse(app.buttons["kitgallery.k5.row.3"].exists, "a row far behind stays built")
    XCTAssertLessThanOrEqual(rowButtons(app).count, 12)
  }

  func testWithThePlainSkinTheGalleryHasTheSameControls() {
    let app = launchApp(plain: true)
    checkControls(of: app, plain: true)
  }
}
