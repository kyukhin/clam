import Foundation
import UIKit

@testable import SkinRetro

/// The picture of the asset catalog of the skin, as the skin loads it.
enum AssetPixels {
  /// The image named `name`, and its pixels. The image has the scale 1, so a pixel of the file is a
  /// point of the image.
  static func load(_ name: String) throws -> Pixels {
    guard let image = RetroAssets.bitmap(named: name),
      let cgImage = image.cgImage
    else { throw Pixels.ReadError(description: "the catalog has no picture \(name)") }
    guard image.scale == 1, Int(image.size.width) == cgImage.width,
      Int(image.size.height) == cgImage.height
    else { throw Pixels.ReadError(description: "\(name): a point of the image is not a pixel") }
    return try Pixels.fromImage(cgImage)
  }
}
