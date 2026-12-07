import FeatureAbout
import FeatureSoundCheck
import PlayerCore
import SourceAPI
import SourceFake
import SwiftUI

/// The app target is the assembly point (ADR-0002). When the process starts it makes the fake
/// source with the standard catalog, the minimal player and the model of the sound check, and it
/// shows the version screen of `FeatureAbout` with the view of `FeatureSoundCheck` under it. It
/// holds no text for the user and no logic beyond making these objects, and it uses none of the
/// controls of the fake source. Spec E-02, "Assembly"; ticket T11.
///
/// `-ClamOutputVolume <0 to 1>` on the command line sets the output volume of the player: the UI
/// tests pass 0 so that no test is heard. Without the argument the volume is 1. A value that is
/// no number reads as 0, and a number outside 0 to 1 is cut to it by the player. A negative
/// value written as `-1`, and a value joined with `=`, as in `-ClamOutputVolume=0`, are read by
/// `UserDefaults` as other flags, so the key counts as missing and the volume is 1. The argument
/// matters only for the UI tests, which pass 0; a Release build on a phone gets none.
@main
struct ClamApp: App {
  /// The name of the launch argument; `UserDefaults` reads `-ClamOutputVolume 0` as its argument
  /// domain.
  private static let outputVolumeArgument = "ClamOutputVolume"

  private let soundCheck: SoundCheckModel

  init() {
    let source = FakeSource(id: SourceID(rawValue: "fake"), catalog: .standard)
    let player = MinimalPlayer(volume: Self.outputVolume())
    soundCheck = SoundCheckModel(source: source, player: player)
  }

  var body: some Scene {
    WindowGroup {
      VStack {
        AboutView(model: AboutModel(infoDictionary: Bundle.main.infoDictionary ?? [:]))
        SoundCheckView(model: soundCheck)
      }
    }
  }

  /// The volume of the launch argument, or 1 when there is none.
  private static func outputVolume() -> Float {
    let defaults = UserDefaults.standard
    guard defaults.object(forKey: outputVolumeArgument) != nil else {
      return 1
    }
    return defaults.float(forKey: outputVolumeArgument)
  }
}
