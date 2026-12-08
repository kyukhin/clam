import CarPlay

/// What the car scene asks of the interface controller: to set the root template, to push a
/// template, to present an alert and to dismiss it. `CPInterfaceController` conforms; a test
/// stands in for it with a type that records the calls, so the tests run without a car. Spec E-09,
/// "Modules".
@MainActor
public protocol CarInterface: AnyObject {
  /// Makes `template` the root of the stack.
  func setRoot(_ template: CPTemplate)
  /// Pushes `template` onto the stack.
  func push(_ template: CPTemplate)
  /// Presents `alert` over the stack.
  func present(alert: CPAlertTemplate)
  /// Dismisses the alert that is presented.
  func dismissAlert()
}

/// The interface controller that CarPlay hands to the scene delegate. Every call passes a
/// completion block: without one, CarPlay throws an exception when a template cannot be shown
/// (`CPInterfaceController`). The probe has nothing to do about a template that was not shown, so
/// the block does nothing.
extension CPInterfaceController: CarInterface {
  public func setRoot(_ template: CPTemplate) {
    setRootTemplate(template, animated: false) { _, _ in }
  }

  public func push(_ template: CPTemplate) {
    pushTemplate(template, animated: true) { _, _ in }
  }

  public func present(alert: CPAlertTemplate) {
    presentTemplate(alert, animated: true) { _, _ in }
  }

  public func dismissAlert() {
    dismissTemplate(animated: true) { _, _ in }
  }
}
