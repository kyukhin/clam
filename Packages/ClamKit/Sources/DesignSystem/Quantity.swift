/// A value of the kind "number": a size or a distance, a count, a time or a rate, with its unit.
public struct Quantity: Equatable, Sendable {
  /// The unit of a number, as `docs/design/skin.md` gives it.
  public enum Unit: Equatable, Sendable {
    /// Pixels of the look: one is the number `pixel`, in points.
    case pixels
    case points
    case seconds
    case count
    /// A rate: steps in a second.
    case perSecond
  }

  public let value: Double
  public let unit: Unit

  public init(_ value: Double, _ unit: Unit) {
    self.value = value
    self.unit = unit
  }

  public static func pixels(_ value: Double) -> Quantity { Quantity(value, .pixels) }
  public static func points(_ value: Double) -> Quantity { Quantity(value, .points) }
  public static func seconds(_ value: Double) -> Quantity { Quantity(value, .seconds) }
  public static func count(_ value: Double) -> Quantity { Quantity(value, .count) }
  public static func perSecond(_ value: Double) -> Quantity { Quantity(value, .perSecond) }
}
