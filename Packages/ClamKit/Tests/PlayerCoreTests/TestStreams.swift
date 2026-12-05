import Foundation
import SourceAPI

// Streams that read through a stream of the fake source, so its log, its gate and its failures
// still see every read, and change what the read returns: what a real storage may do and the
// fake does not.

/// Returns at most `limit` bytes of every read, which MS-21 allows: "It may return fewer than
/// asked".
struct ShortReadStream: MediaStream {
  let base: any MediaStream
  let limit: Int

  var size: Int64 { base.size }
  var revision: TrackRevision { base.revision }
  var mimeType: String? { base.mimeType }

  func read(at offset: Int64, maxLength: Int) async throws(SourceError) -> Data {
    try await base.read(at: offset, maxLength: maxLength).prefix(limit)
  }
}

/// Reads in a task of its own, which a cancel of the caller's task does not reach: the read
/// returns its bytes after the caller was cancelled, as a storage that cannot stop a transfer in
/// flight does.
struct UncancellableStream: MediaStream {
  let base: any MediaStream

  var size: Int64 { base.size }
  var revision: TrackRevision { base.revision }
  var mimeType: String? { base.mimeType }

  func read(at offset: Int64, maxLength: Int) async throws(SourceError) -> Data {
    let base = self.base
    let result = await Task { () -> Result<Data, SourceError> in
      do throws(SourceError) {
        return .success(try await base.read(at: offset, maxLength: maxLength))
      } catch {
        return .failure(error)
      }
    }.value
    return try result.get()
  }
}

/// Breaks MS-21: every read returns no bytes, or one byte more than asked.
struct BrokenLengthStream: MediaStream {
  enum Fault: Sendable, CaseIterable {
    case empty
    case oneByteMore
  }

  let base: any MediaStream
  let fault: Fault

  var size: Int64 { base.size }
  var revision: TrackRevision { base.revision }
  var mimeType: String? { base.mimeType }

  func read(at offset: Int64, maxLength: Int) async throws(SourceError) -> Data {
    let bytes = try await base.read(at: offset, maxLength: maxLength)
    switch fault {
    case .empty:
      return Data()
    case .oneByteMore:
      return bytes + Data([0])
    }
  }
}
