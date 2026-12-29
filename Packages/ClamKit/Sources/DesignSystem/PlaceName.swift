/// The names of the places of `docs/design/skin.md`, section "Places", in camel case. The list is
/// closed. `standard` is the value of `skin.md`: a skin has it when it gives no other.
///
/// Each place gives its numbers in the order of `skin.md`: a start, a top, a width and a height.
/// Two places differ. `listRows` has three numbers: its start, its top and its width. `listBar` has
/// two: its start and its width. The top of `listConfirm` is negative: it is counted up from the top
/// of `window-list-bottom`.
public enum PlaceName: SkinName {
  case mainLampPlay
  case mainLampBusy
  case mainSign
  case mainTime
  case mainSpectrum
  case mainLine
  case mainNumber1
  case mainNumber2
  case mainWordMono
  case mainWordStereo
  case mainVolume
  case mainBalance
  case mainSlider
  case mainButtons
  case mainButtonPicture
  case listRows
  case listBar
  case listThumb
  case listButtons
  case listButtonText
  case listButtonBack
  case listField
  case listFieldText
  case listFieldClear
  case listFieldEdge
  case listTime
  case listConfirm
  case listTapButton1
  case listTapButton2
  case listTapButton3
  case listTapField
  case listTapClear
  case taskClose
  case taskPanel
  case taskLine
  case taskBusy
  case taskField
  case taskFieldText
  case taskFieldClear
  case taskButtons
  case aboutRow
  case aboutAccount
  case aboutButtons
  case aboutConfirm

  /// The value of `skin.md`.
  public var standard: Place {
    switch self {
    case .mainLampPlay: Place(24, 28, 3, 3)
    case .mainLampBusy: Place(24, 34, 3, 3)
    case .mainSign: Place(30, 28)
    case .mainTime: Place(99, 26)
    case .mainSpectrum: Place(24, 43, 75, 16)
    case .mainLine: Place(111, 27)
    case .mainNumber1: Place(111, 43)
    case .mainNumber2: Place(156, 43)
    case .mainWordMono: Place(217, 41)
    case .mainWordStereo: Place(241, 41)
    case .mainVolume: Place(107, 58)
    case .mainBalance: Place(177, 58)
    case .mainSlider: Place(17, 72)
    case .mainButtons: Place(16, 88, 22, 17)
    case .mainButtonPicture: Place(6, 4)
    case .listRows: Place(11, 20, 245)
    case .listBar: Place(12, 244)
    case .listThumb: Place(260, 20)
    case .listButtons: Place(14, 8, 22, 18)
    case .listButtonText: Place(3, 6)
    case .listButtonBack: Place(2, 4, 17, 9)
    case .listField: Place(130, 8, 92, 10)
    case .listFieldText: Place(132, 10)
    case .listFieldClear: Place(216, 10)
    case .listFieldEdge: Place(129, 7, 94, 12)
    case .listTime: Place(198, 23)
    case .listConfirm: Place(27, -138)
    case .listTapButton1: Place(7, 0, 33, 33)
    case .listTapButton2: Place(40, 0, 33, 33)
    case .listTapButton3: Place(69, 0, 33, 33)
    case .listTapField: Place(130, 0, 92, 33)
    case .listTapClear: Place(202, 0, 33, 33)
    case .taskClose: Place(242, 0, 33, 33)
    case .taskPanel: Place(11, 24, 253, 46)
    case .taskLine: Place(16, 29)
    case .taskBusy: Place(16, 58)
    case .taskField: Place(11, 76, 253, 12)
    case .taskFieldText: Place(15, 79)
    case .taskFieldClear: Place(255, 79)
    case .taskButtons: Place(11, 107)
    case .aboutRow: Place(12, 111, 251, 33)
    case .aboutAccount: Place(16, 149)
    case .aboutButtons: Place(11, 176)
    case .aboutConfirm: Place(27, 89)
    }
  }
}
