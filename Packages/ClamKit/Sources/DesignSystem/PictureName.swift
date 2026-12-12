/// The names of the pictures of `docs/design/skin.md`, section "Pictures", in camel case, but for
/// `window-equalizer`, which a later release adds. The list is closed. `pixelSize` is the count of
/// pixels of the file: a skin gives each picture with that count.
public enum PictureName: SkinName {
  case windowMain
  case windowListTop
  case windowListBottom
  case windowSignInTop
  case windowAddBookTop
  case windowAboutTop
  case windowTaskBody
  case windowTaskBottom
  case spectrumBar
  case digit0
  case digit1
  case digit2
  case digit3
  case digit4
  case digit5
  case digit6
  case digit7
  case digit8
  case digit9
  case digitColon
  case digitMinus
  case digitNarrow0
  case digitNarrow1
  case digitNarrow2
  case digitNarrow3
  case digitNarrow4
  case digitNarrow5
  case digitNarrow6
  case digitNarrow7
  case digitNarrow8
  case digitNarrow9
  case digitNarrowColon
  case digitNarrowMinus
  case signPlay
  case signPause
  case iconClear
  case iconPrevious
  case iconPlay
  case iconPause
  case iconNext
  case thumbLevel
  case thumbLevelHeld
  case thumbLevelDisabled
  case thumbSlider
  case thumbSliderHeld
  case thumbSliderDisabled
  case thumbList
  case wordMonoOn
  case wordMonoOff
  case wordStereoOn
  case wordStereoOff

  /// The width and the height of the file, in pixels of the look.
  public var pixelSize: PixelSize {
    switch self {
    case .windowMain: PixelSize(width: 275, height: 116)
    case .windowListTop: PixelSize(width: 275, height: 20)
    case .windowListBottom: PixelSize(width: 275, height: 38)
    case .windowSignInTop: PixelSize(width: 275, height: 22)
    case .windowAddBookTop: PixelSize(width: 275, height: 22)
    case .windowAboutTop: PixelSize(width: 275, height: 22)
    case .windowTaskBody: PixelSize(width: 275, height: 1)
    case .windowTaskBottom: PixelSize(width: 275, height: 10)
    case .spectrumBar: PixelSize(width: 3, height: 16)
    case .digit0: PixelSize(width: 9, height: 13)
    case .digit1: PixelSize(width: 9, height: 13)
    case .digit2: PixelSize(width: 9, height: 13)
    case .digit3: PixelSize(width: 9, height: 13)
    case .digit4: PixelSize(width: 9, height: 13)
    case .digit5: PixelSize(width: 9, height: 13)
    case .digit6: PixelSize(width: 9, height: 13)
    case .digit7: PixelSize(width: 9, height: 13)
    case .digit8: PixelSize(width: 9, height: 13)
    case .digit9: PixelSize(width: 9, height: 13)
    case .digitColon: PixelSize(width: 3, height: 13)
    case .digitMinus: PixelSize(width: 9, height: 13)
    case .digitNarrow0: PixelSize(width: 7, height: 13)
    case .digitNarrow1: PixelSize(width: 7, height: 13)
    case .digitNarrow2: PixelSize(width: 7, height: 13)
    case .digitNarrow3: PixelSize(width: 7, height: 13)
    case .digitNarrow4: PixelSize(width: 7, height: 13)
    case .digitNarrow5: PixelSize(width: 7, height: 13)
    case .digitNarrow6: PixelSize(width: 7, height: 13)
    case .digitNarrow7: PixelSize(width: 7, height: 13)
    case .digitNarrow8: PixelSize(width: 7, height: 13)
    case .digitNarrow9: PixelSize(width: 7, height: 13)
    case .digitNarrowColon: PixelSize(width: 2, height: 13)
    case .digitNarrowMinus: PixelSize(width: 7, height: 13)
    case .signPlay: PixelSize(width: 5, height: 9)
    case .signPause: PixelSize(width: 5, height: 9)
    case .iconClear: PixelSize(width: 5, height: 5)
    case .iconPrevious: PixelSize(width: 12, height: 10)
    case .iconPlay: PixelSize(width: 11, height: 10)
    case .iconPause: PixelSize(width: 11, height: 10)
    case .iconNext: PixelSize(width: 11, height: 10)
    case .thumbLevel: PixelSize(width: 14, height: 11)
    case .thumbLevelHeld: PixelSize(width: 14, height: 11)
    case .thumbLevelDisabled: PixelSize(width: 14, height: 11)
    case .thumbSlider: PixelSize(width: 28, height: 10)
    case .thumbSliderHeld: PixelSize(width: 28, height: 10)
    case .thumbSliderDisabled: PixelSize(width: 28, height: 10)
    case .thumbList: PixelSize(width: 8, height: 18)
    case .wordMonoOn: PixelSize(width: 24, height: 12)
    case .wordMonoOff: PixelSize(width: 24, height: 12)
    case .wordStereoOn: PixelSize(width: 27, height: 12)
    case .wordStereoOff: PixelSize(width: 27, height: 12)
    }
  }
}
