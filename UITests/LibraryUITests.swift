import XCTest

/// Starts the app and acts like a person who looks at the main screen and its list window, on the
/// level "books" (spec E-07, C9 to C13; `docs/design/screens/library.html`). The controls are found
/// by their label, with their trait and their state, as VoiceOver finds them. The labels and the
/// identifiers are written out here on purpose: the test is a black box, so a changed text or
/// identifier fails it. The test uses the fake source of the app: its 14 books, and the three
/// words of `-ClamFake`. Every launch passes `-ClamOutputVolume 0`.
///
/// The areas are those of the places `list-tap-*` of `docs/design/skin.md`. A pixel of the look is
/// the width of the screen over 275, and each edge is on the nearest screen pixel, so the test
/// computes each edge as the skin does. QA runs it on a phone of 375 points at 2 screen pixels for
/// a point, and on phones of 393 and 440 points at 3.
@MainActor
final class LibraryUITests: XCTestCase {
  /// The title of each test book that the tests name, with its label for VoiceOver.
  private enum Book {
    static let soundCheck = "Sound check, 1 chapter, 0 percent"
    static let twelveHours = "Twelve hours, 1 chapter, 0 percent"
    static let verne =
      "Jules Verne - Twenty Thousand Leagues Under the Sea, 80 chapters, 0 percent"
    static let london = "Jack London - The Sea-Wolf, 39 chapters, 0 percent"
    static let conrad = "Joseph Conrad - The Mirror of the Sea, 15 chapters, 0 percent"
    static let threeMen =
      "Jerome K. Jerome - Three Men in a Boat (To Say Nothing of the Dog), 19 chapters, 0 percent"
  }

  /// How long a state may take to show, in seconds.
  private let limit: TimeInterval = 20
  /// The size of the tap target of PRD M13, in points. The frame of an element is a float, so a
  /// target of 44 points can read 43.99999999999997.
  private let tapMin: CGFloat = 44
  private let tolerance: CGFloat = 0.01

  override func setUpWithError() throws {
    continueAfterFailure = false
  }

  private func launchApp(plain: Bool = false, fake: String? = nil) -> XCUIApplication {
    let app = XCUIApplication()
    app.launchArguments =
      ["-ClamOutputVolume", "0"] + (plain ? ["-ClamSkin", "plain"] : [])
      + (fake.map { ["-ClamFake", $0] } ?? [])
    app.launch()
    return app
  }

  // MARK: - The look of the running phone

  /// How a pixel of the look lands on the screen of the running phone (`docs/design/skin.md`, "The
  /// windows and the pixel of the look"): a pixel is the width over 275, and an edge is on the
  /// nearest screen pixel.
  private struct Look {
    let width: CGFloat
    let height: CGFloat
    let scale: CGFloat

    @MainActor
    init(_ app: XCUIApplication) {
      let frame = app.windows.firstMatch.frame
      width = frame.width
      height = frame.height
      // The screenshot has the pixels of the screen, and the window has the points.
      let image = XCUIScreen.main.screenshot().image
      scale = (image.size.width * image.scale / width).rounded()
    }

    var pixel: Double { Double(width) / 275 }

    /// The place in points of the edge `n` pixels from the left or the top of a picture.
    func edge(_ n: Int) -> CGFloat {
      CGFloat((Double(n) * pixel * Double(scale)).rounded()) / scale
    }

    /// The bottom inset of iOS: 34 points, and none on the smallest phone (`skin.md`, "The
    /// phones").
    var bottomInset: CGFloat { width <= 375 ? 0 : 34 }

    /// The top of `window-list-bottom`, with no keyboard on the screen.
    var bottomTop: CGFloat { height - bottomInset - edge(38) }

    /// The picture of the confirmation at the place `list-confirm`, for a text with `extra` lines
    /// over three: it starts at pixel 27, it is 138 pixels over the end of the rows and 11 more for
    /// each line over three, and it is 220 pixels wide and 78 high with three lines. The kit draws
    /// a picture as large as the edges of its own pixels (`PixelGrid.size`), so the width is the
    /// edge of 220 pixels, which can differ by a screen pixel from the difference of two edges.
    func confirmation(extraLines extra: Int) -> CGRect {
      CGRect(
        x: edge(27), y: bottomTop - edge(138 + 11 * extra), width: edge(220),
        height: edge(78 + 11 * extra))
    }

