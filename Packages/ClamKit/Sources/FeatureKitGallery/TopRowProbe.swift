import SwiftUI

/// What the list of K5 told its screen about the row at its top, for the UI test: the last row and
/// the count of calls. The gallery makes it only when it is launched with `-ClamPressProbe`, and
/// then the list of K5 gets the call `onTopRowChange`. It changes no look and no action.
@MainActor
@Observable
final class TopRowProbe {
  private(set) var lastRow: Int?
  private(set) var calls = 0

  /// The line a test reads: `top row 3, calls 1`, or `top row none, calls 0` before the first call.
  var summary: String {
    "top row \(lastRow.map(String.init) ?? "none"), calls \(calls)"
  }

  func told(_ row: Int) {
    lastRow = row
    calls += 1
  }
}

extension EnvironmentValues {
  /// The probe of the list of K5, or nil when the gallery is not launched with the probe.
  @Entry var topRowProbe: TopRowProbe?
}
