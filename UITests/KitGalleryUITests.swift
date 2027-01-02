import UIKit
import XCTest

/// Starts the app and checks the controls of the kit gallery, which stands under the stub of stage 1
/// (spec E-05, C7 to C9 and C11). The controls are found by their label, with their trait and
/// their state, as VoiceOver finds them; the identifiers of `KitGalleryView.Identifier` are written
/// out here on purpose, so a changed identifier fails the test. The app is launched with
/// `-ClamRoot stage1`, which makes the stub and the gallery the root (spec E-07, "The assembly"),
/// and with `-ClamOutputVolume 0`, as every launch is. The tests that drag the list of K5 launch it
/// with `-ClamRoot k5`, which makes board K5 alone the root, with no scroll view around it (spec
/// E-05, "The gallery and the assembly"). In the scroll view of `stage1` a slow drag from a row goes
/// to the list or to the gallery, and the place of the touch decides which, to a part of a point.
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
  /// K10 and K17, the control that clears a text (K17) and the square with the cross of the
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
    Control(label: "Clear the text", count: 1, isEnabled: true, isSelected: false),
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

  /// The roots of `-ClamRoot` that the tests start.
  private enum Root: String {
    /// The stub of stage 1 and the whole gallery, in one system scroll view.
    case stage1
    /// Board K5 alone, with no scroll view around it.
    case k5
  }

  private func launchApp(
    plain: Bool = false, probe: Bool = false, root: Root = .stage1
  ) -> XCUIApplication {
    let app = XCUIApplication()
    app.launchArguments =
      ["-ClamRoot", root.rawValue, "-ClamOutputVolume", "0"]
      + (plain ? ["-ClamSkin", "plain"] : []) + (probe ? ["-ClamPressProbe"] : [])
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
    XCTAssertTrue(app.staticTexts["about.title"].waitForExistence(timeout: 10))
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
    // These buttons and the rows of the list are all the buttons, so no picture of a button under
    // the finger and no window picture is an element.
    XCTAssertEqual(
      app.buttons.count - rowButtons(app).count, controls.reduce(0) { $0 + $1.count })
    checkFields(of: app, plain: plain)
    checkAreasUnderTheListShareNoPoint(of: app)
    checkAreasUnderTheListAre33PixelsHigh(of: app)
    checkRows(of: app)
    checkSliders(of: app)
    checkInsideTheWidth(of: app)
  }

  /// A board fills the width of the screen and no more, so no row, slider or field stands outside the
  /// screen at the sides, whatever the width of the phone is (spec E-05, C10). A button is not in the
  /// list: the page puts the play button of K6 2 pixels from the side, and its area of 44 points
  /// reaches 1 point over the side of a screen of 375 points.
  private func checkInsideTheWidth(of app: XCUIApplication) {
    let width = app.windows.firstMatch.frame.width
    let queries = [rowButtons(app), app.sliders, app.textFields, app.secureTextFields]
    for query in queries {
      for element in query.allElementsBoundByIndex {
        let frame = element.frame
        XCTAssertGreaterThanOrEqual(
          frame.minX, -tolerance, "\(element.label) is left of the screen")
        XCTAssertLessThanOrEqual(
          frame.maxX, width + tolerance, "\(element.label) is right of the screen")
      }
    }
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
    // The area of a working slider touches the area of no other slider at any width of a phone:
    // the sliders that would touch are pictures, and the disabled long slider stands 7 points
    // higher than its thumb.
    let frames = app.sliders.allElementsBoundByIndex.map(\.frame)
    for (index, first) in frames.enumerated() {
      for second in frames[(index + 1)...] {
        XCTAssertFalse(
          first.intersects(second), "the areas of two sliders touch: \(first), \(second)")
      }
    }
  }

  /// The areas of the controls under the list answer a tap on the places `list-tap-*` of `skin.md`,
  /// and the area of the field ends where the area of the control that clears its text starts. Two
  /// areas on the screen share no point, so the boards put no two working controls with those
  /// areas so close that their areas touch: the one that would touch is a picture (spec E-07, C11).
  /// A frame of an element is a float, so two areas that meet at an edge are not read as sharing it.
  private func checkAreasUnderTheListShareNoPoint(of app: XCUIApplication) {
    let buttons = app.buttons.matching(
      NSPredicate(format: "label IN %@", ["Back", "Sort", "Remove books", "Clear the text"]))
    let frames =
      buttons.allElementsBoundByIndex.map(\.frame)
      + app.textFields.allElementsBoundByIndex.map(\.frame)
      + app.secureTextFields.allElementsBoundByIndex.map(\.frame)
    for (index, first) in frames.enumerated() {
      for second in frames[(index + 1)...] {
        XCTAssertFalse(
          first.insetBy(dx: tolerance, dy: tolerance).intersects(
            second.insetBy(dx: tolerance, dy: tolerance)),
          "the areas of two controls share a point: \(first), \(second)")
      }
    }
  }

  /// The area of each control under the list is 33 pixels of the look high, and 33 wide, or 92 for
  /// the field with no text. A pixel of the look is the width that the gallery fills over 275, and
  /// an edge moves to a screen pixel, so a size may be one screen pixel off (spec E-07, C11).
  private func checkAreasUnderTheListAre33PixelsHigh(of app: XCUIApplication) {
    // A pixel of the look is the width that the gallery fills over 275. The window can be wider than
    // the gallery (the status bar at the side of a phone), so the pixel comes from a row of the list
    // of K5, which is 245 pixels wide.
    let row = rowButtons(app).firstMatch
    XCTAssertTrue(row.waitForExistence(timeout: 10))
    let pixel = row.frame.width / 245
    // A screen pixel is half a point at most.
    let screenPixel: CGFloat = 0.5
    let buttons = app.buttons.matching(
      NSPredicate(format: "label IN %@", ["Back", "Sort", "Remove books"]))
    for element in buttons.allElementsBoundByIndex {
      XCTAssertEqual(element.frame.width, 33 * pixel, accuracy: screenPixel, element.label)
      XCTAssertEqual(element.frame.height, 33 * pixel, accuracy: screenPixel, element.label)
    }
    let empty = app.textFields.matching(NSPredicate(format: "label == 'Search'")).firstMatch
    XCTAssertEqual(empty.frame.width, 92 * pixel, accuracy: screenPixel, "the field")
    XCTAssertEqual(empty.frame.height, 33 * pixel, accuracy: screenPixel, "the field")
  }

  /// The fields are found by their label and their value, with the type that VoiceOver gives them,
  /// and each has an area of 44 points high and 44 wide at least.
  private func checkFields(of app: XCUIApplication, plain: Bool) {
    XCTAssertEqual(app.textFields.count, 1, "the field that shows its letters")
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
    XCTAssertTrue(app.staticTexts["about.title"].waitForExistence(timeout: 10))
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
    XCTAssertTrue(app.staticTexts["about.title"].waitForExistence(timeout: 10))
    // The audit looks at the elements on the screen, so it runs after each swipe over the gallery.
    for _ in 0..<24 {
      try app.performAccessibilityAudit(for: .sufficientElementDescription)
      scrollUp(app)
    }
  }

  func testAControlAnswersATap() {
    let app = launchApp()
    let play = app.buttons.matching(
      NSPredicate(format: "label == 'Try again' AND isEnabled == true")
    ).firstMatch
    XCTAssertTrue(play.waitForExistence(timeout: 10))
    for _ in 0..<30 where !play.isHittable { scrollUp(app) }
    XCTAssertTrue(play.isHittable, "the button cannot be tapped")
    play.tap()
    XCTAssertTrue(play.exists)
    XCTAssertTrue(play.isEnabled)
  }

  /// Scrolls the gallery up by a drag of 300 points that starts at the left side of the screen and
  /// is far from the bottom edge. `swipeUp()` starts near the bottom edge, and under load iOS can
  /// read that as the gesture of the app switcher and close the app.
  private func scrollUp(_ app: XCUIApplication) {
    let origin = app.coordinate(withNormalizedOffset: .zero)
    origin.withOffset(CGVector(dx: 5, dy: 500)).press(
      forDuration: 0.05, thenDragTo: origin.withOffset(CGVector(dx: 5, dy: 200)),
      withVelocity: .fast, thenHoldForDuration: 0.3)
  }

  /// Scrolls the gallery up until the element can be tapped.
  private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
    XCTAssertTrue(element.waitForExistence(timeout: 10))
    for _ in 0..<30 where !element.isHittable { scrollUp(app) }
    XCTAssertTrue(element.isHittable, "the element cannot be tapped")
  }

  /// What the line of the gallery over the first board says: the pressed looks that the pieces
  /// showed, how long the last one stood in milliseconds, the taps that the pieces answered and the
  /// vibrations that they asked for. The app writes the line only when it is launched with
  /// `-ClamPressProbe`, and it asks iOS for no vibration then.
  private struct PressReading {
    let looks: Int
    let lastMilliseconds: Int
    let taps: Int
    let vibrations: Int
  }

  private func pressReading(_ app: XCUIApplication) -> PressReading {
    let line = app.staticTexts["kitgallery.press.probe"].label
    let numbers = line.split(whereSeparator: { !$0.isNumber }).compactMap { Int($0) }
    XCTAssertEqual(numbers.count, 4, "the line is \(line)")
    return PressReading(
      looks: numbers.first ?? -1, lastMilliseconds: numbers.dropFirst().first ?? -1,
      taps: numbers.dropFirst(2).first ?? -1, vibrations: numbers.last ?? -1)
  }

  /// The pieces that answer a tap in the gallery, one of each kind: a button of the main window, a
  /// button of a list window, a button with a text, an action of a task window and a row of a list,
  /// in the order of the page: the test only scrolls up.
  private var touchedPieces: [(name: String, predicate: String)] {
    [
      (
        "Row", "label BEGINSWITH 'Robert Louis Stevenson - Treasure Island' AND isSelected == false"
      ),
      ("Play", "label == 'Play' AND isEnabled == true"),
      ("Sort", "label == 'Sort' AND isEnabled == true AND isSelected == false"),
      ("Try again", "label == 'Try again' AND isEnabled == true"),
      ("Next", "label == 'Next' AND isEnabled == true"),
    ]
  }

  /// A button shows its pressed look from the touch, also when the tap is quick. The gallery stands
  /// in a scroll view, which hands a touch to its content about 0.15 s late, and a button that waits
  /// for that shows its pressed look after the finger has gone. The look must stand for about as
  /// long as the finger does: the finger of this test is down for 0.1 s, so the look stands more
  /// than 50 ms, where a look that came late stands for no time at all.
  func testAQuickTapShowsThePressedLookFromTheTouchAndStillAnswersTheTap() {
    let app = launchApp(probe: true)
    for piece in touchedPieces {
      let element = app.buttons.matching(NSPredicate(format: piece.predicate)).firstMatch
      XCTAssertTrue(element.waitForExistence(timeout: 10), piece.name)
      reveal(element, in: app)
      let before = pressReading(app)
      element.press(forDuration: 0.1)
      let after = pressReading(app)
      XCTAssertEqual(after.looks, before.looks + 1, "\(piece.name): the pressed look did not show")
      XCTAssertGreaterThan(
        after.lastMilliseconds, 50,
        "\(piece.name): the pressed look stood \(after.lastMilliseconds) ms for a touch of 100 ms")
      XCTAssertEqual(after.taps, before.taps + 1, "\(piece.name): the tap was not answered")
    }
  }

  /// A button that does not work shows no pressed look and answers no tap.
  func testADisabledButtonShowsNoPressedLookAndAnswersNoTap() {
    let app = launchApp(probe: true)
    let disabled = app.buttons.matching(
      NSPredicate(format: "label == 'Try again' AND isEnabled == false")
    ).firstMatch
    reveal(disabled, in: app)
    let before = pressReading(app)
    disabled.press(forDuration: 0.3)
    let after = pressReading(app)
    XCTAssertEqual(after.looks, before.looks)
    XCTAssertEqual(after.taps, before.taps)
  }

  /// What a finger that goes down on a button and moves up slowly did to the gallery: the readings
  /// of the probe before and after, and how far the button moved up.
  private struct ScrollFromAButton {
    let before: PressReading
    let after: PressReading
    let moved: CGFloat
  }

  private func scrollTheGalleryFromAButton(_ app: XCUIApplication) -> ScrollFromAButton {
    let button = app.buttons.matching(
      NSPredicate(format: "label == 'Try again' AND isEnabled == true")
    ).firstMatch
    reveal(button, in: app)
    // The finger moves up by 150 points, so the button must stand low enough on the screen, and
    // not so low that the drag starts at the bottom edge, where iOS takes the touch for itself.
    let height = app.windows.firstMatch.frame.height
    for _ in 0..<8 where button.frame.midY < 400 || button.frame.midY > height - 100 {
      let origin = app.coordinate(withNormalizedOffset: .zero)
      let from = button.frame.midY < 400 ? 300 : 500
      let to = button.frame.midY < 400 ? 500 : 350
      origin.withOffset(CGVector(dx: 5, dy: from)).press(
        forDuration: 0.05, thenDragTo: origin.withOffset(CGVector(dx: 5, dy: to)),
        withVelocity: .slow, thenHoldForDuration: 0.4)
    }
    XCTAssertGreaterThanOrEqual(button.frame.midY, 400)
    XCTAssertLessThanOrEqual(button.frame.midY, height - 100)
    let top = button.frame.minY
    let before = pressReading(app)
    let start = button.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
    start.press(
      forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -150)),
      withVelocity: .slow, thenHoldForDuration: 1.0)
    return ScrollFromAButton(
      before: before, after: pressReading(app), moved: top - button.frame.minY)
  }

  /// A finger that goes down on a button and moves up slowly scrolls the gallery, as a finger does
  /// on a button of iOS: the pressed look ends when the scroll starts, and the button answers no tap.
  func testAFingerThatScrollsTheGalleryFromAButtonEndsThePressedLookAndTapsNothing() {
    let app = launchApp(probe: true)
    let scroll = scrollTheGalleryFromAButton(app)
    XCTAssertGreaterThan(scroll.moved, 20, "the gallery did not scroll")
    XCTAssertEqual(scroll.after.taps, scroll.before.taps, "a scroll is no tap")
    XCTAssertEqual(scroll.after.looks, scroll.before.looks + 1)
    // The finger stays down for more than 1.5 s, and the look ends when the scroll starts.
    XCTAssertLessThan(
      scroll.after.lastMilliseconds, 500, "the pressed look stood on after the scroll had started")
  }

  /// Each piece that answers a tap asks for one vibration at the touch: the five pieces of
  /// `touchedPieces` and the square with the cross of the task window of K17 (spec E-05, C17). The
  /// probe counts the asks and asks iOS for nothing.
  func testATapOnAButtonARowAndTheCrossAsksForOneVibration() {
    let app = launchApp(probe: true)
    let cross = ("Close", "label == 'Close' AND isEnabled == true")
    for piece in touchedPieces + [cross] {
      let element = app.buttons.matching(NSPredicate(format: piece.predicate)).firstMatch
      XCTAssertTrue(element.waitForExistence(timeout: 10), piece.name)
      reveal(element, in: app)
      let before = pressReading(app)
      element.tap()
      let after = pressReading(app)
      XCTAssertEqual(after.vibrations, before.vibrations + 1, "\(piece.name)")
    }
  }

  /// A finger that goes down on a button and scrolls the gallery asked at the touch, and the scroll
  /// asks no more: one vibration and no tap.
  func testAFingerThatScrollsTheGalleryFromAButtonAsksForOneVibration() {
    let app = launchApp(probe: true)
    let scroll = scrollTheGalleryFromAButton(app)
    XCTAssertGreaterThan(scroll.moved, 20, "the gallery did not scroll")
    XCTAssertEqual(scroll.after.vibrations, scroll.before.vibrations + 1)
    XCTAssertEqual(scroll.after.taps, scroll.before.taps, "a scroll is no tap")
  }

  /// A finger that goes down on a row of the list of K5 and scrolls the list asked at the touch:
  /// one vibration and no tap. The caption stays where it is, so the list took the finger. The root
  /// is board K5 alone, so the list is the one scroll view under the finger.
  func testAFingerThatScrollsTheListFromARowAsksForOneVibration() {
    let app = launchApp(probe: true, root: .k5)
    let first = app.buttons["kitgallery.k5.row.3"]
    reveal(first, in: app)
    checkTheListIsOnTheScreen(app, firstRow: first)
    let caption = app.staticTexts["kitgallery.caption.k5"]
    let captionTop = caption.frame.minY
    let top = first.frame.minY
    let before = pressReading(app)
    let start = first.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
    start.press(
      forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -150)),
      withVelocity: .slow, thenHoldForDuration: 0.5)
    let after = pressReading(app)
    XCTAssertEqual(caption.frame.minY, captionTop, accuracy: 1, "the gallery scrolled")
    XCTAssertTrue(
      !first.exists || first.frame.minY < top - 20, "the list did not scroll from the row")
    XCTAssertEqual(after.vibrations, before.vibrations + 1)
    XCTAssertEqual(after.taps, before.taps, "a scroll is no tap")
  }

  /// What the second line of the probe says: the last row that the list of K5 told as the row at its
  /// top, and how many times it told. The app writes the line only when it is launched with
  /// `-ClamPressProbe`. `row` is nil while the list told nothing.
  private struct TopRowReading {
    let row: Int?
    let calls: Int
  }

  private func topRowReading(_ app: XCUIApplication) -> TopRowReading {
    let line = app.staticTexts["kitgallery.toprow.probe"].label
    let numbers = line.split(whereSeparator: { !$0.isNumber }).compactMap { Int($0) }
    XCTAssertEqual(line.hasPrefix("top row none"), numbers.count == 1, "the line is \(line)")
    XCTAssertTrue(numbers.count == 1 || numbers.count == 2, "the line is \(line)")
    return TopRowReading(
      row: numbers.count == 2 ? numbers.first : nil, calls: numbers.last ?? -1)
  }

  /// The row at the top of the list of K5 as the screen shows it: the first row that has more than
  /// a screen pixel under the top of the list. `listTop` is the top of the list, which is the top of
  /// row 3 while the list stands where it came. The rows under the finger are pictures with no
  /// element, so the count goes from a row that is an element: all the rows are as high as the
  /// first one and stand one under another.
  private func rowAtTheTop(_ app: XCUIApplication, listTop: CGFloat) -> Int? {
    let anchors = rowButtons(app).allElementsBoundByIndex.compactMap {
      element -> (row: Int, top: CGFloat, height: CGFloat)? in
      guard let row = Int(element.identifier.split(separator: ".").last ?? "") else { return nil }
      guard element.frame.maxY > listTop else { return nil }
      return (row, element.frame.minY, element.frame.height)
    }
    guard let anchor = anchors.min(by: { $0.row < $1.row }), anchor.height > 0 else { return nil }
    let rows = ((listTop + tolerance - anchor.top) / anchor.height).rounded(.down)
    return anchor.row + Int(rows)
  }

  /// The list of K5 comes on the screen at row 3 and tells 3, one time (spec E-07, C10). A tap on a
  /// row moves nothing, so it tells nothing more. Slow drags of about one row tell the row at the
  /// top after each drag, one call for each row that passed the top.
  private func checkTheListTellsItsTopRow(plain: Bool) {
    let app = launchApp(plain: plain, probe: true, root: .k5)
    let first = app.buttons["kitgallery.k5.row.3"]
    reveal(first, in: app)
    checkTheListIsOnTheScreen(app, firstRow: first)
    let listTop = first.frame.minY
    let rowHeight = first.frame.height
    // AC1: the row it came at, told one time, as the list comes on the screen.
    let start = topRowReading(app)
    XCTAssertEqual(start.row, 3, "the list came at row 3")
    XCTAssertEqual(start.calls, 1, "the list told its first row more than one time")
    // AC3: a tap on a row scrolls nothing and tells nothing.
    app.buttons["kitgallery.k5.row.4"].tap()
    XCTAssertEqual(rowAtTheTop(app, listTop: listTop), 3, "a tap moved the list")
    let afterTap = topRowReading(app)
    XCTAssertEqual(afterTap.row, start.row)
    XCTAssertEqual(afterTap.calls, start.calls, "a tap on a row made a call")
    // AC2: five short drags of about one row each, with a check after each. The finger goes down
    // on the last row of the screen. A drag may give no event for a row that passed the top, so a
    // check after a drag counts the rows that it moved: no row moved, no call; one row moved, one
    // call; more rows moved, a call for at least the last of them and for no more than the rows.
    let origin = app.coordinate(withNormalizedOffset: .zero)
    let from = origin.withOffset(CGVector(dx: first.frame.midX, dy: listTop + 6.5 * rowHeight))
    var before = start
    var oneRowMoves = 0
    for drag in 1...5 {
      let topBefore = rowAtTheTop(app, listTop: listTop) ?? -1
      from.press(
        forDuration: 0.05, thenDragTo: from.withOffset(CGVector(dx: 0, dy: -1.2 * rowHeight)),
        withVelocity: .slow, thenHoldForDuration: 0.5)
      let top = rowAtTheTop(app, listTop: listTop) ?? -1
      let after = topRowReading(app)
      let moved = top - topBefore
      let calls = after.calls - before.calls
      XCTAssertGreaterThanOrEqual(moved, 0, "drag \(drag): the list moved back")
      XCTAssertEqual(after.row, top, "drag \(drag): the last call is not the row at the top")
      if moved == 0 {
        XCTAssertEqual(calls, 0, "drag \(drag): a call came and the top row did not change")
      } else {
        XCTAssertGreaterThanOrEqual(calls, 1, "drag \(drag): the top row changed with no call")
        XCTAssertLessThanOrEqual(calls, moved, "drag \(drag): more than one call for a row")
      }
      if moved == 1 {
        oneRowMoves += 1
        XCTAssertEqual(calls, 1, "drag \(drag): the row that passed the top was not told")
      }
      before = after
    }
    XCTAssertGreaterThanOrEqual(
      (before.row ?? 0) - 3, 3, "the list did not scroll from the row")
    XCTAssertGreaterThanOrEqual(oneRowMoves, 2, "the drags moved the list by more than a row each")
  }

  func testTheListOfK5TellsTheRowAtItsTopInTheRetroSkin() {
    checkTheListTellsItsTopRow(plain: false)
  }

  func testTheListOfK5TellsTheRowAtItsTopInThePlainSkin() {
    checkTheListTellsItsTopRow(plain: true)
  }

  /// Does the touches of one piece that the test has revealed, and checks that they asked for no
  /// vibration. The count is read right before the touches, after `reveal`: `reveal` drags the
  /// gallery from the left side of the screen, and at that place stands the area of a button (the
  /// area of a button of K6 reaches the left edge), so a drag can be the touch of a button, and a
  /// touch that becomes a scroll vibrates once by the rule "The vibration" (spec E-05, C17). That
  /// vibration is of the drag and not of the piece.
  private func assertNoVibration(
    _ app: XCUIApplication, _ piece: String, touches: () -> Void
  ) {
    let before = pressReading(app)
    touches()
    XCTAssertEqual(pressReading(app).vibrations, before.vibrations, piece)
  }

  /// A button that does not work, a slider, a text field and the control that clears a text ask for
  /// no vibration (spec E-05, C17). Each piece has its own count, read after its `reveal`.
  func testADisabledButtonASliderATextFieldAndTheClearControlAskForNoVibration() {
    let app = launchApp(probe: true)
    let disabled = app.buttons.matching(
      NSPredicate(format: "label == 'Try again' AND isEnabled == false")
    ).firstMatch
    reveal(disabled, in: app)
    assertNoVibration(app, "a disabled button") {
      disabled.tap()
      disabled.press(forDuration: 0.3)
    }
    let slider = app.sliders["kitgallery.k7.volume.start"]
    reveal(slider, in: app)
    assertNoVibration(app, "a slider") {
      slider.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
      XCTAssertEqual(slider.value as? String, "50 percent", "the slider answered the tap")
    }
    let field = app.textFields.matching(NSPredicate(format: "label == 'Search'")).element(
      boundBy: 0)
    reveal(field, in: app)
    assertNoVibration(app, "a text field") {
      field.tap()
      field.typeText("abc")
      XCTAssertEqual(field.value as? String, "abc")
    }
    let clear = app.buttons.matching(NSPredicate(format: "label == 'Clear the text'"))
      .allElementsBoundByIndex.first { abs($0.frame.midY - field.frame.midY) < 3 }
    XCTAssertNotNil(clear)
    assertNoVibration(app, "the control that clears") {
      clear?.tap()
      XCTAssertEqual((field.value as? String) ?? "", "", "the control cleared the text")
    }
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
    XCTAssertEqual(clears.count, 2, "the field has a control that clears its text now")
    // The control of that field stands at the height of the field.
    let clear = clears.allElementsBoundByIndex.first {
      abs($0.frame.midY - field.frame.midY) < 3
    }
    XCTAssertNotNil(clear)
    clear?.tap()
    XCTAssertEqual((field.value as? String) ?? "", "")
    XCTAssertEqual(clears.count, 1)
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

  /// The same for a field that holds a text and has no focus: the working field of K8, which gets
  /// its text from the typing and ends its focus with the return key.
  func testTheTypingLandsAfterTheLastLetterOfAFieldThatHasATextAndNoFocus() {
    let app = launchApp()
    let field = app.textFields.matching(NSPredicate(format: "label == 'Search'")).element(
      boundBy: 0)
    reveal(field, in: app)
    field.tap()
    field.typeText("sea\n")
    XCTAssertTrue(app.keyboards.count == 0, "the return key did not end the focus")
    XCTAssertEqual(field.value as? String, "sea")
    field.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.5)).tap()
    field.typeText("Z")
    XCTAssertEqual(field.value as? String, "seaZ")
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

  /// The whole list of K5 stands on the screen, with its first row built. The root `k5` puts it
  /// there with no scroll: under the caption of the board, which stands under the status bar, and
  /// 60 points or more over the bottom edge, where iOS takes a touch for itself. The screen of the
  /// list is seven rows.
  private func checkTheListIsOnTheScreen(_ app: XCUIApplication, firstRow first: XCUIElement) {
    let screen = app.windows.firstMatch.frame
    let caption = app.staticTexts["kitgallery.caption.k5"]
    let listHeight = 7 * first.frame.height
    XCTAssertGreaterThan(first.frame.minY, caption.frame.maxY)
    XCTAssertLessThanOrEqual(first.frame.minY + listHeight, screen.height - 60)
  }

  /// The root `k5` is board K5 alone: its caption and its list, and no other board and no stub.
  /// The list is the one scroll view, and the seven rows of its screen stand on the screen of the
  /// phone. So a finger on a row has no other scroll view to move (spec E-05, C17).
  func testTheRootK5IsBoardK5AloneWithItsSevenRowsOnTheScreenAndOneScrollView() {
    let app = launchApp(root: .k5)
    let caption = app.staticTexts["kitgallery.caption.k5"]
    XCTAssertTrue(caption.waitForExistence(timeout: 10))
    XCTAssertEqual(caption.label, "K5. List and row")
    let others = [
      "k1", "k2", "k3", "k4", "k6", "k7", "k8", "k9", "k10", "k11", "k12", "k13", "k14", "k15",
      "k17",
    ]
    for board in others {
      XCTAssertFalse(
        app.staticTexts["kitgallery.caption.\(board)"].exists, "the root shows board \(board)")
    }
    XCTAssertFalse(app.staticTexts["about.title"].exists, "the root shows the stub of stage 1")
    XCTAssertEqual(app.sliders.count, 0, "the root shows a board with a slider")
    XCTAssertEqual(app.scrollViews.count, 1, "the list is not the one scroll view")
    let first = app.buttons["kitgallery.k5.row.3"]
    XCTAssertTrue(first.exists)
    XCTAssertTrue(
      app.scrollViews.firstMatch.buttons["kitgallery.k5.row.3"].exists,
      "the one scroll view is not the list")
    // The seven rows of the screen of the list are the rows 3 to 9. The rows 5 and 8 are under the
    // finger, so they are pictures and no element.
    let screen = app.windows.firstMatch.frame
    let height = first.frame.height
    XCTAssertGreaterThan(height, 0)
    XCTAssertGreaterThanOrEqual(first.frame.minY, screen.minY)
    XCTAssertLessThanOrEqual(first.frame.minY + 7 * height, screen.maxY + tolerance)
    for row in [3, 4, 6, 7, 9] {
      let element = app.buttons["kitgallery.k5.row.\(row)"]
      XCTAssertTrue(element.exists, "row \(row) is not built")
      XCTAssertTrue(element.isHittable, "row \(row) cannot be tapped")
      XCTAssertEqual(
        element.frame.minY, first.frame.minY + CGFloat(row - 3) * height, accuracy: 1,
        "row \(row) is not in its place")
      XCTAssertGreaterThanOrEqual(element.frame.minX, screen.minX - tolerance, "row \(row)")
      XCTAssertLessThanOrEqual(element.frame.maxX, screen.maxX + tolerance, "row \(row)")
    }
  }

  /// The list holds 23 rows and builds the rows of its screen: the rows far from the screen are not
  /// there until the list scrolls to them, and the first rows leave when it scrolls away.
  func testTheListBuildsARowWhenItComesOnTheScreen() {
    let app = launchApp(root: .k5)
    let marked = app.buttons["kitgallery.k5.row.4"]
    reveal(marked, in: app)
    XCTAssertTrue(marked.isSelected)
    let last = app.buttons["kitgallery.k5.row.22"]
    XCTAssertFalse(last.exists, "the last row is built before it comes on the screen")
    let first = app.buttons["kitgallery.k5.row.3"]
    XCTAssertTrue(first.exists)
    // The whole list stands on the screen first.
    let origin = app.coordinate(withNormalizedOffset: .zero)
    // The screen of the list is seven rows, and a row is as high as its first row on each phone.
    let listHeight = 7 * first.frame.height
    checkTheListIsOnTheScreen(app, firstRow: first)
    // The finger drags the list up over the height of its screen, many times.
    let x = first.frame.midX
    let top = first.frame.minY
    for _ in 0..<14 where !last.exists {
      origin.withOffset(CGVector(dx: x, dy: top + listHeight * 0.9)).press(
        forDuration: 0.05, thenDragTo: origin.withOffset(CGVector(dx: x, dy: top + 30)),
        withVelocity: .fast, thenHoldForDuration: 0.3)
    }
    XCTAssertTrue(last.exists, "the list does not scroll to its last row")
    XCTAssertEqual(last.label, "Sample row 23")
    XCTAssertFalse(app.buttons["kitgallery.k5.row.3"].exists, "a row far behind stays built")
    XCTAssertLessThanOrEqual(rowButtons(app).count, 12)
  }

  /// The box of the pixels that differ much from the face at the end of the middle row, and stand in the rows
  /// `rows` (points from the top of the element, which keep out the notes over and under the field),
  /// in points from the top left corner of the element that the picture shows, or nil when nothing
  /// differs.
  private func inkBox(of element: XCUIElement, rows: ClosedRange<CGFloat>) -> CGRect? {
    guard let image = element.screenshot().image.cgImage else { return nil }
    let width = image.width
    let height = image.height
    var bytes = [UInt8](repeating: 0, count: width * height * 4)
    let space = CGColorSpaceCreateDeviceRGB()
    let drawn = bytes.withUnsafeMutableBytes { buffer -> Bool in
      guard
        let context = CGContext(
          data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8,
          bytesPerRow: width * 4, space: space,
          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
      else { return false }
      context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
      return true
    }
    guard drawn else { return nil }
    var left = width
    var top = height
    var right = -1
    var bottom = -1
    let scale = CGFloat(width) / element.frame.width
    let first = Int(rows.lowerBound * scale)
    let last = min(height, Int(rows.upperBound * scale))
    // The color of the face under the letters: the last pixel of the middle row.
    let reference = (((first + last) / 2) * width + width - 1) * 4
    for y in first..<last {
      for x in 0..<width {
        let at = (y * width + x) * 4
        // The face of a box differs from the page by 13 at most, a letter by 55 at least.
        let differs = (0..<3).contains {
          abs(Int(bytes[at + $0]) - Int(bytes[reference + $0])) > 32
        }
        if differs {
          left = min(left, x)
          right = max(right, x)
          top = min(top, y)
          bottom = max(bottom, y)
        }
      }
    }
    guard right >= 0 else { return nil }
    return CGRect(
      x: CGFloat(left) / scale, y: CGFloat(top) / scale,
      width: CGFloat(right + 1 - left) / scale, height: CGFloat(bottom + 1 - top) / scale)
  }

  /// With the plain skin the field of iOS and its control that clears the text answer on their
  /// areas under the list, but the text and the glyph stand where the box of the field was: 3.5
  /// pixels of the look above the middle of the area, and the glyph of the control is at the end
  /// of the box (ticket #178, review: the look of a skin does not change).
  func testWithThePlainSkinTheTextAndTheClearGlyphStandWhereTheyDidBeforeTheAreas() {
    let app = launchApp(plain: true)
    let row = rowButtons(app).firstMatch
    XCTAssertTrue(row.waitForExistence(timeout: 10))
    let pixel = row.frame.width / 245
    // The control `tap-min` is 44 points as whole pixels of the look.
    let tapMin = (44 / pixel).rounded(.up)
    // The rows between the notes: 5 to 22 pixels of the look under the top of the area.
    let rows = 5 * pixel...22 * pixel
    let field = app.textFields.matching(NSPredicate(format: "label == 'Search'")).element(
      boundBy: 0)
    reveal(field, in: app)
    // A field that is only just on the screen is cut: its picture is not whole.
    let screen = app.windows.firstMatch.frame
    for _ in 0..<5 where field.frame.maxY > screen.maxY - 100 {
      let origin = app.coordinate(withNormalizedOffset: .zero)
      origin.withOffset(CGVector(dx: 5, dy: 400)).press(
        forDuration: 0.05, thenDragTo: origin.withOffset(CGVector(dx: 5, dy: 300)),
        withVelocity: .slow, thenHoldForDuration: 0.5)
    }
    XCTAssertLessThanOrEqual(field.frame.maxY, screen.maxY, "the field is cut by the screen")
    // The prompt of an empty field.
    let prompt = inkBox(of: field, rows: rows)
    XCTAssertNotNil(prompt, "the prompt is not drawn")
    if let prompt {
      XCTAssertEqual(
        prompt.midY - field.frame.height / 2, -3.5 * pixel, accuracy: 1.75 * pixel, "the prompt")
    }
    // A text, and the return key to end the focus, so that nothing covers the field.
    field.tap()
    field.typeText("H\n")
    XCTAssertEqual(app.keyboards.count, 0, "the return key did not end the focus")
    let text = inkBox(of: field, rows: rows)
    XCTAssertNotNil(text, "the text is not drawn")
    if let text {
      XCTAssertEqual(
        text.midY - field.frame.height / 2, -3.5 * pixel, accuracy: 1.75 * pixel, "the text")
    }
    let clear = app.buttons["Clear the text"].firstMatch
    XCTAssertTrue(clear.waitForExistence(timeout: 10))
    let glyph = inkBox(of: clear, rows: rows)
    XCTAssertNotNil(glyph, "the glyph of the control is not drawn")
    if let glyph {
      XCTAssertEqual(
        glyph.midY - clear.frame.height / 2, -3.5 * pixel, accuracy: 1.75 * pixel, "the glyph")
      XCTAssertEqual(
        glyph.midX - clear.frame.width / 2, (3.5 - tapMin / 2) * pixel, accuracy: 1.75 * pixel,
        "the glyph")
    }
  }

  func testWithThePlainSkinTheGalleryHasTheSameControls() {
    let app = launchApp(plain: true)
    checkControls(of: app, plain: true)
  }
}