    /// The area of a place `list-tap-*`, as `(start, width)` in points from the left of the screen.
    func span(start: Int, width: Int) -> (CGFloat, CGFloat) {
      (edge(start), edge(start + width) - edge(start))
    }
  }

  // MARK: - Finding what the user sees

  private func rem(_ app: XCUIApplication) -> XCUIElement { app.buttons["Remove a book"] }
  private func search(_ app: XCUIApplication) -> XCUIElement { app.searchFields["Search"] }
  private func clear(_ app: XCUIApplication) -> XCUIElement { app.buttons["Clear the text"] }
  private func book(_ app: XCUIApplication, _ label: String) -> XCUIElement { app.buttons[label] }

  /// The rows of the books that are built: a list builds the rows of its screen and two more at each
  /// side, and the ones beyond the screen are in the tree and are not hittable.
  private func rows(_ app: XCUIApplication) -> [XCUIElement] {
    app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'library.book.'"))
      .allElementsBoundByIndex
  }

  private func waitForBooks(_ app: XCUIApplication) {
    XCTAssertTrue(book(app, Book.soundCheck).waitForExistence(timeout: limit), "no book")
  }

  private func text(_ app: XCUIApplication, _ label: String) -> XCUIElement {
    app.staticTexts[label]
  }

  /// Types the text in the search field, as a user does.
  private func type(_ words: String, in app: XCUIApplication) {
    let field = search(app)
    XCTAssertTrue(field.waitForExistence(timeout: limit))
    field.tap()
    field.typeText(words)
  }

  private func attach(_ name: String) {
    let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
    attachment.name = name
    attachment.lifetime = .keepAlways
    add(attachment)
  }

  // MARK: - The root and the three words of -ClamFake

  func testTheRootIsTheMainScreenWithTheBooksOfTheLibrary() {
    let app = launchApp()
    waitForBooks(app)
    XCTAssertTrue(text(app, "Books").exists, "the title of the list window")
    XCTAssertTrue(book(app, Book.twelveHours).exists)
    XCTAssertTrue(book(app, Book.verne).exists)
    XCTAssertTrue(book(app, Book.verne).isHittable)
    XCTAssertEqual(rem(app).isSelected, false)
    XCTAssertTrue(search(app).exists)
    // The stub of stage 1 and the gallery are not on this screen.
    XCTAssertFalse(app.staticTexts["about.title"].exists)
    XCTAssertFalse(app.sliders.firstMatch.exists)
  }

  func testTheWordNoBookGivesTheMessageOfAnEmptyLibraryWithNoAction() {
    let app = launchApp(fake: "no-book")
    XCTAssertTrue(text(app, "No book is here yet.").waitForExistence(timeout: limit))
    XCTAssertTrue(rows(app).isEmpty)
    XCTAssertFalse(app.buttons["Try again"].exists)
    // ADD is a decoration until E-11, so nothing on this screen adds a book.
    XCTAssertFalse(app.buttons["Add a book"].exists)
  }

  func testTheWordBooksWaitGivesTheMessageOfALibraryThatReads() {
    let app = launchApp(fake: "books-wait")
    XCTAssertTrue(text(app, "Loading the books...").waitForExistence(timeout: limit))
    XCTAssertTrue(rows(app).isEmpty)
    // A text of the search changes nothing while the library reads.
    XCTAssertTrue(search(app).exists)
  }

  func testTheWordBooksFailGivesTheReasonAndTryAgainBringsTheRows() {
    let app = launchApp(fake: "books-fail")
    XCTAssertTrue(
      text(app, "Cannot read the list of books. No network.").waitForExistence(timeout: limit))
    let again = app.buttons["Try again"]
    XCTAssertTrue(again.exists)
    XCTAssertTrue(rows(app).isEmpty)
    again.tap()
    waitForBooks(app)
    XCTAssertFalse(text(app, "Cannot read the list of books. No network.").exists)
    XCTAssertFalse(app.buttons["Try again"].exists)
  }

  // MARK: - The controls, in both skins

