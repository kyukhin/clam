import DesignSystem
import LibraryCore
import Localization
import SwiftUI
import UIKit

/// The list window of the main screen, on the level "books": its top with its title, the rows or
/// a message in the place of the rows, and its bottom with the black box and the button REM
/// (spec E-07, "The screen"; `docs/design/screens/library.html`, frames L1 to L7a and L19). It
/// has pieces of the kit only: no color, no letter and no size of its own.
///
/// It fills the height that its parent gives it, and its parent is a `PixelStage`, which gives it
/// `pixel`. The rows take the height that is left between the top and the bottom of the window
/// (`LibraryLayout`). The window ends where its parent ends, and its parent ends at the keyboard
/// while the keyboard is on the screen.
///
/// - A tap on a book does nothing unless REM is on: then it brings the confirmation. The chapters
///   of a book are ticket #181.
/// - The button ADD, the button SEL and the other pictures of the bottom are parts of the picture
///   of the window. They answer no tap and VoiceOver reads none of them.
/// - While the confirmation is on the screen, it is a modal alert, so VoiceOver reads nothing here.
///   When the confirmation comes, the keyboard goes away and the text of the search stays.
public struct LibraryWindow: View {
  /// The accessibility identifiers that the UI test looks for. A test writes them out on purpose:
  /// a changed identifier fails it.
  public enum Identifier {
    /// A row of the list, from 0.
    public static func bookRow(_ index: Int) -> String { "library.book.\(index)" }
    public static let remove = "library.remove"
  }

  /// The words that the kit writes on the buttons under the list, with the letters of the sheet
  /// `font-button` (`docs/design/skin.md`, "Alphabets"). They are the look of the skin, not a text
  /// of the app: no language changes them.
  enum Word {
    static let remove = "REm"
  }

  private let model: LibraryModel

  @Environment(\.skin) private var skin
  @Environment(\.pixel) private var pixel
  @Environment(\.displayScale) private var displayScale

  public init(model: LibraryModel) {
    self.model = model
  }

  public var body: some View {
    GeometryReader { proxy in
      let rowsHeight = LibraryLayout.rowsHeight(
        window: proxy.size.height, pixel: pixel, scale: Double(displayScale))
      VStack(alignment: .leading, spacing: 0) {
        TitleBar(.windowListTop, heading: model.heading)
        rows(height: rowsHeight)
        bottom
      }
      .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
      .clipped()
    }
    .onChange(of: model.confirmation != nil) { _, isOpen in
      if isOpen { Self.sendTheKeyboardAway() }
    }
  }

  /// The keyboard goes away when the confirmation comes, also when it comes with no tap on REM (the
  /// action "Remove" of VoiceOver). The text of the search stays, and nothing brings the keyboard
  /// back after the answer. The kit field has no focus of its own to set, so the view asks each
  /// window of the app to end editing.
  private static func sendTheKeyboardAway() {
    for scene in UIApplication.shared.connectedScenes {
      for window in (scene as? UIWindowScene)?.windows ?? [] {
        window.endEditing(true)
      }
    }
  }

  // MARK: - The place of the rows

  /// While the confirmation of a book is on the screen, the row of that book keeps the bar of a row
  /// under the finger, as frame L7b draws it ("After a tap on row 4, which has the bar of a row
  /// under the finger"). The bar goes away with the confirmation. A row that is held answers no tap
  /// and VoiceOver does not read it, which is right while the confirmation is on the screen.
  private var heldBookRows: Set<Int> {
    guard let key = model.confirmation?.book,
      let index = (0..<model.bookRowCount).first(where: { model.bookRow(at: $0)?.id == key })
    else { return [] }
    return [index]
  }

  private func rows(height: CGFloat) -> some View {
    KitList(
      rowCount: model.bookRowCount, rowsHeight: height,
      marked: model.markedBookRow.map { [$0] } ?? [], held: heldBookRows,
      initialRow: model.place.row,
      row: { Self.content(of: model.bookRow(at: $0)) },
      identifier: { Identifier.bookRow($0) },
      actions: { index in
        guard let key = model.bookRow(at: index)?.id else { return [] }
        return [KitRowAction(LibraryStrings.removeAction) { model.askToRemove(key) }]
      },
      select: { index in
        // A tap on a book brings its chapters only from #181. Until then it does something only
        // while REM is on.
        guard model.isRemoving, let key = model.bookRow(at: index)?.id else { return }
        model.tapBook(key)
      }
    )
    // The model asks for a new place of the list with a new serial: the list is made again at that
    // row, which is how a search brings the list to its first row.
    .id(model.place.serial)
    .scrollDismissesKeyboard(.immediately)
    .overlay(alignment: .topLeading) {
      if let message = model.message {
        self.message(message, height: height)
      }
    }
  }

  private func message(_ message: LibraryMessage, height: CGFloat) -> some View {
    let start = LibraryLayout.edge(
      skin.place(.listRows).start, pixel: pixel, scale: Double(displayScale))
    return ScrollView {
      KitMessage(
        message.text, isBusy: message.isBusy,
        action: message.action.map { text in
          KitMessage.Action(text: text, label: text) { model.tryAgain() }
        }
      )
      .padding(.leading, start)
      .frame(maxWidth: .infinity, alignment: .topLeading)
    }
    .scrollIndicators(.hidden)
    .frame(height: height, alignment: .top)
  }

  private static func content(of row: BookRow?) -> KitRowContent {
    guard let row else { return KitRowContent(title: "", label: "") }
    return KitRowContent(
      title: row.title, second: row.chapters, end: row.end, progress: Double(row.percent),
      label: row.label)
  }

  // MARK: - The bottom

  private var bottom: some View {
    Panel(.windowListBottom) {
      KitButton(
        .listOriginal(index: 1, text: Word.remove), label: LibraryStrings.removeBookLabel,
        isOn: model.isRemoving
      ) {
        model.tapRemove()
      }
      .accessibilityIdentifier(Identifier.remove)
      box
    }
  }

  @ViewBuilder
  private var box: some View {
    switch model.box {
    case .search(let prompt):
      KitTextField(
        .list, text: Binding(get: { model.searchText }, set: { model.search($0) }),
        prompt: prompt, label: LibraryStrings.searchLabel, clearLabel: LibraryStrings.clearLabel
      )
      .accessibilityAddTraits(.isSearchField)
    case .line(let text), .title(let text):
      ScrollingTitle(text, place: .listBox)
    }
  }
}
