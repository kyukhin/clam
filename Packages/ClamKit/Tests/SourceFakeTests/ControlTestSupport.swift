import Foundation
import SourceAPI

@testable import SourceFake

/// What the tests of the controls share: calls started in a task of their own, and a wait for
/// their end that cannot hang a test.
enum ControlTestSupport {
  static let soundCheck = TrackRef(rawValue: "sound-check/scale")
  static let twelveHours = TrackRef(rawValue: "twelve-hours/twelve-hours")

  static func standard() -> FakeSource {
    FakeSource(id: SourceID(rawValue: "fake"), catalog: .standard)
  }

  /// Starts `body` in a task of its own, which ends with its value or its error. The calls of a
  /// source throw only a `SourceError` (MS-2); anything else would be a mistake of the test and
  /// ends as `failed(code: "not-a-source-error")`.
  static func start<Value: Sendable>(
    _ body: @escaping @Sendable () async throws -> Value
  ) -> Task<Result<Value, SourceError>, Never> {
    Task {
      do {
        return .success(try await body())
      } catch let error as SourceError {
        return .failure(error)
      } catch {
        return .failure(.failed(code: "not-a-source-error"))
      }
    }
  }

  /// The result of `task`. When the task of the test is cancelled first, which is what its time
  /// limit does, the gate of `kind` opens, so that a call that should have ended and did not
  /// ends with its value and the test fails instead of hanging.
  static func result<Value: Sendable>(
    of task: Task<Result<Value, SourceError>, Never>, openingOnCancel kind: FakeSource.Call,
    of source: FakeSource
  ) async -> Result<Value, SourceError> {
    await value(of: task) {
      source.openGate(for: kind)
    }
  }

  /// The value of `task`. When the task of the test is cancelled first, `onCancel` runs: it does
  /// what ends `task` when the code under test does not, so that the test fails instead of
  /// hanging.
  static func value<Value: Sendable>(
    of task: Task<Value, Never>, onCancel: @escaping @Sendable () -> Void
  ) async -> Value {
    await withTaskCancellationHandler {
      await task.value
    } onCancel: {
      onCancel()
    }
  }

  /// The error of `result`, or nil for a value.
  static func error<Value>(of result: Result<Value, SourceError>) -> SourceError? {
    if case .failure(let error) = result {
      return error
    }
    return nil
  }

  /// The next `count` states of `iterator`.
  static func next(_ count: Int, of iterator: inout AsyncStream<SourceState>.Iterator) async
    -> [SourceState?]
  {
    var states: [SourceState?] = []
    for _ in 0..<count {
      states.append(await iterator.next())
    }
    return states
  }
}
