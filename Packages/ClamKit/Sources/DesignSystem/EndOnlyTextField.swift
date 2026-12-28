import SwiftUI
import UIKit

/// A field of UIKit whose insertion point is always after the last letter. The kit draws the letters
/// and the caret of a text field itself, and the caret stands after the last letter, so the typing
/// has to land there too. A tap, a double tap, the menu of iOS and a change of the selection by
/// code all leave the insertion point at the end. The one thing the menu can do is paste.
final class EndOnlyTextField: UITextField {
  /// The space between the bounds of the field and the rectangle of its text, its prompt and its
  /// typing. The bounds are the area of the tap, and a plain field draws its text elsewhere.
  var textInsets = UIEdgeInsets.zero

  override func textRect(forBounds bounds: CGRect) -> CGRect {
    inset(bounds) { super.textRect(forBounds: $0) }
  }

  override func editingRect(forBounds bounds: CGRect) -> CGRect {
    inset(bounds) { super.editingRect(forBounds: $0) }
  }

  override func placeholderRect(forBounds bounds: CGRect) -> CGRect {
    inset(bounds) { super.placeholderRect(forBounds: $0) }
  }

  /// UIKit asks for the rectangle of the prompt through the rectangle of the text, so the insets are
  /// taken once, by the outer call.
  private var isInsetting = false

  private func inset(_ bounds: CGRect, _ rect: (CGRect) -> CGRect) -> CGRect {
    if isInsetting { return rect(bounds) }
    isInsetting = true
    defer { isInsetting = false }
    return rect(bounds.inset(by: textInsets))
  }

  private var endOfText: UITextRange? { textRange(from: endOfDocument, to: endOfDocument) }

  override var selectedTextRange: UITextRange? {
    get { super.selectedTextRange }
    set { super.selectedTextRange = endOfText }
  }

  override func closestPosition(to point: CGPoint) -> UITextPosition? { endOfDocument }

  override func closestPosition(to point: CGPoint, within range: UITextRange) -> UITextPosition? {
    endOfDocument
  }

  override func selectionRects(for range: UITextRange) -> [UITextSelectionRect] { [] }

  override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
    action == #selector(paste(_:)) && super.canPerformAction(action, withSender: sender)
  }
}

/// The field of iOS under a `KitTextField`: it takes the typing and the keyboard. While the skin
/// draws the letters it draws nothing (clear text, clear tint, no prompt). Otherwise it is a plain
/// field with the prompt and the text in the color of the display.
struct InputField: UIViewRepresentable {
  @Binding var text: String
  @Binding var isFocused: Bool
  let isSecure: Bool
  let keyboard: UIKeyboardType
  let label: String
  let drawsNothing: Bool
  let prompt: String
  let plainColor: UIColor
  var textInsets = UIEdgeInsets.zero

  func makeCoordinator() -> Coordinator { Coordinator(self) }

  func makeUIView(context: Context) -> EndOnlyTextField {
    let field = EndOnlyTextField()
    field.borderStyle = .none
    field.backgroundColor = .clear
    // The text stands as the user typed it.
    field.autocapitalizationType = .none
    field.autocorrectionType = .no
    field.spellCheckingType = .no
    field.smartQuotesType = .no
    field.smartDashesType = .no
    field.smartInsertDeleteType = .no
    field.addTarget(
      context.coordinator, action: #selector(Coordinator.textChanged(_:)),
      for: .editingChanged)
    field.addTarget(
      context.coordinator, action: #selector(Coordinator.focusBegan(_:)),
      for: .editingDidBegin)
    field.addTarget(
      context.coordinator, action: #selector(Coordinator.focusEnded(_:)),
      for: [.editingDidEnd, .editingDidEndOnExit])
    return field
  }

  func updateUIView(_ field: EndOnlyTextField, context: Context) {
    context.coordinator.parent = self
    field.isSecureTextEntry = isSecure
    field.keyboardType = keyboard
    field.accessibilityLabel = label
    if field.textInsets != textInsets {
      field.textInsets = textInsets
      field.setNeedsLayout()
    }
    if drawsNothing {
      field.textColor = .clear
      field.tintColor = .clear
      field.attributedPlaceholder = nil
    } else {
      field.textColor = plainColor
      field.tintColor = plainColor
      field.placeholder = prompt
    }
    if field.text != text { field.text = text }
  }

  func sizeThatFits(_ proposal: ProposedViewSize, uiView: EndOnlyTextField, context: Context)
    -> CGSize?
  {
    CGSize(width: proposal.width ?? 100, height: proposal.height ?? 44)
  }

  @MainActor
  final class Coordinator: NSObject {
    var parent: InputField

    init(_ parent: InputField) {
      self.parent = parent
    }

    @objc func textChanged(_ field: UITextField) {
      parent.text = field.text ?? ""
    }

    @objc func focusBegan(_ field: UITextField) {
      parent.isFocused = true
    }

    @objc func focusEnded(_ field: UITextField) {
      parent.isFocused = false
    }
  }
}
