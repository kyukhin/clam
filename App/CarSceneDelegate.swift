import CarPlay
import CarPlayUI

/// The delegate of the car scene, named by `UISceneDelegateClassName` in `Info.plist`. The system
/// makes it when CarPlay connects. It implements the connect and the disconnect of the template
/// scene and nothing else (the variant with a window is for navigation apps): on connect it hands
/// the interface controller, the source and the car's player to `CarPlayUI`, on disconnect it lets
/// them go. It holds no text and no logic. Spec E-09, "The car scene".
@MainActor
final class CarSceneDelegate: NSObject, CPTemplateApplicationSceneDelegate {
  private var screen: CarScreen?

  func templateApplicationScene(
    _ templateApplicationScene: CPTemplateApplicationScene,
    didConnect interfaceController: CPInterfaceController
  ) {
    screen = CarScreen(
      interface: interfaceController, source: Assembly.shared.source,
      player: Assembly.shared.carPlayer)
  }

  func templateApplicationScene(
    _ templateApplicationScene: CPTemplateApplicationScene,
    didDisconnectInterfaceController interfaceController: CPInterfaceController
  ) {
    screen?.disconnect()
    screen = nil
  }
}