  private func checkControls(plain: Bool) {
    let app = launchApp(plain: plain)
    waitForBooks(app)
    XCTAssertTrue(text(app, "Books").exists)
    // The search field is a search field with the label "Search" and no text.
    let field = search(app)
    XCTAssertEqual(field.elementType, .searchField)
    // The plain skin is a field of UIKit, which says its prompt as its value while it is empty.
    XCTAssertTrue(["", "Search"].contains((field.value as? String) ?? ""), "\(field.value ?? "")")
    // REM is a button that is not selected.
    XCTAssertEqual(rem(app).elementType, .button)
    XCTAssertFalse(rem(app).isSelected)
    XCTAssertTrue(rem(app).isEnabled)
    // A book row is a button with the title, the count and the percent.
    let first = book(app, Book.soundCheck)
    XCTAssertEqual(first.elementType, .button)
    XCTAssertFalse(first.isSelected, "no row is marked until E-08")
    // No clear control while the field has no text.
    XCTAssertFalse(clear(app).exists)

    type("sea", in: app)
    XCTAssertEqual(search(app).value as? String, "sea")
    XCTAssertTrue(clear(app).waitForExistence(timeout: limit))
    XCTAssertEqual(clear(app).elementType, .button)
    XCTAssertFalse(book(app, Book.soundCheck).exists)
    XCTAssertTrue(book(app, Book.london).exists)

    // REM selected while it is pressed in.
    app.typeText("\n")
    rem(app).tap()
    XCTAssertTrue(rem(app).isSelected)
    XCTAssertTrue(text(app, "Tap a book").waitForExistence(timeout: limit))
    XCTAssertFalse(search(app).exists, "the black box takes no typing while REM is on")
    rem(app).tap()
    XCTAssertFalse(rem(app).isSelected)
    XCTAssertTrue(search(app).waitForExistence(timeout: limit))
  }

  func testEachControlHasItsLabelItsTraitAndItsStateInTheRetroSkin() {
    checkControls(plain: false)
  }

  func testEachControlHasItsLabelItsTraitAndItsStateInThePlainSkin() {
    checkControls(plain: true)
  }

  /// Nothing on the screen that VoiceOver reads is a decoration: the buttons are REM, the rows and
  /// the clear control, and no element with a label is over the rows or in the main window.
  func testNoDecorationAndNoPartOfTheMainWindowIsAnElementThatTheUserCanFind() {
    let app = launchApp()
    waitForBooks(app)
    // The names that the user can find, and no other.
    var buttons = Set(app.buttons.allElementsBoundByIndex.map(\.label))
    let allowed = rows(app).map(\.label) + ["Remove a book"]
    buttons.subtract(allowed)
    XCTAssertEqual(buttons, [], "a button that is no row and no REM")
    XCTAssertEqual(app.buttons.matching(NSPredicate(format: "label == 'Add a book'")).count, 0)
    XCTAssertEqual(app.images.count, 0, "a picture is an element")
    XCTAssertEqual(app.sliders.count, 0, "the sliders of the main window are no function yet")
    // The texts are the title of the window and nothing else.
    let texts = Set(app.staticTexts.allElementsBoundByIndex.map(\.label))
    XCTAssertEqual(texts, ["Books"])
  }

  private func audit(_ app: XCUIApplication) throws {
    try app.performAccessibilityAudit(for: .sufficientElementDescription)
  }

  func testTheAccessibilityAuditFindsNoElementWithoutADescription() throws {
    for plain in [false, true] {
      let app = launchApp(plain: plain)
      waitForBooks(app)
      try audit(app)
      type("sea", in: app)
      try app.performAccessibilityAudit(for: .sufficientElementDescription)
      app.typeText("\n")
      rem(app).tap()
      try app.performAccessibilityAudit(for: .sufficientElementDescription)
      book(app, Book.london).tap()
      XCTAssertTrue(app.buttons["Remove"].waitForExistence(timeout: limit))
      try app.performAccessibilityAudit(for: .sufficientElementDescription)
      app.terminate()
    }
  }

  // MARK: - The search

