import SwiftUI
import UIKit

/// What a piece asks when a finger begins to press it: one vibration (spec E-05, "The vibration").
/// A piece reads the port from the environment. The real port asks iOS, and the gallery of a UI test
/// sets a counter instead.
@MainActor
public protocol PressPort: AnyObject {
  /// A press began on `view`, at the touch of the finger.
  func pressBegan(on view: UIView)
}

/// The real port: the light impact of iOS. It keeps one generator for each window, made with
/// `init(style:view:)` on the `UIWindow` of the pressed piece, and calls `prepare()` after each
/// impact, so that the generator is ready for the next touch. It keeps no window that is closed:
/// the table holds a window weakly. iOS plays the impact only with System Haptics on.
@MainActor
final class ImpactPressPort: PressPort {
  nonisolated static let shared = ImpactPressPort()

  private let generators = NSMapTable<UIWindow, UIImpactFeedbackGenerator>.weakToStrongObjects()

  /// Not on the main actor, so that the default value of the environment can make it.
  nonisolated init() {}

  func pressBegan(on view: UIView) {
    guard let window = view.window else { return }
    let generator =
      generators.object(forKey: window) ?? UIImpactFeedbackGenerator(style: .light, view: window)
    generators.setObject(generator, forKey: window)
    generator.impactOccurred()
    generator.prepare()
  }

  /// How many windows the port keeps a generator for. The table drops the entry of a closed window
  /// a little later, so the count can be higher for a moment.
  var windowCount: Int { generators.count }
}

extension EnvironmentValues {
  /// The port that a piece asks for a vibration. The default is the real port.
  @Entry public var pressPort: any PressPort = ImpactPressPort.shared
}
