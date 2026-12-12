import DesignSystem
import SwiftUI

/// Where the pictures are: the asset catalog `Resources/Assets.xcassets`. It holds one data set for
/// each name of `PictureName` and one for the sheet of each alphabet, named as the SVG file of
/// `docs/design/graphics/` is: the PNG file that `scripts/make-skin-retro.swift` made from it.
///
/// The files are data sets and not image sets, because the compiler of a catalog changes the color
/// of a pixel of an image set by one or two steps. A data set keeps the file as it is, and the
/// pixels of the image are the pixels of the SVG file.
enum RetroAssets {
  /// The resource bundle of the module, which holds the compiled catalog.
  static let bundle = Bundle.module

  static func imageName(of picture: PictureName) -> String {
    picture.skinName
  }

  static func sheetName(of alphabet: AlphabetName) -> String {
    switch alphabet {
    case .fontDisplay: "letters-display"
    case .fontList: "letters-list"
    case .fontTitle: "letters-title"
    case .fontButton: "letters-button"
    }
  }

  /// The image of the data set `name`, one pixel of the file for one pixel of the image, with the
  /// scale 1. Nil when the catalog has no such data set, or its data is not an image.
  static func bitmap(named name: String) -> UIImage? {
    NSDataAsset(name: name, bundle: bundle).flatMap { UIImage(data: $0.data, scale: 1) }
  }

  /// A picture as a SwiftUI image, made once. A name with no data set has none.
  static func picture(_ name: PictureName) -> Image? {
    pictures[name]
  }

  /// The sheet of an alphabet as a SwiftUI image, made once.
  static func sheet(of alphabet: AlphabetName) -> Image? {
    sheets[alphabet]
  }

  private static let pictures: [PictureName: Image] = {
    var made: [PictureName: Image] = [:]
    for name in PictureName.allCases {
      if let bitmap = bitmap(named: imageName(of: name)) { made[name] = Image(uiImage: bitmap) }
    }
    return made
  }()

  private static let sheets: [AlphabetName: Image] = {
    var made: [AlphabetName: Image] = [:]
    for name in AlphabetName.allCases {
      if let bitmap = bitmap(named: sheetName(of: name)) { made[name] = Image(uiImage: bitmap) }
    }
    return made
  }()
}