  func testATextInTheSearchFieldLeavesTheRowsThatHaveItAndClearBringsEachBookBack() {
    let app = launchApp()
    waitForBooks(app)
    type("sea", in: app)
    XCTAssertTrue(app.keyboards.count > 0)
    XCTAssertTrue(book(app, Book.london).waitForExistence(timeout: limit))
    XCTAssertTrue(book(app, Book.verne).exists)
    XCTAssertTrue(book(app, Book.conrad).exists)
    XCTAssertFalse(book(app, Book.soundCheck).exists)
    XCTAssertFalse(book(app, Book.twelveHours).exists)
    XCTAssertEqual(rows(app).count, 3)
    // The search keeps the order of the list: Verne, London, Conrad.
    XCTAssertEqual(rows(app).map(\.label), [Book.verne, Book.london, Book.conrad])

    // A capital letter and a small letter are the same letter, and each word must be there.
    clear(app).tap()
    XCTAssertTrue(book(app, Book.soundCheck).waitForExistence(timeout: limit))
    XCTAssertEqual(search(app).value as? String, "")
    app.typeText("SEA wolf")
    XCTAssertTrue(book(app, Book.london).waitForExistence(timeout: limit))
    XCTAssertEqual(rows(app).count, 1)

    // A text that no title has gives the message with the text only.
    clear(app).tap()
    app.typeText("zzz")
    XCTAssertTrue(text(app, "No book has \"zzz\" in its title.").waitForExistence(timeout: limit))
    XCTAssertEqual(rows(app).count, 0)
    XCTAssertFalse(app.buttons["Try again"].exists)

    // The return key sends the keyboard away, and the text and its message stay.
    app.typeText("\n")
    XCTAssertEqual(app.keyboards.count, 0, "the return key did not send the keyboard away")
    XCTAssertEqual(search(app).value as? String, "zzz")
    XCTAssertTrue(text(app, "No book has \"zzz\" in its title.").exists)
  }

  func testAScrollOfTheListSendsTheKeyboardAway() {
    let app = launchApp()
    waitForBooks(app)
    type("e", in: app)
    XCTAssertTrue(app.keyboards.count > 0)
    XCTAssertTrue(book(app, Book.verne).waitForExistence(timeout: limit))
    app.scrollViews.firstMatch.swipeUp(velocity: .slow)
    let gone = NSPredicate(format: "count == 0")
    expectation(for: gone, evaluatedWith: app.keyboards)
    waitForExpectations(timeout: limit)
    XCTAssertEqual(search(app).value as? String, "e", "the text stays")
  }

  func testTheListWindowEndsAtTheKeyboardWhileItIsOnTheScreen() {
    let app = launchApp()
    waitForBooks(app)
    let look = Look(app)
    XCTAssertEqual(rem(app).frame.minY, look.bottomTop, accuracy: tolerance)
    type("e", in: app)
    let keyboard = app.keyboards.firstMatch
    XCTAssertTrue(keyboard.waitForExistence(timeout: limit))
    // The bottom of the window, its 38 pixels, ends where the keyboard starts or above it.
    XCTAssertLessThanOrEqual(rem(app).frame.minY + look.edge(38), keyboard.frame.minY + 1)
    XCTAssertLessThan(rem(app).frame.minY, look.bottomTop)
    XCTAssertTrue(rem(app).isHittable)
  }

  // MARK: - The removal

  func testRemABookAndRemoveTakeTheRowAwayAndCancelChangesNothing() {
    let app = launchApp()
    waitForBooks(app)
    // A tap on a book does nothing unless REM is on.
    book(app, Book.soundCheck).tap()
    XCTAssertFalse(app.buttons["Remove"].exists)
    XCTAssertTrue(book(app, Book.soundCheck).exists)

    // Cancel.
    rem(app).tap()
    book(app, Book.soundCheck).tap()
    let remove = app.buttons["Remove"]
    XCTAssertTrue(remove.waitForExistence(timeout: limit))
    XCTAssertTrue(app.buttons["Cancel"].exists)
    XCTAssertTrue(
      text(app, "Sound check leaves Clam. Nothing changes in the source.").exists)
    XCTAssertTrue(text(app, "REMOVE THE BOOK?").exists)
    app.buttons["Cancel"].tap()
    XCTAssertFalse(app.buttons["Cancel"].exists)
    XCTAssertTrue(book(app, Book.soundCheck).exists, "Cancel changes nothing")
    XCTAssertFalse(rem(app).isSelected, "each answer sets REM off")

    // Remove.
    rem(app).tap()
    book(app, Book.soundCheck).tap()
    XCTAssertTrue(remove.waitForExistence(timeout: limit))
    remove.tap()
    let gone = NSPredicate(format: "exists == false")
    expectation(for: gone, evaluatedWith: book(app, Book.soundCheck))
    waitForExpectations(timeout: limit)
    XCTAssertFalse(rem(app).isSelected)
    XCTAssertTrue(book(app, Book.twelveHours).exists)
    XCTAssertEqual(rows(app).first?.identifier, "library.book.0")
    XCTAssertEqual(rows(app).first?.label, Book.twelveHours)
    XCTAssertTrue(search(app).waitForExistence(timeout: limit))
  }

