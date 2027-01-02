import DesignSystem
import FeatureLibrary
import Foundation
import LibraryCore
import PlayerCore
import SkinRetro
import SourceAPI
import SourceFake

/// The objects of the app, made once per process, before any scene connects (ADR-0002, rule 3):
/// the fake source, the library over it, the model of the list window, and the car's own minimal
/// player. It also makes the skin of the look, the retro skin, once (ADR-0002, rule 3). `ClamApp`
/// reads the model and the skin from here, and the delegate of the car scene reaches the source
/// and the car's player here. The type holds no text for the user and no logic beyond making these
/// objects (ADR-0002, rule 5). Spec E-02, "Assembly"; spec E-09, "The car scene", "The objects";
/// spec E-07, "The assembly".
///
/// The library has one source, the fake source with the standard catalog, so each start of the app
/// has the 14 test books again (spec E-07, "Decisions", 3). Until E-08 the listening facts are one
/// value, "nothing is listened to", and a tap on a chapter changes nothing.
///
/// `-ClamOutputVolume <0 to 1>` on the command line sets the output volume of the car's player: the
/// UI tests pass 0 so that no test is heard. Without the argument the volume is 1. A value that is
/// no number reads as 0, and a number outside 0 to 1 is cut to it by the player. A negative
/// value written as `-1`, and a value joined with `=`, as in `-ClamOutputVolume=0`, are read by
/// `UserDefaults` as other flags, so the key counts as missing and the volume is 1. The argument
/// matters only for the UI tests, which pass 0; a Release build on a phone gets none.
///
/// `-ClamSkin plain` sets the plain skin of `DesignSystem` in place of the retro skin, so that a UI
/// test can check that a screen has the same controls in the plain look. Any other value, and no
/// argument, give the retro skin. Spec E-05, "The skin contract" and "The gallery and the
/// assembly".
///
/// `-ClamRoot stage1` makes the root of the phone the stub of stage 1 and the kit gallery, which
/// the UI tests of those still start. `-ClamRoot k5` makes it board K5 of the gallery alone, with
/// no scroll view around it, for the UI tests of its list. Any other value, and no argument, give
/// the main screen.
///
/// `-ClamFake <word>` makes the fake source for one state, for the UI tests of the list window:
/// `no-book` is a catalog with no book, `books-wait` holds the listing of the books until the
/// process ends, and `books-fail` fails the listing one time with `network`. Any other word, and no
/// argument, give the standard catalog with no control set. Only a UI test gives the argument, as
/// the spec of E-02 says that the app target sets no control of the fake source otherwise.
@MainActor
final class Assembly {
  /// The one set of objects of the process. `ClamApp` touches it when the process starts, so it is
  /// made before any scene connects.
  static let shared = Assembly()

  /// The root of the phone.
  enum Root {
    case main
    case stage1
    /// Board K5 of the gallery alone, with no scroll view around it.
    case k5
  }

  /// The name of the launch argument; `UserDefaults` reads `-ClamOutputVolume 0` as its argument
  /// domain.
  private static let outputVolumeArgument = "ClamOutputVolume"
  private static let skinArgument = "ClamSkin"
  private static let plainSkinValue = "plain"
  private static let rootArgument = "ClamRoot"
  private static let stage1Value = "stage1"
  private static let k5Value = "k5"
  private static let fakeArgument = "ClamFake"

  let source: any MediaSource
  /// The model of the list window of the main screen.
  let library: LibraryModel
  /// The player of the car scene, with the now-playing part on.
  let carPlayer: MinimalPlayer
  /// The skin of the look: the retro skin, or the plain skin for `-ClamSkin plain`.
  let skin: any Skin
  let root: Root

  private init() {
    let defaults = UserDefaults.standard
    let source = Self.makeSource(word: defaults.string(forKey: Self.fakeArgument))
    self.source = source
    let library = Library(sources: [source])
    let facts = AsyncStream<ListeningFacts> { continuation in
      continuation.yield(.none)
      continuation.finish()
    }
    self.library = LibraryModel(library: library, facts: facts, onChapter: { _, _ in })
    carPlayer = MinimalPlayer(volume: Self.outputVolume(), publishesNowPlaying: true)
    skin = Self.makeSkin()
    root = Self.root(word: defaults.string(forKey: Self.rootArgument))
  }

  /// The root for a word of `-ClamRoot`, or the main screen.
  private static func root(word: String?) -> Root {
    switch word {
    case stage1Value: .stage1
    case k5Value: .k5
    default: .main
    }
  }

  /// The fake source for a word of `-ClamFake`, or the one with the standard catalog.
  private static func makeSource(word: String?) -> FakeSource {
    let id = SourceID(rawValue: "fake")
    switch word {
    case "no-book":
      return FakeSource(id: id, catalog: FakeCatalog(books: []))
    case "books-wait":
      let source = FakeSource(id: id, catalog: .standard)
      source.closeGate(for: .collections)
      return source
    case "books-fail":
      let source = FakeSource(id: id, catalog: .standard)
      source.failNext(.collections, with: .network)
      return source
    default:
      return FakeSource(id: id, catalog: .standard)
    }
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
