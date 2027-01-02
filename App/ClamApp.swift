import DesignSystem
import FeatureAbout
import FeatureKitGallery
import FeatureLibrary
import SwiftUI

/// The app target is the assembly point (ADR-0002). `Assembly` makes the objects of the app when
/// the process starts: the fake source, the library and the model of the list window over it, and
/// the car's own player. This entry point shows the main screen (`MainScreen`): the main window,
/// and under it the list window with the books of the library. The car scene has its own delegate,
/// `CarSceneDelegate`, named in `Info.plist`. The app target holds no text for the user and no
/// logic beyond making these objects. Spec E-07, "The assembly"; spec E-09, "The car scene".
///
/// With `-ClamRoot stage1` the root is the scroll view of stage 1: the version screen of
/// `FeatureAbout` and under it the kit gallery (`FeatureKitGallery`), in one system scroll view with
/// the defaults of the system. The UI tests of those two start the app so. With `-ClamRoot k5` the
/// root is board K5 of the gallery alone, with no scroll view around it, so that a finger on a row
/// of its list has one scroll view to move: the UI tests of the list start the app so. The root
/// sets the skin of `Assembly` in the environment and applies the look of what iOS draws that the
/// skin names. Spec E-05, "The gallery and the assembly".
///
/// `-ClamOutputVolume <0 to 1>` on the command line sets the output volume of the car's player:
/// see `Assembly`.
@main
struct ClamApp: App {
  private let library: LibraryModel
  private let skin: any Skin
  private let root: Assembly.Root

  init() {
    library = Assembly.shared.library
    skin = Assembly.shared.skin
    root = Assembly.shared.root
  }

  var body: some Scene {
    WindowGroup {
      Group {
        switch root {
        case .main:
          MainScreen(model: library)
        case .stage1:
          ScrollView {
            VStack {
              AboutView(model: AboutModel(infoDictionary: Bundle.main.infoDictionary ?? [:]))
              KitGalleryView()
            }
          }
        case .k5:
          // At the top, as the gallery stands in the scroll view of stage 1: a board in the middle
          // of the screen can start at a half screen pixel, and the board is drawn in screen pixels.
          KitGalleryView(boards: [.k5])
            .frame(maxHeight: .infinity, alignment: .top)
        }
      }
      .environment(\.skin, skin)
      .preferredColorScheme(skin.appearance.colorScheme)
    }
  }
}
