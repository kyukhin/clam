import SwiftUI

/// The one screen of the app in stage 1: three lines of text in the plain system look, and no
/// control. It has one state: it loads nothing and stores nothing.
///
/// The spec says nothing about the look, so the screen takes the system default: a vertical stack
/// of three `Text` views with the default font, color, spacing and alignment.
public struct AboutView: View {
  /// The accessibility identifiers of the three lines; the UI test finds the lines by them.
  public enum Identifier {
    public static let title = "about.title"
    public static let version = "about.version"
    public static let build = "about.build"
  }

  private let model: AboutModel

  public init(model: AboutModel) {
    self.model = model
  }

  public var body: some View {
    VStack {
      Text(verbatim: model.title)
        .accessibilityIdentifier(Identifier.title)
      Text(verbatim: model.versionLine)
        .accessibilityIdentifier(Identifier.version)
      Text(verbatim: model.buildLine)
        .accessibilityIdentifier(Identifier.build)
    }
  }
}
