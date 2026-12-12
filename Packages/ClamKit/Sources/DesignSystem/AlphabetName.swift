/// The names of the alphabets of `docs/design/skin.md`, section "Alphabets", in camel case. The
/// list is closed. `letterRows` is the count of rows of a letter, with the rows under the line.
public enum AlphabetName: SkinName {
  case fontDisplay
  case fontList
  case fontTitle
  case fontButton

  public var letterRows: Int {
    switch self {
    case .fontDisplay: 7
    case .fontList: 9
    case .fontTitle: 7
    case .fontButton: 5
    }
  }
}
