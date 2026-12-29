import XCTest

/// Starts the app and acts like a person who looks at its one screen. The three lines are found
/// by the accessibility identifiers of `AboutView.Identifier` in `FeatureAbout`. They are
/// written out here on purpose: the test is a black box, so a changed identifier fails it.
///
/// The stub is the root only with `-ClamRoot stage1` (spec E-07, "The assembly"), so every launch
/// passes it, and `-ClamOutputVolume 0`, so that no test can make a sound.
@MainActor
final class AboutScreenUITests: XCTestCase {
  override func setUpWithError() throws {
    continueAfterFailure = false
  }

  private func launchApp() -> XCUIApplication {
    let app = XCUIApplication()
    app.launchArguments = ["-ClamRoot", "stage1", "-ClamOutputVolume", "0"]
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

  /// The gallery of the kit stands under the stub (spec E-05) and has 19 buttons, 10 rows of its
  /// list (which are buttons, and are 10 of its 23 rows because a list builds the rows of its
  /// screen), 6 sliders, one field that shows its letters and one that hides them, and no other
  /// control yet. `KitGalleryUITests` checks each of them.
  func testScreenHasTheControlsOfTheGalleryAndNoOtherControl() {
    let app = launchApp()
    XCTAssertTrue(app.staticTexts["about.title"].waitForExistence(timeout: 10))

    let rows = app.buttons.matching(
      NSPredicate(format: "identifier BEGINSWITH 'kitgallery.k5.row.'"))
    XCTAssertEqual(rows.count, 10)
    XCTAssertEqual(app.buttons.count - rows.count, 19)
    XCTAssertFalse(app.buttons["soundcheck.button"].exists, "the sound check is gone")
    XCTAssertEqual(app.switches.count, 0)
    XCTAssertEqual(app.textFields.count, 1)
    XCTAssertEqual(app.secureTextFields.count, 1)
    XCTAssertEqual(app.sliders.count, 6)
    XCTAssertEqual(app.tables.count, 0)
  }
}
