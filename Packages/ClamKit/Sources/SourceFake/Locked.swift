import Foundation

/// A value that many tasks share, read and written only under a lock.
///
/// `@unchecked Sendable` is safe here: the one stored value is private, and the only way to it is
/// `withLock`, which holds `lock` for the whole of `body`, so no two threads ever touch it at
/// once. `body` is synchronous and cannot suspend while it holds the lock. The value is itself
/// `Sendable`, so what `body` copies out of it may cross to another task.
final class Locked<Value: Sendable>: @unchecked Sendable {
  private let lock = NSLock()
  private var value: Value

  init(_ value: Value) {
    self.value = value
  }

  /// Runs `body` with the value while no other caller can touch it.
  func withLock<Result, Failure: Error>(_ body: (inout Value) throws(Failure) -> Result)
    throws(Failure) -> Result
  {
    lock.lock()
    defer { lock.unlock() }
    return try body(&value)
  }
}
