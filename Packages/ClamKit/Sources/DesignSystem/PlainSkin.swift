import SwiftUI

/// The plain skin: system colors, the system font in place of each alphabet, and no picture. It
/// is the value of the environment when nobody sets a skin, and what `DesignSystem` offers to tests
/// and previews (ADR-0006). A piece without a picture draws a plain box and its label as a text.
///
/// The colors adapt to the light and the dark setting of iOS, and the skin asks for the light look
/// of what iOS draws.
public struct PlainSkin: Skin {
  public init() {}

  public var appearance: SkinAppearance { .light }

  public func color(_ name: ColorName) -> Color {
    switch name {
    case .screenBack, .displayBack, .scrim:
      Color(uiColor: .systemBackground)
    case .frameFace, .confirmFace:
      Color(uiColor: .secondarySystemBackground)
    case .frameLight, .frameDark, .displayEdgeLight, .displayEdgeDark, .buttonEdge, .buttonLight,
      .buttonShade, .buttonDark, .buttonCorner, .buttonCornerDark, .dangerEdge, .dangerLight,
      .dangerShade, .dangerDark, .confirmEdgeLight, .confirmEdgeDark:
      Color(uiColor: .opaqueSeparator)
    case .displayText, .displayTextMarked, .timeText, .timeColon, .sign, .buttonText,
      .confirmTitle:
      Color(uiColor: .label)
    case .displayTextDim, .timeTextDim, .confirmText, .spectrumPeak:
      Color(uiColor: .secondaryLabel)
    case .buttonTextDisabled:
      Color(uiColor: .tertiaryLabel)
    case .displayTextWarn:
      Color(uiColor: .systemOrange)
    case .rowBar, .fieldEdgeFocus:
      Color.accentColor
    case .lampPlayOn, .lampOn:
      Color(uiColor: .systemGreen)
    case .lampBusyOn, .dangerFace:
      Color(uiColor: .systemRed)
    case .lampPlayOff, .lampBusyOff, .lampOff:
      Color(uiColor: .quaternarySystemFill)
    case .buttonFace, .listButtonFace:
      Color(uiColor: .secondarySystemFill)
    case .buttonFacePressed:
      Color(uiColor: .systemFill)
    case .dangerText:
      Color(uiColor: .systemBackground)
    }
  }

  public func picture(_ name: PictureName) -> Image? { nil }

  public func alphabet(_ name: AlphabetName) -> Alphabet {
    switch name {
    case .fontDisplay, .fontList, .fontTitle, .fontButton: .system(.body)
    }
  }
}