  func testTheRemovalFollowsTheSearchAndTheConfirmationNamesTheBook() {
    let app = launchApp()
    waitForBooks(app)
    type("sea", in: app)
    app.typeText("\n")
    rem(app).tap()
    // The list keeps the rows of the search while REM is on.
    XCTAssertEqual(rows(app).count, 3)
    book(app, Book.london).tap()
    XCTAssertTrue(
      text(app, "Jack London - The Sea-Wolf leaves Clam. Nothing changes in the source.")
        .waitForExistence(timeout: limit))
    app.buttons["Remove"].tap()
    let gone = NSPredicate(format: "exists == false")
    expectation(for: gone, evaluatedWith: book(app, Book.london))
    waitForExpectations(timeout: limit)
    XCTAssertEqual(rows(app).map(\.label), [Book.verne, Book.conrad])
    // The text of the search is still there, and the other books stay out of the list.
    XCTAssertEqual(search(app).value as? String, "sea")
    XCTAssertFalse(book(app, Book.soundCheck).exists)
  }

  func testWhileTheConfirmationIsOnTheScreenNothingBehindItAnswersATouch() {
    let app = launchApp()
    waitForBooks(app)
    rem(app).tap()
    book(app, Book.twelveHours).tap()
    XCTAssertTrue(app.buttons["Remove"].waitForExistence(timeout: limit))
    // A tap on the place of REM, which is behind the pattern, does not set REM off.
    let look = Look(app)
    let place = app.coordinate(withNormalizedOffset: .zero).withOffset(
      CGVector(dx: look.edge(55), dy: look.bottomTop + look.edge(16)))
    place.tap()
    XCTAssertTrue(app.buttons["Remove"].exists, "the confirmation went away")
    // A tap on the row behind the pattern brings no other confirmation and no other book.
    let row = app.coordinate(withNormalizedOffset: .zero).withOffset(
      CGVector(dx: look.width / 2, dy: look.height * 0.3))
    row.tap()
    XCTAssertTrue(
      text(app, "Twelve hours leaves Clam. Nothing changes in the source.").exists)
    app.buttons["Cancel"].tap()
    XCTAssertTrue(book(app, Book.twelveHours).exists)
  }

  /// The picture of the confirmation, which is the one element of the alert as wide as the picture
  /// and as high as one of its heights. It has no label, so the test finds it by its frame.
  private func confirmationPicture(_ app: XCUIApplication, look: Look) -> (XCUIElement, Int)? {
    let alert = app.descendants(matching: .alert).firstMatch
    guard alert.waitForExistence(timeout: limit) else { return nil }
    let width = look.edge(220)
    for extra in 0...6 {
      let found = alert.descendants(matching: .other).allElementsBoundByIndex.first {
        abs($0.frame.width - width) < tolerance
          && abs($0.frame.height - look.edge(78 + 11 * extra)) < tolerance
      }
      if let found { return (found, extra) }
    }
    return nil
  }

  /// The confirmation stands at the place `list-confirm`, to the screen pixel: pixel 27 from the
  /// left, and its top 138 pixels over the end of the rows (the top of `window-list-bottom`), and 11
  /// more for each line of text over three. The actions stay at their place when a line comes.
  func testTheConfirmationStandsAtItsPlace() {
    let app = launchApp()
    waitForBooks(app)
    let look = Look(app)
    var cancelTops: [CGFloat] = []
    for (label, mustBeLong) in [(Book.soundCheck, false), (Book.threeMen, true)] {
      rem(app).tap()
      book(app, label).tap()
      guard let (picture, extra) = confirmationPicture(app, look: look) else {
        XCTFail("no picture of the confirmation at a height of the rule")
        return
      }
      if mustBeLong {
        XCTAssertGreaterThan(extra, 0, "the long title has a line over three")
      } else {
        XCTAssertEqual(extra, 0, "the short title has three lines")
      }
      let expected = look.confirmation(extraLines: extra)
      XCTAssertEqual(picture.frame.minX, expected.minX, accuracy: tolerance, "start")
      XCTAssertEqual(picture.frame.minY, expected.minY, accuracy: tolerance, "top")
      XCTAssertEqual(picture.frame.width, expected.width, accuracy: tolerance, "width")
      XCTAssertEqual(picture.frame.height, expected.height, accuracy: tolerance, "height")
      XCTAssertEqual(
        picture.frame.maxY, look.bottomTop - look.edge(138) + look.edge(78), accuracy: 1,
        "the bottom of the picture stays")
      cancelTops.append(app.buttons["Cancel"].frame.minY)
      app.buttons["Cancel"].tap()
    }
    XCTAssertEqual(cancelTops[0], cancelTops[1], accuracy: 1, "the actions stay at their place")
  }

