import FeatureAbout
import SwiftUI

/// The app target is the assembly point (ADR-0002). In stage 1 it hands the info dictionary of
/// its bundle to the version model of `FeatureAbout` and shows the one screen. It holds no text
/// for the user and no logic.
@main
struct ClamApp: App {
  var body: some Scene {
    WindowGroup {
      AboutView(model: AboutModel(infoDictionary: Bundle.main.infoDictionary ?? [:]))
    }
  }
}
