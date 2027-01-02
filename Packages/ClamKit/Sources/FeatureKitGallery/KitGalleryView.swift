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
///
/// A gallery can show some of the boards only, in the same order: the root `k5` of the app shows
/// board K5 alone, for the UI tests of its list.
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
    public static let sliderLongStart = "kitgallery.k7.long.start"
    public static let sliderLongEnd = "kitgallery.k7.long.end"
    public static let sliderLongDisabled = "kitgallery.k7.long.disabled"
    public static let sliderVolumeStart = "kitgallery.k7.volume.start"
    public static let sliderVolumeMiddle = "kitgallery.k7.volume.middle"
    public static let sliderBalance = "kitgallery.k7.balance"

    /// A row of the list of K5, for example `kitgallery.k5.row.4`: the row of the list from 0.
    public static func listRow(_ index: Int) -> String { "kitgallery.k5.row.\(index)" }

    /// The line over the first board that tells the pressed looks, when the app is launched with
    /// `pressProbeArgument`.
    public static let pressProbe = "kitgallery.press.probe"

    /// The second line under it: the last row that the list of K5 told as the row at its top, and
    /// how many times it told.
    public static let topRowProbe = "kitgallery.toprow.probe"
  }

  /// The launch argument that makes the gallery record the pressed looks, the taps and the
  /// vibrations of its pieces and show the summary in a line over the first board, for the UI
  /// test. It also makes the list of K5 tell the row at its top, with a second line for that. Without
  /// it the gallery has no such line.
  public static let pressProbeArgument = "-ClamPressProbe"

  @State private var recorder: PressRecorder? =
    ProcessInfo.processInfo.arguments.contains(KitGalleryView.pressProbeArgument)
    ? PressRecorder() : nil
  @State private var topRow: TopRowProbe? =
    ProcessInfo.processInfo.arguments.contains(KitGalleryView.pressProbeArgument)
    ? TopRowProbe() : nil

  /// The boards that the gallery shows, in the order of the page.
  let boards: [KitBoard]

  /// A gallery of `boards`, or of all the boards. The boards stand in the order of the page,
  /// whatever the order of the argument is.
  public init(boards: [KitBoard] = KitBoard.allCases) {
    self.boards = KitBoard.allCases.filter(boards.contains)
  }

  public var body: some View {
    VStack(alignment: .center, spacing: 16) {
      if let recorder {
        Text(verbatim: recorder.summary).accessibilityIdentifier(Identifier.pressProbe)
      }
      if let topRow {
        Text(verbatim: topRow.summary).accessibilityIdentifier(Identifier.topRowProbe)
      }
      ForEach(boards, id: \.self) { board in
        VStack(alignment: .center, spacing: 8) {
          Text(verbatim: Self.caption(of: board))
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier(Identifier.caption(board))
          Self.stage(of: board)
        }
      }
    }
    .environment(\.pressRecorder, recorder)
    .environment(\.topRowProbe, topRow)
    // The record is the port too: it counts each vibration that a piece asks for and asks iOS for
    // none.
    .transformEnvironment(\.pressPort) { port in
      if let recorder { port = recorder }
    }
  }

  static func caption(of board: KitBoard) -> String {
    switch board {
    case .k1: KitGalleryStrings.captionPanel
    case .k2: KitGalleryStrings.captionTitleBar
    case .k3: KitGalleryStrings.captionTimeDisplay
    case .k4: KitGalleryStrings.captionScrollingTitle
    case .k5: KitGalleryStrings.captionList
    case .k6: KitGalleryStrings.captionButton
    case .k7: KitGalleryStrings.captionSlider
    case .k8: KitGalleryStrings.captionTextField
    case .k9: KitGalleryStrings.captionMessage
    case .k10: KitGalleryStrings.captionConfirmation
    case .k11: KitGalleryStrings.captionProgressMark
    case .k12: KitGalleryStrings.captionLettersDisplay
    case .k13: KitGalleryStrings.captionLettersList
    case .k14: KitGalleryStrings.captionLettersTitle
    case .k15: KitGalleryStrings.captionDigits
    case .k17: KitGalleryStrings.captionTaskWindow
    }
  }

  @ViewBuilder
  private static func stage(of board: KitBoard) -> some View {
    switch board {
    case .k1: PanelBoard()
    case .k2: TitleBarBoard()
    case .k3: TimeBoard()
    case .k4: TitleBoard()
    case .k5: ListBoard()
    case .k6: ButtonBoard()
    case .k7: SliderBoard()
    case .k8: TextFieldBoard()
    case .k9: MessageBoard()
    case .k10: ConfirmationBoard()
    case .k11: ProgressMarkBoard()
    case .k12: LettersBoard(.display)
    case .k13: LettersBoard(.list)
    case .k14: LettersBoard(.title)
    case .k15: DigitsBoard()
    case .k17: TaskWindowBoard()
    }
  }
}
