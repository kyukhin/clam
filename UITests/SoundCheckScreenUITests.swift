import XCTest

/// Starts the app and acts like a person who plays the test sound. The elements are found by the
/// accessibility identifiers of `AboutView.Identifier` in `FeatureAbout` and of
/// `SoundCheckView.Identifier` in `FeatureSoundCheck`. They are written out here on purpose: the
/// test is a black box, so a changed identifier fails it. The app is launched with
/// `-ClamOutputVolume 0`: the sound plays at volume 0, so the test is not heard. Spec E-02, C11.
@MainActor
final class SoundCheckScreenUITests: XCTestCase {
  /// How long a state may take to show, in seconds. The time of a slow shared runner.
  private let limit: TimeInterval = 30

  override func setUpWithError() throws {
    continueAfterFailure = false
  }

  private func launchApp() -> XCUIApplication {
    let app = XCUIApplication()
    app.launchArguments = ["-ClamOutputVolume", "0"]
    app.launch()
    return app
  }

  /// Waits, on the event of the predicate and not by a sleep, until the button says `label`, and
  /// says whether it did within the limit.
  private func waitForLabel(of button: XCUIElement, _ label: String) -> Bool {
    let predicate = NSPredicate(format: "label == %@", label)
    let expectation = XCTNSPredicateExpectation(predicate: predicate, object: button)
    return XCTWaiter().wait(for: [expectation], timeout: limit) == .completed
  }

  /// Waits until `element` is no longer on the screen, and says whether it did within the limit.
  private func waitForAbsence(of element: XCUIElement) -> Bool {
    let predicate = NSPredicate(format: "exists == false")
    let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
    return XCTWaiter().wait(for: [expectation], timeout: limit) == .completed
  }

  func testTheScreenShowsTheThreeLinesAndTheButtonWithNoLineUnderIt() {
    let app = launchApp()
    let button = app.buttons["soundcheck.button"]

    XCTAssertTrue(app.staticTexts["about.title"].waitForExistence(timeout: 10))
    XCTAssertTrue(app.staticTexts["about.version"].exists, "the version line is not on the screen")
    XCTAssertTrue(app.staticTexts["about.build"].exists, "the build line is not on the screen")
    XCTAssertTrue(button.waitForExistence(timeout: 10), "the button is not on the screen")
    XCTAssertEqual(button.label, "Play test sound")
    XCTAssertTrue(button.isEnabled)
    XCTAssertFalse(app.staticTexts["soundcheck.line"].exists, "a line is under the idle button")
  }

  func testATapPlaysAndStopLeadsBackToIdle() {
    let app = launchApp()
    let button = app.buttons["soundcheck.button"]
    let line = app.staticTexts["soundcheck.line"]
    XCTAssertTrue(button.waitForExistence(timeout: 10), "the button is not on the screen")
    XCTAssertEqual(button.label, "Play test sound")

    button.tap()
    XCTAssertTrue(waitForLabel(of: button, "Stop"), "the button says \(button.label), not Stop")
    XCTAssertTrue(line.waitForExistence(timeout: limit), "no line under the button that plays")
    XCTAssertEqual(line.label, "Playing")

    button.tap()
    XCTAssertTrue(
      waitForLabel(of: button, "Play test sound"),
      "the button says \(button.label), not Play test sound again")
    XCTAssertTrue(waitForAbsence(of: line), "the line stays after Stop; it says \(line.label)")
    XCTAssertTrue(button.isEnabled)
  }
}
