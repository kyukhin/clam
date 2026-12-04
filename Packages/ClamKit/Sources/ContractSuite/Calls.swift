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
    throw ContractViolation(
      rule, "\(what) returned \(describe(value)), not the error \(expected)")
  }

  /// What a call returned, in the words of a violation: a stream by its size and revision, bytes
  /// by their count, collections and tracks by their keys.
  static func describe(_ value: Any) -> String {
    switch value {
    case let list as [Any] where list.isEmpty:
      "an empty list"
    case let stream as any MediaStream:
      "a stream of \(stream.size) bytes, revision \(stream.revision.rawValue)"
    case let data as Data:
      "\(data.count) bytes"
    case let collection as MediaCollection:
      "the collection \(collection.key.rawValue)"
    case let collections as [MediaCollection]:
      "the collections \(collections.map(\.key.rawValue))"
    case let tracks as [MediaTrack]:
      "the tracks \(tracks.map(\.key.rawValue))"
    case is Void:
      "without an error"
    default:
      "\(value)"
    }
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

  /// The next state `stream` yields that `matches`, skipping the others, within `limit`; nil
  /// when none comes by then or the stream ends. The states after it stay in the stream for the
  /// next wait.
  static func nextState(
    of stream: AsyncStream<SourceState>, within limit: Duration,
    where matches: @escaping @Sendable (SourceState) -> Bool
  ) async -> SourceState? {
    await withTaskGroup(of: SourceState?.self) { group in
      group.addTask {
        for await state in stream where matches(state) {
          return state
        }
        return nil
      }
      // The limit, as in `firstState(of:within:)`: cancelled as soon as the state comes.
      group.addTask {
        try? await Task.sleep(for: limit)
        return nil
      }
      let next = await group.next() ?? nil
      group.cancelAll()
      return next
    }
  }

  /// What `call` gives when it is made from a task that is cancelled before the call starts
  /// (MS-4). The task cancels itself, so it is cancelled whenever it starts.
  static func fromACancelledTask<Value: Sendable>(
    _ call: @escaping @Sendable () async throws(SourceError) -> Value
  ) async -> Result<Value, SourceError> {
    let task = Task { () async -> Result<Value, SourceError> in
      withUnsafeCurrentTask { $0?.cancel() }
      return await result(of: call)
    }
    return await task.value
  }

  /// The value or the error of `call`.
  static func result<Value>(of call: () async throws(SourceError) -> Value) async
    -> Result<Value, SourceError>
  {
    do {
      return .success(try await call())
    } catch {
      return .failure(error)
    }
  }
}

/// The sample track of a fixture, as a case finds it.
enum Sample {
  /// The tracks of `collection`, which the fixture says are there (MS-16).
  static func listTracks(of collection: MediaCollection, on source: any MediaSource)
    async throws(ContractViolation) -> [MediaTrack]
  {
    try await Calls.value(.ms16, "tracks(in:) of \(collection.key.rawValue)") {
      () async throws(SourceError) in try await source.tracks(in: collection.ref)
    }
  }

  /// The sample track of `fixture`, as `source` lists it behind the locator.
  static func find(in fixture: ContractFixture, on source: any MediaSource)
    async throws(ContractViolation) -> MediaTrack
  {
    let collection = try await FindingCases.resolve(fixture.collection.locator, on: source)
    return try find(fixture, in: await listTracks(of: collection, on: source))
  }

  /// The sample track of `fixture` in `tracks`, known by what is expected of it and not by its
  /// place (MS-16): by its title, file name and size, or, when no track has the title, by the
  /// file name and the size alone, if one track has them. So a wrong title is left to the case
  /// of the tracks (MS-19).
  static func find(_ fixture: ContractFixture, in tracks: [MediaTrack])
    throws(ContractViolation) -> MediaTrack
  {
    let expected = fixture.collection.tracks[fixture.sampleTrackIndex]
    let sameFile = tracks.filter {
      $0.fileName == expected.fileName && $0.byteSize == expected.byteSize
    }
    let found =
      tracks.first { ExpectedTrack($0) == expected } ?? (sameFile.count == 1 ? sameFile.first : nil)
    guard let sample = found else {
      throw ContractViolation(
        .ms16,
        "tracks(in:) of \(fixture.collection.locator) lists \(tracks.expected), without the"
          + " sample \(expected)")
    }
    return sample
  }
}

extension Array where Element == MediaTrack {
  /// What the case expects of each track, in the order of the listing.
  var expected: [ExpectedTrack] { map(ExpectedTrack.init) }
}