  /// A tap on REM while the field has the keyboard sends the keyboard away: the field goes with
  /// the button, and the box says "Tap a book". The text of the search stays, and the keyboard does
  /// not come back after "Cancel". (The action "Remove" of VoiceOver, which brings the confirmation
  /// with no tap on REM, cannot be done by XCUITest: QA reads it from the code, and step 7 of C15
  /// checks it by hand.)
  func testTheKeyboardGoesAwayWhenRemIsTappedAndDoesNotComeBack() {
    let app = launchApp()
    waitForBooks(app)
    type("sea", in: app)
    XCTAssertTrue(app.keyboards.count > 0)
    rem(app).tap()
    expectation(for: NSPredicate(format: "count == 0"), evaluatedWith: app.keyboards)
    waitForExpectations(timeout: limit)
    book(app, Book.london).tap()
    XCTAssertTrue(app.buttons["Cancel"].waitForExistence(timeout: limit))
    XCTAssertEqual(app.keyboards.count, 0, "no keyboard with the confirmation")
    app.buttons["Cancel"].tap()
    XCTAssertTrue(search(app).waitForExistence(timeout: limit))
    XCTAssertEqual(search(app).value as? String, "sea", "the text stays")
    XCTAssertEqual(app.keyboards.count, 0, "the keyboard does not come back")
  }

  /// The count of the pixels of the bar of a row (`row-bar`, `#0000c6`) in `rect`, in points of the
  /// screen. The pattern behind the confirmation keeps each second pixel at its color, so the bar
  /// is still in the screenshot, thinner.
  private func barPixels(in rect: CGRect, scale: CGFloat) -> Int {
    guard let image = XCUIScreen.main.screenshot().image.cgImage else { return 0 }
    let width = image.width
    let height = image.height
    var bytes = [UInt8](repeating: 0, count: width * height * 4)
    let drawn = bytes.withUnsafeMutableBytes { buffer -> Bool in
      guard
        let context = CGContext(
          data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8,
          bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
      else { return false }
      context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
      return true
    }
    guard drawn else { return 0 }
    var count = 0
    let top = max(0, Int(rect.minY * scale))
    let bottom = min(height, Int(rect.maxY * scale))
    let left = max(0, Int(rect.minX * scale))
    let right = min(width, Int(rect.maxX * scale))
    guard top < bottom, left < right else { return 0 }
    for y in top..<bottom {
      for x in left..<right {
        let at = (y * width + x) * 4
        if Int(bytes[at]) <= 24 && Int(bytes[at + 1]) <= 24 && abs(Int(bytes[at + 2]) - 198) <= 24 {
          count += 1
        }
      }
    }
    return count
  }

  /// Frame L7b draws the tapped row behind the confirmation with the bar of a row under the finger
  /// ("After a tap on row 4"). The bar stays while the confirmation is on the screen, and goes away
  /// with "Cancel" and with "Remove". The rows next to it have no bar.
  func testTheTappedRowKeepsTheBarOfARowUnderTheFingerWhileTheConfirmationIsOnTheScreen() {
    let app = launchApp()
    waitForBooks(app)
    let look = Look(app)
    let row = { (index: Int) in app.buttons["library.book.\(index)"] }
    let tapped = row(3).frame
    let next = [row(1).frame, row(2).frame]
    XCTAssertEqual(barPixels(in: tapped, scale: look.scale), 0, "no bar before the tap")

    rem(app).tap()
    row(3).tap()
    XCTAssertTrue(app.buttons["Cancel"].waitForExistence(timeout: limit))
    let held = barPixels(in: tapped, scale: look.scale)
    XCTAssertGreaterThan(held, 500, "the tapped row has no bar behind the confirmation")
    for frame in next {
      XCTAssertEqual(barPixels(in: frame, scale: look.scale), 0, "a row next to it has a bar")
    }

    app.buttons["Cancel"].tap()
    XCTAssertFalse(app.buttons["Cancel"].exists)
    XCTAssertEqual(barPixels(in: tapped, scale: look.scale), 0, "the bar stays after Cancel")

    rem(app).tap()
    row(3).tap()
    XCTAssertTrue(app.buttons["Remove"].waitForExistence(timeout: limit))
    XCTAssertGreaterThan(barPixels(in: tapped, scale: look.scale), 500)
    app.buttons["Remove"].tap()
    expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: app.buttons["Remove"])
    waitForExpectations(timeout: limit)
    XCTAssertEqual(barPixels(in: tapped, scale: look.scale), 0, "the bar stays after Remove")
  }

