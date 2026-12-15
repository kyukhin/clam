import SwiftUI
import Testing
import UIKit

@testable import DesignSystem

/// What a text field draws in each of its states (spec E-05, "The kit", Text field, C7 and C8). The
/// skin of the tests has letters of 4 pixels, so each letter steps 5 pixels, as the letters of the
/// field do in the retro skin. The places and the edges are those of `kit.html`, boards K8 and K17.
@MainActor
@Suite struct FieldArtTests {
  private let skin = TestSkin.uniform(width: 4)

  private func make(
    _ style: KitTextField.Style = .list, text: String = "", prompt: String = "Search",
    hides: Bool = false, keyboard: Bool = false, skin custom: (any Skin)? = nil
  ) -> FieldArt {
    FieldArt(
      style, skin: custom ?? skin, text: text, prompt: prompt, hidesLetters: hides,
      hasKeyboard: keyboard)
  }

  private func fills(_ ops: [PixelOp]) -> [PixelOp] {
    ops.filter {
      if case .fill = $0 { return true }
      return false
    }
  }

  private func shapes(_ ops: [PixelOp]) -> [(PixelPoint, ColorName)] {
    ops.compactMap {
      if case .shape(_, let at, let color) = $0 { return (at, color) }
      return nil
    }
  }

  // MARK: The places

  @Test func theFieldUnderTheListStandsAtThePlacesOfTheSkin() {
    let list = make(.list)
    #expect(list.box == PixelRect(130, 8, 92, 10))
    #expect(list.rect == PixelRect(129, 7, 94, 12))
    #expect(list.textAt == PixelPoint(132, 10))
    #expect(list.clearAt == PixelPoint(216, 10))
  }

  @Test func theFieldOfATaskWindowStandsAtThePlacesOfTheSkin() {
    let task = make(.task)
    #expect(task.box == PixelRect(11, 76, 253, 12))
    #expect(task.rect == PixelRect(10, 75, 255, 14))
    #expect(task.textAt == PixelPoint(15, 79))
    #expect(task.clearAt == PixelPoint(255, 79))
  }

  // MARK: Empty, with a prompt

  @Test func anEmptyFieldWithNoKeyboardDrawsItsPromptInCapitalLettersAndNothingElse() {
    let ops = make(.list).ops()
    // SEARCH: six letters in the dim color, from the first letter place; the origin is the
    // rectangle at 129, 7.
    let letters = shapes(ops)
    #expect(letters.count == 6)
    #expect(letters.first?.0 == PixelPoint(132 - 129, 10 - 7))
    #expect(letters.map(\.1) == Array(repeating: .displayTextDim, count: 6))
    #expect(letters.map(\.0.x) == (0..<6).map { 3 + 5 * $0 })
    #expect(fills(ops).isEmpty, "no edge, no caret and no control that clears")
  }

  @Test func theTextOfThePromptIsInCapitalLetters() {
    let lower = make(.list, prompt: "Search").ops()
    let upper = make(.list, prompt: "SEARCH").ops()
    #expect(lower == upper)
  }

