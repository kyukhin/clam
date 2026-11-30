import XCTest

/// Starts the app and acts like a person who looks at its one screen. The three lines are found
/// by the accessibility identifiers of `AboutView.Identifier` in `FeatureAbout`. They are
/// written out here on purpose: the test is a black box, so a changed identifier fails it.
@MainActor
final class AboutScreenUITests: XCTestCase {
  override func setUpWithError() throws {
    continueAfterFailure = false
  }

  private func launchApp() -> XCUIApplication {
    let app = XCUIApplication()
    app.launch()
    return app
  }

  func testScreenShowsTheNameTheVersionAndTheBuild() {
    let app = launchApp()
    let title = app.staticTexts["about.title"]
    let version = app.staticTexts["about.version"]
    let build = app.staticTexts["about.build"]

    XCTAssertTrue(title.waitForExistence(timeout: 10), "the first line is not on the screen")
    XCTAssertTrue(version.exists, "the version line is not on the screen")
    XCTAssertTrue(build.exists, "the build line is not on the screen")

    XCTAssertEqual(title.label, "Clam")
    XCTAssertEqual(version.label, "Version 0.1.0")
    XCTAssertEqual(build.label, "Build 1")
  }

  func testScreenHasNoControl() {
    let app = launchApp()
    XCTAssertTrue(app.staticTexts["about.title"].waitForExistence(timeout: 10))

    XCTAssertEqual(app.buttons.count, 0)
    XCTAssertEqual(app.switches.count, 0)
    XCTAssertEqual(app.textFields.count, 0)
    XCTAssertEqual(app.sliders.count, 0)
    XCTAssertEqual(app.tables.count, 0)
  }
}
