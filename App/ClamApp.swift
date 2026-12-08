import FeatureAbout
import FeatureSoundCheck
import SwiftUI

/// The app target is the assembly point (ADR-0002). `Assembly` makes the objects of the app when
/// the process starts: the fake source with the standard catalog, the minimal player and the model
/// of the sound check over the two, and the car's own player. This entry point shows the version
/// screen of `FeatureAbout` with the view of `FeatureSoundCheck` under it. The car scene has its
/// own delegate, `CarSceneDelegate`, named in `Info.plist`. The app target holds no text for the
/// user and no logic beyond making these objects, and it uses none of the controls of the fake
/// source. Spec E-02, "Assembly"; ticket T11; spec E-09, "The car scene".
///
/// `-ClamOutputVolume <0 to 1>` on the command line sets the output volume of the players: see
/// `Assembly`.
@main
struct ClamApp: App {
  private let soundCheck: SoundCheckModel

  init() {
    soundCheck = Assembly.shared.soundCheck
  }

  var body: some Scene {
    WindowGroup {
      VStack {
        AboutView(model: AboutModel(infoDictionary: Bundle.main.infoDictionary ?? [:]))
        SoundCheckView(model: soundCheck)
      }
    }
  }
}
