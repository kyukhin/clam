import SwiftUI

/// The silhouette of a picture of a skin in one color: each painted pixel of the picture, as runs,
/// with the top left of the picture at `at`. A picture of one color gets its color from the kit
/// (`docs/design/skin.md`, "Pictures"), and a disabled button draws the pixels of its picture in
/// one color. Empty when the skin has no such picture.
@MainActor
func flatOps(_ name: PictureName, in skin: any Skin, at: PixelPoint, color: ColorName) -> [PixelOp]
{
  guard let image = skin.picture(name), let map = PixelMap(image) else { return [] }
  var runs: [PixelRun] = []
  for row in 0..<map.height {
    var column = 0
    while column < map.width {
      guard map.isOpaque(x: column, y: row) else {
        column += 1
        continue
      }
      let start = column
      while column < map.width, map.isOpaque(x: column, y: row) { column += 1 }
      runs.append(PixelRun(row: row, column: start, length: column - start))
    }
  }
  return [.shape(LetterShape(width: map.width, rows: map.height, runs: runs), at: at, color)]
}
