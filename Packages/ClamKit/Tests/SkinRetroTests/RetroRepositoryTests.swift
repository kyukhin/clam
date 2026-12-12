import Foundation
import Testing

/// The repository has no font file, and no file of `App/` or `Packages/` has the name of the
/// program that the look follows, in its name or in a text for the user (spec E-05, C4).
@Suite struct RetroRepositoryTests {
  private let forbiddenName = "win" + "amp"

  @Test func theRepositoryHasNoFontFile() {
    let extensions = ["ttf", "otf", "woff", "woff2", "ttc", "pfb"]
    var scanned = 0
    for folder in ["App", "Packages", "docs", "scripts", "Config", "UITests", "Tools"] {
      for path in Repository.files(below: folder) {
        let ending = path.split(separator: ".").last.map { $0.lowercased() } ?? ""
        #expect(!extensions.contains(ending), "a font file: \(path)")
        scanned += 1
      }
    }
    #expect(scanned > 200)
  }

  @Test func noFileOfAppOrPackagesHasTheNameInItsNameOrInATextForTheUser() throws {
    var checked = 0
    for folder in ["App", "Packages"] {
      for path in Repository.files(below: folder) {
        #expect(!path.lowercased().contains(forbiddenName), "the name of \(path)")
        let ending = path.split(separator: ".").last.map { $0.lowercased() } ?? ""
        guard
          ["swift", "xcstrings", "strings", "plist", "json", "md", "txt", "xcconfig"].contains(
            ending)
        else { continue }
        let text = try String(contentsOf: Repository.url(path), encoding: .utf8)
        #expect(!text.lowercased().contains(forbiddenName), "the text of \(path)")
        checked += 1
      }
    }
    #expect(checked > 20)
  }
}