  @Test func anEmptyFieldWithTheKeyboardHasALitEdgeACaretAndThePromptOnePixelLater() {
    let ops = make(.list, keyboard: true).ops()
    #expect(
      fills(ops) == [
        .fill(PixelRect(0, 0, 94, 1), .fieldEdgeFocus),
        .fill(PixelRect(0, 11, 94, 1), .fieldEdgeFocus),
        .fill(PixelRect(0, 0, 1, 12), .fieldEdgeFocus),
        .fill(PixelRect(93, 0, 1, 12), .fieldEdgeFocus),
        // The caret: 1 by 8 pixels at 131, 9, one pixel before the first letter and one over it.
        .fill(PixelRect(131 - 129, 9 - 7, 1, 8), .displayText),
      ])
    #expect(shapes(ops).first?.0 == PixelPoint(133 - 129, 10 - 7))
  }

  // MARK: With a text

  @Test func aFieldWithATextDrawsTheLettersAsTypedInTheColorOfTheDisplay() {
    let ops = make(.list, text: "sea").ops()
    // The last shape is the control that clears the text.
    let letters = shapes(ops).dropLast()
    #expect(letters.count == 3)
    #expect(letters.map(\.0.x) == [3, 8, 13])
    #expect(letters.map(\.1) == Array(repeating: .displayText, count: 3))
  }

  @Test func aFieldWithATextAndTheKeyboardHasTheCaretAfterTheLastLetterAndTheClearControl() throws {
    let art = make(.list, text: "sea", keyboard: true)
    // Three letters step 5: the caret is at 132 + 15 = 147, as the page draws it.
    #expect(art.caretX == 147)
    let ops = art.ops()
    #expect(ops.contains(.fill(PixelRect(147 - 129, 9 - 7, 1, 8), .displayText)))
    let clear = ops.last
    guard case .shape(_, let at, let color) = clear else {
      Issue.record("the last op is not the clear control")
      return
    }
    #expect(at == PixelPoint(216 - 129, 10 - 7))
    #expect(color == .displayText)
  }

  @Test func theControlThatClearsTheTextIsThereWhileTheFieldHasATextOnly() {
    #expect(make(.list).hasClear == false)
    #expect(make(.list, text: "a").hasClear == true)
    #expect(make(.list, keyboard: true).ops().last.map { !isShape($0) } == true)
    #expect(isShape(make(.list, text: "a").ops().last))
    #expect(make(.list, text: "a").clearRect == PixelRect(216, 10, 5, 5))
  }

  private func isShape(_ op: PixelOp?) -> Bool {
    if case .shape = op { return true }
    return false
  }

  // MARK: Letters that stay hidden (C7)

  @Test func aFieldThatHidesItsLettersGivesOneSquareForEachLetter() {
    for count in [1, 2, 5, 8, 16] {
      let art = make(.task, text: String(repeating: "a", count: count), hides: true)
      #expect(art.squares == count, "\(count) letters")
      let squares = fills(art.ops()).filter {
        if case .fill(let rect, .displayText) = $0 { return rect.width == 3 && rect.height == 3 }
        return false
      }
      #expect(squares.count == count, "\(count) letters")
    }
  }

  @Test func aHiddenLetterIsASquareOf3PixelsTwoPixelsLowerAtAStepOf5() {
    let ops = make(.task, text: "abcdefgh", hides: true, keyboard: true).ops()
    // The text starts at 15, 79 in the window and the field at 10, 75: a square starts at 5 + 5 i
    // and at 79 + 2 - 75.
    for index in 0..<8 {
      #expect(ops.contains(.fill(PixelRect(5 + 5 * index, 6, 3, 3), .displayText)), "\(index)")
    }
    #expect(shapes(ops).filter { $0.1 == .displayText }.count == 1, "only the control is a shape")
  }

  @Test func theCaretOfAFieldThatHidesItsLettersIsAfterTheLastSquare() {
    #expect(make(.task, text: "abcdefgh", hides: true, keyboard: true).caretX == 15 + 8 * 5)
  }

  @Test func aFieldThatHidesItsLettersDrawsNoLetter() {
    let ops = make(.task, text: "secret", hides: true).ops()
    // The one shape is the control that clears the text.
    #expect(shapes(ops).count == 1)
  }

  // MARK: The edge of the field of a task window

  @Test func theFieldOfATaskWindowWithTheKeyboardHasALitLineAroundItsBlackBox() {
    let ops = make(.task, keyboard: true).ops()
    #expect(ops.first == .fill(PixelRect(0, 0, 255, 14), .fieldEdgeFocus))
    #expect(ops[1] == .fill(PixelRect(1, 1, 253, 12), .displayBack))
  }

  @Test func theFieldOfATaskWindowWithNoKeyboardIsASunkenBox() {
    let ops = make(.task).ops()
    #expect(
      Array(ops.prefix(5)) == [
        .fill(PixelRect(1, 1, 253, 12), .displayBack),
        .fill(PixelRect(0, 0, 254, 1), .displayEdgeDark),
        .fill(PixelRect(0, 1, 1, 13), .displayEdgeDark),
        .fill(PixelRect(254, 1, 1, 12), .displayEdgeLight),
        .fill(PixelRect(1, 13, 254, 1), .displayEdgeLight),
      ])
  }

  @Test func aFieldOfATaskWindowHasNoCaretWithNoKeyboard() {
    let ops = make(.task, text: "12345").ops()
    #expect(!ops.contains(.fill(PixelRect(40 - 10, 78 - 75, 1, 8), .displayText)))
    let withKeyboard = make(.task, text: "12345", keyboard: true).ops()
    #expect(withKeyboard.contains(.fill(PixelRect(40 - 10, 78 - 75, 1, 8), .displayText)))
  }

  // MARK: A text longer than the room

  @Test func aLongTextShowsItsEndSoTheCaretStaysInTheField() {
    let text = String(repeating: "a", count: 10) + "0123456789abcdef"
    let art = make(.list, text: text, keyboard: true)
    // The room is from 132 to the control at 216: 84 pixels, 16 letters of a step of 5.
    #expect(art.room == 84)
    #expect(art.shownText == "0123456789abcdef")
    #expect(art.caretX <= 216)
    #expect(shapes(art.ops()).count == 16 + 1, "16 letters and the control")
  }

  @Test func aTextThatFitsShowsAllOfIt() {
    #expect(make(.list, text: "sea").shownText == "sea")
    #expect(make(.task, text: String(repeating: "a", count: 47)).shownText.count == 47)
  }

  @Test func aFieldThatHidesItsLettersShowsTheSquaresThatFit() {
    let art = make(.list, text: String(repeating: "a", count: 30), hides: true)
    #expect(art.squares == 16)
  }

  @Test func theCaretNeverStandsOnTheControlThatClearsTheText() {
    for style in [KitTextField.Style.list, .task] {
      for hides in [false, true] {
        for count in [1, 15, 16, 17, 30, 47, 48, 49, 60, 100] {
          let art = make(
            style, text: String(repeating: "a", count: count), hides: hides, keyboard: true)
          #expect(art.caretX < art.clearAt.x, "\(style) hides \(hides) \(count) letters")
        }
      }
    }
  }

  @Test func aFullTaskFieldThatHidesItsLettersHas47SquaresAndTheCaretBeforeTheCross() {
    let art = make(.task, text: String(repeating: "a", count: 60), hides: true, keyboard: true)
    // The room is 240 pixels, from 15 to the control at 255. 48 squares would end the caret on it.
    #expect(art.squares == 47)
    #expect(art.caretX == 15 + 47 * 5)
    #expect(art.caretX < 255)
  }

  @Test func aFullTaskFieldWithLettersEndsTheTextAndTheCaretBeforeTheCross() {
    let art = make(.task, text: String(repeating: "a", count: 60), keyboard: true)
    // 47 letters step 5: the caret stands at 15 + 235 = 250, 5 pixels before the control.
    #expect(art.shownText.count == 47)
    #expect(art.caretX == 250)
  }

  // MARK: The skin

  @Test func aSkinWithTheSystemFontGetsThePlainFieldOfIOS() {
    #expect(make(skin: PlainSkin()).hasLook == false)
    #expect(make().hasLook == true)
  }

  @Test func theFieldNamesTheKeyboardThatItNeeds() {
    let numbers = KitTextField(
      .task, text: .constant(""), prompt: "Code", label: "Code", clearLabel: "Clear",
      keyboard: .numberPad)
    #expect(numbers.keyboard == .numberPad)
    let link = KitTextField(
      .task, text: .constant(""), prompt: "Link", label: "Link", clearLabel: "Clear",
      keyboard: .URL)
    #expect(link.keyboard == .URL)
    let plain = KitTextField(
      .list, text: .constant(""), prompt: "Search", label: "Search", clearLabel: "Clear")
    #expect(plain.keyboard == .default)
  }
}