  // MARK: - The areas

  /// The area of REM and of the clear control are the places `list-tap-button-2` and
  /// `list-tap-clear`, on the screen pixel, and each is 33 pixels high from the top of
  /// `window-list-bottom`. The kit's own tests cover the areas of the field, which this screen
  /// finds by a tap: `testTheSearchFieldAnswersATapOnItsAreaAndNotOutsideIt`.
  func testRemAndTheClearControlHaveTheAreasOfTheirPlaces() {
    let app = launchApp()
    waitForBooks(app)
    let look = Look(app)
    let height = look.edge(33)

    let (remStart, remWidth) = look.span(start: 40, width: 33)
    let remFrame = rem(app).frame
    XCTAssertEqual(remFrame.minX, remStart, accuracy: tolerance, "REM starts")
    XCTAssertEqual(remFrame.width, remWidth, accuracy: tolerance, "REM is wide")
    XCTAssertEqual(remFrame.minY, look.bottomTop, accuracy: tolerance, "REM top")
    XCTAssertEqual(remFrame.height, height, accuracy: tolerance, "REM is high")

    type("sea", in: app)
    let (clearStart, clearWidth) = look.span(start: 202, width: 33)
    let clearFrame = clear(app).frame
    // The keyboard moves the window up, and the bottom keeps its height.
    XCTAssertEqual(clearFrame.minX, clearStart, accuracy: tolerance, "clear starts")
    XCTAssertEqual(clearFrame.width, clearWidth, accuracy: tolerance, "clear is wide")
    XCTAssertEqual(clearFrame.height, height, accuracy: tolerance, "clear is high")
    XCTAssertEqual(clearFrame.minY, rem(app).frame.minY, accuracy: tolerance, "clear top")
  }

