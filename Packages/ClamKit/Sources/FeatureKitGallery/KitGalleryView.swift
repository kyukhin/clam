import DesignSystem
import Localization
import SwiftUI

/// The kit gallery: the boards of `docs/design/screens/kit.html` as the phone draws them, in the
/// order of the page, with fixed samples. It is what the pieces of the kit look like in the skin of
/// the environment, so it has no state "loading", "empty" or "failed" and loads nothing. Spec E-05,
/// "The gallery and the assembly".
///
/// The view has no look of its own. Each board is a `PixelStage` of the pieces, placed at the
/// pixels the page gives them, with the caption of the page over it in the plain system look, as
/// the stubs of stage 1 have. A board that only shows pictures and letters is hidden from VoiceOver;
/// a board with a control gives VoiceOver the control and nothing else.
public struct KitGalleryView: View {
  /// The accessibility identifiers that the UI test looks for. They are written out in the test on
  /// purpose, so a changed identifier fails it.
  public enum Identifier {
    /// The caption of a board, for example `kitgallery.caption.k6`.
    public static func caption(_ board: KitBoard) -> String {
      "kitgallery.caption.\(board.rawValue)"
    }

    public static let playPlain = "kitgallery.k6.play.plain"
    public static let playDisabled = "kitgallery.k6.play.disabled"
    public static let removeOn = "kitgallery.k6.rem.on"
    public static let backFirst = "kitgallery.k6.back.first"
    public static let sortFirst = "kitgallery.k6.sort.first"
    public static let backSecond = "kitgallery.k6.back.second"
    public static let sortOn = "kitgallery.k6.sort.on"
    public static let tryAgainPlain = "kitgallery.k6.tryagain.plain"
    public static let tryAgainDisabled = "kitgallery.k6.tryagain.disabled"
    public static let removesSomething = "kitgallery.k6.remove"
  }

  public init() {}

  public var body: some View {
    VStack(alignment: .center, spacing: 16) {
      ForEach(KitBoard.allCases, id: \.self) { board in
        VStack(alignment: .center, spacing: 8) {
          Text(verbatim: Self.caption(of: board))
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier(Identifier.caption(board))
          Self.stage(of: board)
        }
      }
    }
  }

  static func caption(of board: KitBoard) -> String {
    switch board {
    case .k1: KitGalleryStrings.captionPanel
    case .k2: KitGalleryStrings.captionTitleBar
    case .k6: KitGalleryStrings.captionButton
    case .k8: KitGalleryStrings.captionTextField
    case .k9: KitGalleryStrings.captionMessage
    case .k10: KitGalleryStrings.captionConfirmation
    case .k11: KitGalleryStrings.captionProgressMark
    case .k12: KitGalleryStrings.captionLettersDisplay
    case .k13: KitGalleryStrings.captionLettersList
    case .k14: KitGalleryStrings.captionLettersTitle
    case .k17: KitGalleryStrings.captionTaskWindow
    }
  }

  @ViewBuilder
  private static func stage(of board: KitBoard) -> some View {
    switch board {
    case .k1: PanelBoard()
    case .k2: TitleBarBoard()
    case .k6: ButtonBoard()
    case .k8: TextFieldBoard()
    case .k9: MessageBoard()
    case .k10: ConfirmationBoard()
    case .k11: ProgressMarkBoard()
    case .k12: LettersBoard(.display)
    case .k13: LettersBoard(.list)
    case .k14: LettersBoard(.title)
    case .k17: TaskWindowBoard()
    }
  }
}
