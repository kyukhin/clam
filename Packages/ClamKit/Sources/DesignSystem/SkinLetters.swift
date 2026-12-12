/// The 230 letters that `fontDisplay`, `fontList` and `fontTitle` have (spec E-05, "The letters"),
/// as code points: Basic Latin, Russian and Greek, each in ascending order. Only code points are here,
/// so no file holds a Russian or a Greek letter.
public enum SkinLetters {
  public static let basicLatin: [Unicode.Scalar] = scalars([0x20...0x7E])

  public static let russian: [Unicode.Scalar] = scalars([
    0x401...0x401, 0x410...0x44F, 0x451...0x451,
  ])

  public static let greek: [Unicode.Scalar] = scalars([
    0x386...0x386, 0x388...0x38A, 0x38C...0x38C, 0x38E...0x3A1, 0x3A3...0x3CE,
  ])

  /// All 230, in the order of the sheets.
  public static let all: [Unicode.Scalar] = basicLatin + russian + greek

  private static func scalars(_ ranges: [ClosedRange<UInt32>]) -> [Unicode.Scalar] {
    ranges.flatMap { $0 }.compactMap(Unicode.Scalar.init)
  }
}
