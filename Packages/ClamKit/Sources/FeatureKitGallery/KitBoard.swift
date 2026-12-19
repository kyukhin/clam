/// The boards of `docs/design/screens/kit.html` that the gallery has, in their order. Each board
/// has the number the page gives it. The list grows with the tickets of E-05: a board that is not
/// here yet is not built yet. The board K16, the equalizer window, is a later release and has no
/// place in the gallery (spec E-05, "The gallery and the assembly").
public enum KitBoard: String, CaseIterable, Sendable {
  case k1
  case k2
  case k3
  case k4
  case k5
  case k6
  case k7
  case k8
  case k9
  case k10
  case k11
  case k12
  case k13
  case k14
  case k15
  case k17

  /// The number as the page writes it, for example `K12`.
  public var number: String { rawValue.uppercased() }
}