  /// The field answers a tap on its area, from pixel 130 to 222 of the window, and on nothing
  /// outside it; while it has a text, its area ends at 202, where the clear control starts.
  func testTheSearchFieldAnswersATapOnItsAreaAndNotOutsideIt() {
    let app = launchApp()
    waitForBooks(app)
    let look = Look(app)
    let (start, width) = look.span(start: 130, width: 92)
    let top = look.bottomTop
    let height = look.edge(33)
    let inside: CGFloat = 1
    func tap(_ x: CGFloat, _ y: CGFloat) {
      app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y)).tap()
    }
    func dismiss() {
      if app.keyboards.count > 0 { app.typeText("\n") }
      XCTAssertEqual(app.keyboards.count, 0)
    }

    // Inside, at the four corners: each brings the keyboard.
    for (x, y) in [
      (start + inside, top + inside), (start + width - inside, top + inside),
      (start + inside, top + height - inside), (start + width - inside, top + height - inside),
    ] {
      tap(x, y)
      XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: limit), "\(x), \(y)")
      // The window moved up with the keyboard: the same places, over the keyboard.
      dismiss()
      XCTAssertEqual(rem(app).frame.minY, look.bottomTop, accuracy: tolerance)
    }
    // Outside, a point after each side of the area: no keyboard.
    for (x, y) in [
      (start - inside, top + height / 2), (start + width + inside, top + height / 2),
      (start + width / 2, top + height + inside),
    ] {
      tap(x, y)
      XCTAssertEqual(app.keyboards.count, 0, "a tap at \(x), \(y) brought the keyboard")
    }

    // With a text, the area ends at pixel 202 and the clear control starts.
    type("sea", in: app)
    dismiss()
    let boundary = look.edge(202)
    tap(boundary - inside, top + height / 2)
    XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: limit))
    XCTAssertEqual(search(app).value as? String, "sea")
    dismiss()
    tap(boundary + inside, top + height / 2)
    expectation(
      for: NSPredicate(format: "value == ''"), evaluatedWith: search(app))
    waitForExpectations(timeout: limit)
    XCTAssertEqual(app.keyboards.count, 0)
  }

  /// The areas that are on the screen at the same time share no point, without the keyboard and
  /// with it: REM, the clear control, and the rows that the user can reach.
  func testTwoAreasThatAreOnTheScreenTogetherShareNoPoint() {
    let app = launchApp()
    waitForBooks(app)
    func check(_ when: String) {
      var frames = [rem(app).frame]
      if clear(app).exists { frames.append(clear(app).frame) }
      let list = app.scrollViews.firstMatch.frame
      for row in rows(app) where row.isHittable {
        frames.append(row.frame.intersection(list))
      }
      for (index, first) in frames.enumerated() {
        for second in frames[(index + 1)...] {
          let both = first.insetBy(dx: tolerance, dy: tolerance).intersection(
            second.insetBy(dx: tolerance, dy: tolerance))
          XCTAssertTrue(
            both.isNull || both.isEmpty, "\(when): \(first) and \(second) share a point")
        }
      }
    }
    check("without the keyboard")
    type("e", in: app)
    check("with the keyboard")
  }

  /// Each control that is not under the list has an area of 44 by 44 points or more: a row, and
  /// the action of a message.
  func testEachOtherControlHas44PointsOrMore() {
    let app = launchApp()
    waitForBooks(app)
    for row in rows(app) where row.isHittable {
      XCTAssertGreaterThanOrEqual(row.frame.width, tapMin - tolerance, row.label)
      XCTAssertGreaterThanOrEqual(
        min(row.frame.height, 45), tapMin - tolerance, "\(row.label): \(row.frame.height)")
    }
    app.terminate()
    let failed = launchApp(fake: "books-fail")
    let again = failed.buttons["Try again"]
    XCTAssertTrue(again.waitForExistence(timeout: limit))
    XCTAssertGreaterThanOrEqual(again.frame.width, tapMin - tolerance)
    XCTAssertGreaterThanOrEqual(again.frame.height, tapMin - tolerance)
  }

  // MARK: - The screenshots for the frames

  /// The screens of the frames L1, L2, L4 to L7b, L19, L20a and L20b, as attachments: QA puts each next to its
  /// frame of `library.html`. The name has the width of the screen.
  func testTheScreenshotsOfTheFrames() {
    let width = Int(Look(launchApp(fake: "books-wait")).width)
    attach("L1-\(width)")
    var app = launchApp(fake: "books-fail")
    XCTAssertTrue(app.buttons["Try again"].waitForExistence(timeout: limit))
    attach("L4-\(width)")
    app = launchApp(fake: "no-book")
    XCTAssertTrue(text(app, "No book is here yet.").waitForExistence(timeout: limit))
    attach("L19-\(width)")
    app = launchApp()
    waitForBooks(app)
    attach("L2-\(width)")
    type("sea", in: app)
    attach("L5-\(width)")
    clear(app).tap()
    app.typeText("zzz")
    XCTAssertTrue(text(app, "No book has \"zzz\" in its title.").waitForExistence(timeout: limit))
    attach("L6-\(width)")
    app.typeText("\n")
    clear(app).tap()
    rem(app).tap()
    XCTAssertTrue(text(app, "Tap a book").waitForExistence(timeout: limit))
    attach("L7a-\(width)")
    app.buttons.matching(NSPredicate(format: "identifier == 'library.book.3'")).firstMatch.tap()
    XCTAssertTrue(app.buttons["Remove"].waitForExistence(timeout: limit))
    // The confirmation is next to L20a at 375 points, L7b at 393 and L20b at 440.
    attach("\(width == 375 ? "L20a" : width == 440 ? "L20b" : "L7b")-\(width)")
  }
}
