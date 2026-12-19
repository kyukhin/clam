/// The names of the numbers of `docs/design/skin.md`, sections "Numbers" and "Places" (the rows of
/// one number), in camel case, but `pixel`. The list is closed. `standard` is the value of `skin.md`:
/// a skin has it when it gives no other. `pixel` is a rule, not a number of a skin: the environment
/// value `pixel` has it (`PixelRule`).
public enum NumberName: SkinName {
  case tapMin
  case windowWidth
  case windowHeight
  case listTopHeight
  case listBottomHeight
  case rowHeight
  case rowLines
  case rowTextLeft
  case rowTextRight
  case rowGap
  case rowNumberGap
  case rowTitleTop
  case rowSecondTop
  case rowSingleTop
  case rowProgressTop
  case lineStep
  case lineLetters
  case fieldLetters
  case digitStep
  case colonStep
  case digitNarrowStep
  case colonNarrowStep
  case spectrumBars
  case spectrumStep
  case lampSize
  case lampGap
  case busyStep
  case progressLamps
  case progressLampWidth
  case progressLampHeight
  case progressLampStep
  case messagePaddingSide
  case messagePaddingTop
  case messageLine
  case messageGap
  case buttonHeight
  case buttonPaddingSide
  case pressShift
  case confirmWidth
  case confirmHeight
  case confirmLine
  case confirmButtonWidth
  case levelTravel
  case sliderTravel
  case scrollRate
  case scrollPause
  case taskHeight
  case taskTopHeight
  case taskBottomHeight

  /// The value of `skin.md`.
  public var standard: Quantity {
    switch self {
    case .tapMin: .points(44)
    case .windowWidth: .pixels(275)
    case .windowHeight: .pixels(116)
    case .listTopHeight: .pixels(20)
    case .listBottomHeight: .pixels(38)
    case .rowHeight: .pixels(33)
    case .rowLines: .count(2)
    case .rowTextLeft: .pixels(2)
    case .rowTextRight: .pixels(3)
    case .rowGap: .pixels(6)
    case .rowNumberGap: .pixels(3)
    case .rowTitleTop: .pixels(5)
    case .rowSecondTop: .pixels(18)
    case .rowSingleTop: .pixels(12)
    case .rowProgressTop: .pixels(20)
    case .lineStep: .pixels(5)
    case .lineLetters: .count(31)
    case .fieldLetters: .count(18)
    case .digitStep: .pixels(12)
    case .colonStep: .pixels(6)
    case .digitNarrowStep: .pixels(9)
    case .colonNarrowStep: .pixels(5)
    case .spectrumBars: .count(19)
    case .spectrumStep: .pixels(4)
    case .lampSize: .pixels(3)
    case .lampGap: .pixels(2)
    case .busyStep: .seconds(0.4)
    case .progressLamps: .count(10)
    case .progressLampWidth: .pixels(3)
    case .progressLampHeight: .pixels(5)
    case .progressLampStep: .pixels(4)
    case .messagePaddingSide: .pixels(5)
    case .messagePaddingTop: .pixels(6)
    case .messageLine: .pixels(13)
    case .messageGap: .pixels(5)
    case .buttonHeight: .pixels(17)
    case .buttonPaddingSide: .pixels(6)
    case .pressShift: .pixels(1)
    case .confirmWidth: .pixels(220)
    case .confirmHeight: .pixels(78)
    case .confirmLine: .pixels(11)
    case .confirmButtonWidth: .pixels(96)
    case .levelTravel: .pixels(50)
    case .sliderTravel: .pixels(218)
    case .scrollRate: .perSecond(4)
    case .scrollPause: .seconds(2)
    case .taskHeight: .pixels(138)
    case .taskTopHeight: .pixels(22)
    case .taskBottomHeight: .pixels(10)
    }
  }
}
