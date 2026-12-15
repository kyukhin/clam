@testable import DesignSystem

extension TestSkin {
  /// A skin whose letters, Basic Latin, have the widths of the alphabet `font-list` of the retro
  /// skin, copied from its table so that a test can break a text into lines as the pages do, without
  /// importing a skin (ADR-0006). The letters of the other alphabets have the same widths.
  static let listWidths: TestSkin = {
    let widths = [
      3, 1, 3, 5, 5, 5, 5, 1, 2, 2, 5, 5, 2, 3, 1, 4, 5, 3, 5, 5, 5, 5, 5, 5,
      5, 5, 1, 2, 4, 4, 4, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 3, 4, 5, 4, 5, 5, 5,
      5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 2, 4, 2, 3, 4, 2, 4, 4, 4, 4, 4, 3, 4,
      4, 1, 2, 4, 1, 5, 4, 4, 4, 4, 3, 3, 3, 4, 5, 5, 4, 4, 4, 3, 1, 3, 5,
    ]
    var letters: [Unicode.Scalar: Int] = [:]
    for (index, width) in widths.enumerated() {
      if let scalar = Unicode.Scalar(0x20 + index) { letters[scalar] = width }
    }
    return TestSkin(letters: letters)
  }()

  /// A skin whose letters, Basic Latin, are all `width` pixels wide.
  static func uniform(width: Int) -> TestSkin {
    var letters: [Unicode.Scalar: Int] = [:]
    for code in 0x20...0x7E {
      if let scalar = Unicode.Scalar(code) { letters[scalar] = width }
    }
    return TestSkin(letters: letters)
  }
}
