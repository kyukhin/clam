import DesignSystem
import FeatureSoundCheck
import Foundation
import PlayerCore
import SkinRetro
import SourceAPI
import SourceFake

/// The objects of the app, made once per process, before any scene connects (ADR-0002, rule 3):
/// the fake source with the standard catalog, the minimal player and the model of the sound check
/// over the two, and the car's own minimal player, which has nothing to do with the first. Only the
/// car's player has the now-playing part (spec E-09, "The now-playing part of `PlayerCore`"), so
/// the sound check publishes nothing to the system's Now Playing and answers no remote command.
/// It also makes the skin of the look, the retro skin, once (ADR-0002, rule 3). `ClamApp` reads the
/// sound check and the skin from here, and the delegate of the car scene reaches the source and
/// the car's player here. The type holds no text for the user and no logic beyond making
/// these objects (ADR-0002, rule 5), and it uses none of the controls of the fake source. Spec
/// E-02, "Assembly"; spec E-09, "The car scene", "The objects".
///
/// `-ClamOutputVolume <0 to 1>` on the command line sets the output volume of both players: the UI
/// tests pass 0 so that no test is heard. Without the argument the volume is 1. A value that is
/// no number reads as 0, and a number outside 0 to 1 is cut to it by the player. A negative
/// value written as `-1`, and a value joined with `=`, as in `-ClamOutputVolume=0`, are read by
/// `UserDefaults` as other flags, so the key counts as missing and the volume is 1. The argument
/// matters only for the UI tests, which pass 0; a Release build on a phone gets none.
///
/// `-ClamSkin plain` sets the plain skin of `DesignSystem` in place of the retro skin, so that a UI
/// test can check that the gallery has the same controls in the plain look. Any other value, and no
/// argument, give the retro skin. Spec E-05, "The skin contract" and "The gallery and the
/// assembly".
@MainActor
final class Assembly {
  /// The one set of objects of the process. `ClamApp` touches it when the process starts, so it is
  /// made before any scene connects.
  static let shared = Assembly()

  /// The name of the launch argument; `UserDefaults` reads `-ClamOutputVolume 0` as its argument
  /// domain.
  private static let outputVolumeArgument = "ClamOutputVolume"
  private static let skinArgument = "ClamSkin"
  private static let plainSkinValue = "plain"

  let source: any MediaSource
  let soundCheck: SoundCheckModel
  /// The player of the car scene, a second instance of the minimal player, with the now-playing
  /// part on.
  let carPlayer: MinimalPlayer
  /// The skin of the look: the retro skin, or the plain skin for `-ClamSkin plain`.
  let skin: any Skin

  private init() {
    let source = FakeSource(id: SourceID(rawValue: "fake"), catalog: .standard)
    let volume = Self.outputVolume()
    self.source = source
    soundCheck = SoundCheckModel(source: source, player: MinimalPlayer(volume: volume))
    carPlayer = MinimalPlayer(volume: volume, publishesNowPlaying: true)
    skin = Self.makeSkin()
  }

  /// The plain skin when the launch argument says so, the retro skin otherwise.
  private static func makeSkin() -> any Skin {
    if UserDefaults.standard.string(forKey: skinArgument) == plainSkinValue {
      return PlainSkin()
    }
    return RetroSkin()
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
