import SwiftUI
import Testing

@testable import DesignSystem

/// What a task window draws and where its parts stand (spec E-05, "The kit", Panel and Title bar,
/// C8 and C10). The places are `task-*` of `skin.md` and those of `kit.html`, board K17.
@MainActor
@Suite struct TaskWindowArtTests {
  private let skin = TestSkin()

  private func art(_ kind: TaskWindowKind, skin custom: (any Skin)? = nil) -> TaskWindowArt {
    TaskWindowArt(kind: kind, skin: custom ?? skin)
  }

  @Test func eachKindHasItsOwnTopPicture() {
    #expect(TaskWindowKind.signIn.top == .windowSignInTop)
    #expect(TaskWindowKind.addBook.top == .windowAddBookTop)
    #expect(TaskWindowKind.about.top == .windowAboutTop)
  }

  @Test func aSignInWindowAndAnAddABookWindowAre275By138() {
    for kind in [TaskWindowKind.signIn, .addBook] {
      let art = art(kind)
      #expect(art.width == 275)
      #expect(art.height == 138)
      #expect(art.panel == PixelRect(11, 24, 253, 46))
      #expect(art.actionsTop == 107)
    }
  }

  @Test func theAboutWindowIs210HighWithAPanelOf142AndItsActionsLower() {
    let art = art(.about)
    #expect(art.height == 210)
    #expect(art.panel == PixelRect(11, 24, 253, 142))
    #expect(art.actionsTop == 176)
  }

  @Test func theSquareWithTheCrossIs33By33PixelsAtTheEndOfTheTop() {
    #expect(art(.signIn).closeRect == PixelRect(242, 0, 33, 33))
  }

  @Test func theLinesOfThePanelStandAtAStepOf13() {
    let art = art(.signIn)
    #expect(art.lineAt(0) == PixelPoint(16, 29))
    #expect(art.lineAt(1) == PixelPoint(16, 42))
    #expect(art.lineAt(2) == PixelPoint(16, 55))
    // The busy mark of the third line is 3 pixels under the top of that line.
    #expect(art.busyAt(2) == PixelPoint(16, 58))
    #expect(art.busyAt(2).y - art.lineAt(2).y == 3)
  }

  // MARK: The drawing

  @Test func theBodyIsTheOneRowOfTheFaceRepeatedBetweenTheTopAndTheBottom() throws {
    let ops = art(.signIn).frame()
    let rows = ops.compactMap { op -> Int? in
      if case .picture(.windowTaskBody, let source, let at) = op {
        #expect(source == PixelRect(0, 0, 275, 1))
        return at.y
      }
      return nil
    }
    #expect(rows == Array(22..<128))
    #expect(
      ops.contains(
        .picture(.windowTaskBottom, source: PixelRect(0, 0, 275, 10), at: PixelPoint(0, 128))))
  }

  @Test func theBodyOfTheAboutWindowIsTaller() {
    let rows = art(.about).frame().filter {
      if case .picture(.windowTaskBody, _, _) = $0 { return true }
      return false
    }
    #expect(rows.count == 210 - 22 - 10)
  }

  @Test func theBlackPanelIsSunkenWithADarkLineOverAndBeforeAndALitLineAfterAndUnder() {
    let ops = art(.signIn).frame()
    let tail = Array(ops.suffix(5))
    #expect(
      tail == [
        .fill(PixelRect(10, 23, 254, 1), .displayEdgeDark),
        .fill(PixelRect(10, 24, 1, 47), .displayEdgeDark),
        .fill(PixelRect(264, 24, 1, 46), .displayEdgeLight),
        .fill(PixelRect(11, 70, 254, 1), .displayEdgeLight),
        .fill(PixelRect(11, 24, 253, 46), .displayBack),
      ])
  }

  @Test func aSkinWithNoPictureGetsAPlainBoxUnderTheTop() {
    let ops = art(.signIn, skin: PlainSkin()).frame()
    #expect(ops.first == .fill(PixelRect(0, 22, 275, 116), .frameFace))
    #expect(ops.count == 6)
  }

  @Test func theToneOfALineGivesItsColor() {
    #expect(TaskWindow<EmptyView>.Line.Tone.plain.color == .displayText)
    #expect(TaskWindow<EmptyView>.Line.Tone.marked.color == .displayTextMarked)
    #expect(TaskWindow<EmptyView>.Line.Tone.warn.color == .displayTextWarn)
  }
}
