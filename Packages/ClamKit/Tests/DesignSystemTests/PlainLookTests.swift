import SwiftUI
import Testing
import UIKit

@testable import DesignSystem

/// The areas of ticket #178 change what answers a tap and nothing else, so a skin with no pictures
/// draws a button and a text field where and how big it drew them before (spec E-07, "The kit").
/// The expected frames below are the ones of the code before the areas: `tap-min` around the middle
/// of the picture of a button, and a box of the field with its control at the end.
@MainActor
@Suite struct PlainLookTests {
  private let skin = PlainSkin()
  /// Room around a view in a render, in points, for what stands left of or above its picture.
  private let margin: CGFloat = 80

  private func environment<Content: View>(_ content: Content, _ phone: Phone) -> some View {
    content
      .environment(\.skin, PlainSkin())
      .environment(\.pixel, phone.pixel)
      .environment(\.displayScale, phone.scale)
  }

  /// The rectangle in points, from the top left corner of the render, that holds each pixel with
  /// some color.
  private func box(of view: some View, _ phone: Phone) throws -> CGRect {
    let side = 400.0
    let renderer = ImageRenderer(
      content: environment(view, phone).frame(width: side, height: side, alignment: .topLeading))
    renderer.scale = phone.scale
    let image = try #require(renderer.cgImage)
    var bytes = [UInt8](repeating: 0, count: image.width * image.height * 4)
    let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
    try bytes.withUnsafeMutableBytes { buffer in
      let context = try #require(
        CGContext(
          data: buffer.baseAddress, width: image.width, height: image.height, bitsPerComponent: 8,
          bytesPerRow: image.width * 4, space: space,
          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
      context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    }
    var left = image.width
    var top = image.height
    var right = -1
    var bottom = -1
    for y in 0..<image.height {
      for x in 0..<image.width where bytes[(y * image.width + x) * 4 + 3] > 0 {
        left = min(left, x)
        right = max(right, x)
        top = min(top, y)
        bottom = max(bottom, y)
      }
    }
    try #require(right >= 0, "nothing is drawn")
    let scale = phone.scale
    return CGRect(
      x: Double(left) / scale, y: Double(top) / scale,
      width: Double(right + 1 - left) / scale, height: Double(bottom + 1 - top) / scale)
  }

  // MARK: The button

  private let faces: [KitButton.Face] = [
    .text("Try again", removes: false, width: .fitsText),
    .text("Remove", removes: true, width: .confirm),
    .listOriginal(index: 0, text: "add"), .listOriginal(index: 1, text: "REm"),
    .listOriginal(index: 2, text: "RE"), .listNew(index: 0, text: "BAR"),
    .taskAction("Cancel", end: .leaving, top: 10),
  ]

  /// The frame of the plain box of a button before the areas, from the top left corner of its
  /// parent: `tap-min` around the middle of its picture, or the picture when that is bigger.
  private func oldFrame(_ face: KitButton.Face, _ phone: Phone) -> CGRect {
    let art = ButtonArt(face, skin: skin)
    let origin = art.origin ?? PixelPoint(0, 0)
    let size = phone.grid.placed(at: origin).size(width: art.rect.width, height: art.rect.height)
    let tap = PixelRule.tapMinPoints(pixel: phone.pixel, in: skin)
    let width = max(size.width, tap)
    let height = max(size.height, tap)
    let corner = art.origin.map { phone.grid.point($0) } ?? .zero
    return CGRect(
      x: corner.x + (size.width - width) / 2, y: corner.y + (size.height - height) / 2,
      width: width, height: height)
  }

  @Test(arguments: Phone.all)
  func aPlainButtonKeepsTheSizeAndThePlaceItHadBeforeTheAreas(phone: Phone) throws {
    for face in faces {
      let found = try box(
        of: KitButton(face, label: "Label").padding(margin), phone
      ).offsetBy(dx: -margin, dy: -margin)
      let expected = oldFrame(face, phone)
      // A screen pixel is the tolerance: the edge of a drawn box lands on one.
      let tolerance = 1 / phone.scale
      #expect(abs(found.minX - expected.minX) <= tolerance, "\(face) \(phone): \(found)")
      #expect(abs(found.minY - expected.minY) <= tolerance, "\(face) \(phone): \(found)")
      #expect(abs(found.width - expected.width) <= tolerance, "\(face) \(phone): \(found)")
      #expect(abs(found.height - expected.height) <= tolerance, "\(face) \(phone): \(found)")
    }
  }

  // MARK: The field

  /// The rectangle of the box of the field and the size of the control that clears the text, in
  /// points from the top left corner of the picture, as the code before the areas had them.
  private func oldField(_ style: KitTextField.Style, _ phone: Phone, text: String)
    -> (input: CGRect, clear: CGRect?, origin: CGPoint)
  {
    let art = FieldArt(
      style, skin: skin, text: text, prompt: "Search", hidesLetters: false, hasKeyboard: false)
    let origin = phone.grid.point(PixelPoint(art.rect.x, art.rect.y))
    let box = phone.grid.rect(art.box).offsetBy(dx: -origin.x, dy: -origin.y)
    let tap = PixelRule.tapMinPoints(pixel: phone.pixel, in: skin)
    let height = max(box.height, tap)
    let top = box.midY - height / 2
    if art.hasClear {
      return (
        CGRect(x: box.minX, y: top, width: box.width - 4 - tap, height: height),
        CGRect(x: box.maxX - tap, y: box.midY - tap / 2, width: tap, height: tap), origin
      )
    }
    return (CGRect(x: box.minX, y: top, width: box.width, height: height), nil, origin)
  }

  @Test(arguments: Phone.all, ["", "sea"])
  func aPlainFieldDrawsItsTextWhereItDidBeforeTheAreas(phone: Phone, text: String) {
    let art = FieldArt(
      .list, skin: skin, text: text, prompt: "Search", hidesLetters: false, hasKeyboard: false)
    let area = FieldArea(art: art, grid: phone.grid, pixel: phone.pixel, skin: skin)
    let old = oldField(.list, phone, text: text)
    // The field of UIKit has the size of the area, and the insets move its text.
    let field = EndOnlyTextField(frame: CGRect(origin: .zero, size: area.input.size))
    field.textInsets = area.plainInsets
    let drawn = field.textRect(forBounds: field.bounds).offsetBy(
      dx: area.input.minX, dy: area.input.minY)
    // UIKit moves each edge of the rectangle to a screen pixel of the screen that runs the test, so
    // an edge is one pixel of that screen off, on top of the one pixel of the phone that is tested.
    // The bug that the insets cure is 3.5 pixels of the look, 4.8 points at least.
    let snap = 1 / UIGraphicsImageRendererFormat.preferred().scale
    let tolerance = 1 / phone.scale + snap
    #expect(abs(drawn.minX - old.input.minX) <= tolerance, "\(phone): \(drawn)")
    #expect(abs(drawn.minY - old.input.minY) <= tolerance, "\(phone): \(drawn)")
    // A size has two edges.
    #expect(abs(drawn.width - old.input.width) <= 2 * tolerance, "\(phone): \(drawn)")
    #expect(abs(drawn.height - old.input.height) <= 2 * tolerance, "\(phone): \(drawn)")
    // The text is in the middle of the rectangle that it had.
    #expect(
      abs(field.editingRect(forBounds: field.bounds).midY + area.input.minY - old.input.midY)
        <= tolerance, "\(phone)")
  }

  @Test(arguments: Phone.all)
  func theGlyphOfAPlainControlThatClearsStandsWhereItDidBeforeTheAreas(phone: Phone) {
    let art = FieldArt(
      .list, skin: skin, text: "sea", prompt: "Search", hidesLetters: false, hasKeyboard: false)
    let area = FieldArea(art: art, grid: phone.grid, pixel: phone.pixel, skin: skin)
    let old = oldField(.list, phone, text: "sea")
    let tolerance = 1 / phone.scale
    #expect(abs(area.plainClear.minX - (old.clear?.minX ?? -1)) <= tolerance, "\(phone)")
    #expect(abs(area.plainClear.minY - (old.clear?.minY ?? -1)) <= tolerance, "\(phone)")
    #expect(abs(area.plainClear.width - (old.clear?.width ?? -1)) <= tolerance, "\(phone)")
    #expect(abs(area.plainClear.height - (old.clear?.height ?? -1)) <= tolerance, "\(phone)")
  }
}
