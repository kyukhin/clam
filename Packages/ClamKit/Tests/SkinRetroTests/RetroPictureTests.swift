import DesignSystem
import Foundation
import Testing
import UIKit

@testable import SkinRetro

/// Each picture loads with the count of pixels of `docs/design/skin.md`, and it has the pixels of
/// its SVG file (spec E-05, C4). No file comes from outside: the catalog has the pictures and the
/// four sheets of letters, and nothing else.
@Suite struct RetroPictureTests {
  private let document: SkinDocument
  private let skin = RetroSkin()

  init() throws {
    document = try SkinDocument.load()
  }

  /// The names of the pictures of the document, but the equalizer window, which a later release
  /// adds.
  private var documentNames: [String] {
    document.pictures.map(\.name).filter { $0 != "window-equalizer" }
  }

  private func pixelCount(_ text: String) throws -> (width: Int, height: Int) {
    let parts = text.split(separator: " by ")
    return (try #require(Int(parts[0])), try #require(Int(parts[1])))
  }

  @Test func theContractHasTheNamesOfTheDocument() {
    #expect(documentNames.count == 51)
    #expect(Set(PictureName.allCases.map(\.skinName)) == Set(documentNames))
  }

  @Test func eachPictureLoadsWithTheCountOfPixelsOfTheDocument() throws {
    for row in document.pictures where row.name != "window-equalizer" {
      let expected = try pixelCount(row.value)
      let pixels = try AssetPixels.load(row.name)
      #expect(pixels.width == expected.width, "\(row.name) width")
      #expect(pixels.height == expected.height, "\(row.name) height")
    }
  }

  @Test func eachPictureHasTheCountOfPixelsOfTheContract() throws {
    for name in PictureName.allCases {
      let pixels = try AssetPixels.load(name.skinName)
      #expect(pixels.width == name.pixelSize.width, "\(name.skinName) width")
      #expect(pixels.height == name.pixelSize.height, "\(name.skinName) height")
    }
  }

  @Test func eachPictureHasThePixelsOfItsSVGFile() throws {
    for name in documentNames {
      let drawn = try Pixels.fromSVG(named: name)
      let loaded = try AssetPixels.load(name)
      #expect(drawn.width == loaded.width && drawn.height == loaded.height, "\(name) size")
      #expect(drawn.firstDifference(from: loaded) == nil, "\(name) pixels")
      #expect(drawn.paintedCount > 0, "\(name) paints nothing")
    }
  }

  @Test func aWindowIsOpaqueAndAPictureOverAWindowHasNoBack() throws {
    for name in documentNames where name.hasPrefix("window-") {
      let pixels = try AssetPixels.load(name)
      #expect(pixels.paintedCount == pixels.width * pixels.height, "\(name)")
    }
    let colon = try AssetPixels.load("digit-colon")
    #expect(colon.paintedCount < colon.width * colon.height)
  }

  @Test func theSkinGivesEachPicture() {
    for name in PictureName.allCases {
      #expect(skin.picture(name) != nil, "\(name.skinName)")
    }
  }

  @Test func theCatalogHasADataSetForEachPictureAndEachSheetAndNoOther() throws {
    let folders = Repository.files(below: "Packages/ClamKit/Sources/SkinRetro/Resources")
      .compactMap { path -> String? in
        let parts = path.split(separator: "/")
        return parts.count == 8 ? String(parts[6]) : nil
      }
    let dataSets = Set(folders)
    let expected = Set(
      (documentNames + AlphabetName.allCases.map { RetroAssets.sheetName(of: $0) })
        .map { "\($0).dataset" })
    #expect(dataSets == expected)
    #expect(!dataSets.contains("window-equalizer.dataset"))
    let files = Repository.files(below: "Packages/ClamKit/Sources/SkinRetro/Resources")
    let pngFiles = files.filter { $0.hasSuffix(".png") }
    #expect(pngFiles.count == expected.count)
    for path in files {
      #expect(
        path.hasSuffix(".png") || path.hasSuffix("/Contents.json"), "an unexpected file: \(path)")
    }
  }

  @Test func theDataSetOfAPictureHasOnePNGOfItsName() {
    for name in documentNames {
      let files = Repository.files(
        below: "Packages/ClamKit/Sources/SkinRetro/Resources/Assets.xcassets/\(name).dataset")
      #expect(
        files.map { String($0.split(separator: "/").last ?? "") }.sorted()
          == ["Contents.json", "\(name).png"], "\(name)")
    }
  }
}
