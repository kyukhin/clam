import SwiftUI

/// The sound check, the stub of stage 1: a button and, under it, one line of text, in the plain
/// system look and nothing else. Spec E-02, "On the phone" and "The sound check screen"; ticket
/// T10.
///
/// The spec says nothing about the look, so the view takes the system default: a vertical stack
/// of a standard `Button` and a standard `Text`, as `AboutView` is built, with no color, font,
/// size, spacing, icon or animation set. The line is not there at all in the states where the
/// table says "None". The view is in every build of stage 1, Debug and Release alike.
///
/// When the scene goes to the background the model stops the sound, and on return the screen is
/// idle.
public struct SoundCheckView: View {
  /// The accessibility identifiers of the button and of the line; the UI test finds them by these.
  public enum Identifier {
    public static let button = "soundcheck.button"
    public static let line = "soundcheck.line"
  }

  private let model: SoundCheckModel
  @Environment(\.scenePhase) private var scenePhase

  public init(model: SoundCheckModel) {
    self.model = model
  }

  public var body: some View {
    VStack {
      Button {
        model.tap()
      } label: {
        Text(verbatim: model.buttonTitle)
      }
      .disabled(!model.isButtonEnabled)
      .accessibilityIdentifier(Identifier.button)
      if let line = model.line {
        Text(verbatim: line)
          .accessibilityIdentifier(Identifier.line)
      }
    }
    .onChange(of: scenePhase) { _, phase in
      if phase == .background {
        model.leave()
      }
    }
  }
}
