import Foundation
import SourceAPI

/// How a case makes a call: what it expects of it, and the violation when it gets something else.
enum Calls {
  /// The value of `call`, or a violation of `rule` that says that `what` threw.
  static func value<Value>(
    _ rule: ContractRule, _ what: String,
    _ call: () async throws(SourceError) -> Value
  ) async throws(ContractViolation) -> Value {
    do {
      return try await call()
    } catch {
      throw ContractViolation(rule, "\(what) threw \(error)")
    }
  }

  /// Returns when `call` throws `expected`, and throws a violation of `rule` when it returns a
  /// value or throws another error.
  static func error<Value>(
    _ expected: SourceError, _ rule: ContractRule, _ what: String,
    _ call: () async throws(SourceError) -> Value
  ) async throws(ContractViolation) {
    let value: Value
    do {
      value = try await call()
    } catch {
      guard error == expected else {
        throw ContractViolation(rule, "\(what) threw \(error), not \(expected)")
      }
      return
    }
    throw ContractViolation(rule, "\(what) returned \(value), not the error \(expected)")
  }

  /// The first state `stream` yields within `limit`, or nil when it yields none by then or ends.
  static func firstState(
    of stream: AsyncStream<SourceState>, within limit: Duration
  ) async -> SourceState? {
    await withTaskGroup(of: SourceState?.self) { group in
      group.addTask {
        var iterator = stream.makeAsyncIterator()
        return await iterator.next()
      }
      // The limit: the only wait of the suite that is not for an answer. Cancelled as soon as
      // the stream yields, so a source that holds the rule never waits for it.
      group.addTask {
        try? await Task.sleep(for: limit)
        return nil
      }
      let first = await group.next() ?? nil
      group.cancelAll()
      return first
    }
  }
}

extension Array where Element == MediaTrack {
  /// What the case expects of each track, in the order of the listing.
  var expected: [ExpectedTrack] { map(ExpectedTrack.init) }
}
