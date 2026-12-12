import SwiftUI

/// The look of what iOS draws: the keyboard, the status bar, the menu of a text field and the home
/// indicator. A skin names it, and the app target applies it at the root of the scene.
public enum SkinAppearance: Equatable, Sendable {
  case dark
  case light

  public var colorScheme: ColorScheme {
    switch self {
    case .dark: .dark
    case .light: .light
    }
  }
}
