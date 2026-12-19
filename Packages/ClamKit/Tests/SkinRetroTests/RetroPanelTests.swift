import DesignSystem
import SwiftUI
import Testing

@testable import SkinRetro

/// The kit draws a window picture as wide as the screen, with hard edges (spec E-05, C6): each
/// pixel of the file is a block of one color, and each edge is on the nearest screen pixel
/// (`docs/design/skin.md`, "The windows and the pixel of the look"). The main window is 750, 1179
/// and 1320 screen pixels wide at 375, 393 and 440 points.
@MainActor
@Suite struct RetroPanelTests {
  private let skin = RetroSkin()

  @Test(arguments: Phone.all)
  func windowMainFillsTheWidthOfThePhoneWithABlockForEachPixelOfItsFile(phone: Phone) throws {
    let screen = try renderStage(Panel(.windowMain), rows: 116, phone: phone, skin: skin)
    let widths = [375.0: 750, 393: 1179, 440: 1320]
    #expect(screen.width == widths[phone.width], "\(phone)")
    #expect(screen.height == phone.edge(116), "\(phone)")
    let file = try Pixels.fromSVG(named: "window-main")
    #expect(screen.firstBlockDifference(from: file, phone: phone) == nil, "\(phone)")
  }

  @Test(arguments: Phone.all)
  func theOtherWindowPicturesAreDrawnTheSameWay(phone: Phone) throws {
    for (name, picture, rows) in [
      ("window-list-top", PictureName.windowListTop, 20),
      ("window-list-bottom", .windowListBottom, 38),
      ("window-sign-in-top", .windowSignInTop, 22),
    ] {
      let screen = try renderStage(Panel(picture), rows: rows, phone: phone, skin: skin)
      #expect(screen.width == phone.edge(275), "\(name) \(phone)")
      let file = try Pixels.fromSVG(named: name)
      #expect(screen.firstBlockDifference(from: file, phone: phone) == nil, "\(name) \(phone)")
    }
  }

  @Test(arguments: Phone.all)
  func aPartOfAPictureHasTheScreenPixelsThatTheWholePictureHasThere(phone: Phone) throws {
    let part = PixelRect(9, 20, 96, 46)
    let whole = try renderStage(Panel(.windowMain), rows: 116, phone: phone, skin: skin)
    let cut = try renderStage(Panel(.windowMain, crop: part), rows: 46, phone: phone, skin: skin)
    let left = phone.edge(part.x)
    let top = phone.edge(part.y)
    let width = phone.edge(part.x + part.width) - left
    let height = phone.edge(part.y + part.height) - top
    for y in 0..<height {
      for x in 0..<width {
        // One expectation for the whole part: a part has thousands of screen pixels.
        if cut.color(x: x, y: y) != whole.color(x: left + x, y: top + y) {
          Issue.record("screen pixel \(x), \(y) of the part differs, \(phone)")
          return
        }
      }
    }
  }

  @Test(arguments: Phone.all)
  func aContentOverAWindowIsOnTheGridOfThatWindow(phone: Phone) throws {
    // The words mono and stereo stand at 217 and 241 of the main window. Each of their pixels is
    // the block from the edge `x + column` of the window, as the page draws them.
    let words = Panel(.windowMain) { ChannelWords(.stereo, label: "Stereo") }
    let screen = try renderStage(words, rows: 116, phone: phone, skin: skin)
    let window = try Pixels.fromSVG(named: "window-main")
    let expected =
      window
      .overlaid(try Pixels.fromSVG(named: "word-mono-off"), x: 217, y: 41)
      .overlaid(try Pixels.fromSVG(named: "word-stereo-on"), x: 241, y: 41)
    #expect(screen.firstBlockDifference(from: expected, phone: phone) == nil, "\(phone)")
  }

  @Test func theLitWordStereoStartsAtScreenPixel1055OnAPhoneOf393Points() throws {
    // The top line of the word starts 5 pixels after the word: it is the edge 246 of the window,
    // and 246 times 4.2873 is 1054.67. A content that counted from its own top left pixel would
    // start it at 1033 + 21 = 1054 (`docs/design/skin.md`, "The windows and the pixel of the look").
    let phone = Phone.reference
    let word = try Pixels.fromSVG(named: "word-stereo-on")
    let window = try Pixels.fromSVG(named: "window-main")
    let row = try #require((0..<word.height).first { word.color(x: 5, y: $0) != nil })
    let lit = try #require(word.color(x: 5, y: row))
    #expect((0..<5).allSatisfy { word.color(x: $0, y: row) == nil }, "the line starts at 5")
    let screen = try renderStage(
      Panel(.windowMain) { ChannelWords(.stereo, label: "Stereo") }, rows: 116, phone: phone,
      skin: skin)
    let y = phone.edge(41 + row) + 1
    #expect(phone.edge(246) == 1055)
    #expect(screen.color(x: 1055, y: y) == lit)
    let before = try #require(window.color(x: 241 + 4, y: 41 + row))
    #expect(before != lit)
    #expect(screen.color(x: 1054, y: y) == before)
  }
}
