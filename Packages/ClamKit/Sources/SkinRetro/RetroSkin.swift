import DesignSystem
import SwiftUI

/// The retro skin: the look of `docs/design/skin.md`, the study that kyukhin approved on
/// 2026-12-11. It gives each color, each picture and each alphabet of that file. The numbers and
/// the places are the standard ones of `DesignSystem`: this skin gives no other.
///
/// The colors are flat values of one set, in the sRGB color space: they do not follow the light or
/// the dark setting of iOS, and the skin asks for the dark look of what iOS draws. The pictures
/// are the asset catalog of this module, one pixel of an SVG file of `docs/design/graphics/` for
/// one pixel of its image. The `switch` of each kind of value has no `default`, so a name that
/// `DesignSystem` adds does not compile until this skin answers it.
public struct RetroSkin: Skin {
  public init() {}

  public var appearance: SkinAppearance { .dark }

  public func color(_ name: ColorName) -> Color {
    switch name {
    case .screenBack: Color(hex: 0x000000)
    case .frameFace: Color(hex: 0x292940)
    case .frameLight: Color(hex: 0x6a6a7a)
    case .frameDark: Color(hex: 0x1d1d2d)
    case .displayBack: Color(hex: 0x000000)
    case .displayEdgeLight: Color(hex: 0x717186)
    case .displayEdgeDark: Color(hex: 0x222235)
    case .displayText: Color(hex: 0x00e200)
    case .displayTextDim: Color(hex: 0x00a000)
    case .displayTextMarked: Color(hex: 0xffffff)
    case .displayTextWarn: Color(hex: 0xe8a81c)
    case .rowBar: Color(hex: 0x0000c6)
    case .timeText: Color(hex: 0x00f800)
    case .timeColon: Color(hex: 0x03f605)
    case .timeTextDim: Color(hex: 0x00a000)
    case .sign: Color(hex: 0x00e800)
    case .lampPlayOn: Color(hex: 0x00e800)
    case .lampPlayOff: Color(hex: 0x0a3c14)
    case .lampBusyOn: Color(hex: 0xf02000)
    case .lampBusyOff: Color(hex: 0x4e0f00)
    case .lampOn: Color(hex: 0x00e800)
    case .lampOff: Color(hex: 0x0a3c14)
    case .spectrumPeak: Color(hex: 0x969696)
    case .fieldEdgeFocus: Color(hex: 0x00e200)
    case .buttonFace: Color(hex: 0xbdced6)
    case .buttonFacePressed: Color(hex: 0xa9bac4)
    case .buttonEdge: Color(hex: 0xadb5c6)
    case .buttonLight: Color(hex: 0xefffff)
    case .buttonShade: Color(hex: 0x7b8494)
    case .buttonDark: Color(hex: 0x4a5a6b)
    case .buttonCorner: Color(hex: 0x8494a5)
    case .buttonCornerDark: Color(hex: 0x526373)
    case .buttonText: Color(hex: 0x2f374d)
    case .buttonTextDisabled: Color(hex: 0x7b8494)
    case .listButtonFace: Color(hex: 0xbfcdd3)
    case .dangerFace: Color(hex: 0xb03a28)
    case .dangerEdge: Color(hex: 0xe08c7c)
    case .dangerLight: Color(hex: 0xffd0c4)
    case .dangerShade: Color(hex: 0x7c2416)
    case .dangerDark: Color(hex: 0x4c120a)
    case .dangerText: Color(hex: 0xffffff)
    case .confirmFace: Color(hex: 0x31314d)
    case .confirmEdgeLight: Color(hex: 0x6a6a7a)
    case .confirmEdgeDark: Color(hex: 0x0c0c18)
    case .confirmTitle: Color(hex: 0xffffff)
    case .confirmText: Color(hex: 0xd4d4d9)
    case .scrim: Color(hex: 0x000000)
    }
  }

  public func picture(_ name: PictureName) -> Image? {
    RetroAssets.picture(name)
  }

  public func alphabet(_ name: AlphabetName) -> Alphabet {
    RetroAlphabets.alphabet(name)
  }
}

extension Color {
  /// A color of `skin.md`, `0xrrggbb`, in the sRGB color space.
  fileprivate init(hex: UInt32) {
    self.init(
      .sRGB, red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255,
      blue: Double(hex & 255) / 255, opacity: 1)
  }
}
