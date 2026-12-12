/// A value of the kind "place": a group of two to four numbers, in pixels of the look. They say
/// where a content stands over a window. The order is a start, a top, a width and a height. A place
/// of two numbers is a start and a top.
public struct Place: Equatable, Sendable {
  public let numbers: [Int]

  public init(_ start: Int, _ top: Int, _ width: Int, _ height: Int) {
    numbers = [start, top, width, height]
  }

  public init(_ start: Int, _ top: Int, _ width: Int) {
    numbers = [start, top, width]
  }

  public init(_ start: Int, _ top: Int) {
    numbers = [start, top]
  }

  public var start: Int { numbers[0] }
  public var top: Int { numbers[1] }
  /// The third number, if the place has it.
  public var width: Int? { numbers.count > 2 ? numbers[2] : nil }
  /// The fourth number, if the place has it.
  public var height: Int? { numbers.count > 3 ? numbers[3] : nil }
}
