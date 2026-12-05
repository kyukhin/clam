import Foundation
import SourceAPI
import UniformTypeIdentifiers

/// The logic of the stream adapter: it answers the requests of the player for one opened track
/// from its `MediaStream`. Spec E-02, "The first part of the player"; ADR-0003, "The link to the
/// player", V1 and V2; `docs/architecture/CONTRACTS.md`, MS-1 and MS-21.
///
/// - The content information is the size of the stream, byte-range access and the content type
///   of `contentType(streamMIMEType:trackMIMEType:fileName:)`. Without a type, or with one the
///   request does not allow, the request fails with `StreamFailure.unplayable`.
/// - A range is fed with reads of at most `maximumReadLength` bytes, one after the other. The
///   bytes of each read are handed on before the next read starts, and the next read starts where
///   they ended. No read starts at or after the end of the range, and none asks for more than is
///   left of it. The range ends at the end of the stream; a range with nothing of the stream in it
///   is finished without a read.
/// - A cancel stops the reading of its range: before each read the task asks on `queue` whether
///   its request is still fed, so no read starts after a cancel that `queue` ran first, and the
///   bytes of a read in flight are not handed on. A cancelled request is not finished.
/// - A `SourceError` of a read ends the range with `StreamFailure.source`. So does a read that
///   breaks MS-21, with no bytes before the end of the range or with more than it asked for, as
///   `failed(code: "read-length")`.
/// - Every range has a task of its own, so ranges are fed at the same time (MS-1).
///
/// `start(_:)`, `cancel(_:)` and `cancelAll()` are called on `queue`, as the resource loader calls
/// its delegate. Every call of a request is made on `queue` too, and so is every call of the
/// failure handler, which learns of a failure before the request is finished with it. The reads
/// run in tasks and hand their bytes to `queue`; the requests that are being fed are kept under a
/// lock. A request is fed while it is in that registry: a cancel and the end of a range both take
/// it out on `queue`, so whichever comes first decides, and nothing reaches the request after it.
final class StreamLoader: Sendable {
  /// The most bytes one read asks for: 256 KiB.
  static let maximumReadLength = 262_144

  /// The serial queue of the resource loader.
  let queue: DispatchQueue
  private let stream: any MediaStream
  /// The type of the content, or nil when the system does not know it.
  private let contentType: UTType?
  private let onFailure: @Sendable (StreamFailure) -> Void
  /// The requests being fed, by `LoadingRequest.id`, each with the task that reads its range.
  private let loads = Locked<[ObjectIdentifier: Task<Void, Never>]>([:])

  /// A loader of `stream`, the opened `track`, whose requests come on `queue`. `onFailure` is
  /// called on `queue` for every request that fails.
  init(
    stream: any MediaStream, track: MediaTrack, queue: DispatchQueue,
    onFailure: @escaping @Sendable (StreamFailure) -> Void
  ) {
    self.stream = stream
    self.queue = queue
    self.onFailure = onFailure
    self.contentType = Self.contentType(
      streamMIMEType: stream.mimeType, trackMIMEType: track.mimeType, fileName: track.fileName)
  }

  // MARK: - The requests

  /// Answers the content information of `request`, if it asks for it, and starts feeding its
  /// range. Returns the task that feeds the range, or nil when the request was finished at once.
  @discardableResult
  func start(_ request: any LoadingRequest) -> Task<Void, Never>? {
    dispatchPrecondition(condition: .onQueue(queue))
    if request.asksForContentInformation {
      guard let contentType, Self.allows(request.allowedContentTypes, contentType) else {
        onFailure(.unplayable)
        request.finishLoading(with: StreamFailure.unplayable)
        return nil
      }
      request.setContentInformation(
        ContentInformation(
          contentLength: stream.size, contentType: contentType.identifier,
          isByteRangeAccessSupported: true))
    }
    guard let range = request.requestedRange,
      let bytes = Self.bytes(of: range, size: stream.size)
    else {
      request.finishLoading()
      return nil
    }
    // The task cannot touch the registry before this call returns: it does so only on `queue`.
    let task = Task { await self.feed(request, bytes) }
    loads.withLock { $0[request.id] = task }
    return task
  }

  /// Stops the reading of the request with this id. Nothing when it is finished or unknown.
  func cancel(_ id: ObjectIdentifier) {
    dispatchPrecondition(condition: .onQueue(queue))
    loads.withLock { $0.removeValue(forKey: id) }?.cancel()
  }

  /// Stops the reading of every request.
  func cancelAll() {
    dispatchPrecondition(condition: .onQueue(queue))
    let tasks = loads.withLock { loads in
      defer { loads.removeAll() }
      return Array(loads.values)
    }
    for task in tasks {
      task.cancel()
    }
  }

  // MARK: - Feeding a range

  /// Reads `bytes` of the stream into `request`, read after read, until the range is complete, the
  /// request is cancelled or a read fails.
  private func feed(_ request: any LoadingRequest, _ bytes: Range<Int64>) async {
    var offset = bytes.lowerBound
    while offset < bytes.upperBound {
      // Asked on `queue`, where every cancel runs, so a cancel made before this point starts no
      // read: also one made in the same turn of the queue as `start(_:)`, before this task ran.
      // One that comes while a read runs is seen when the read ends, on `queue`, and its bytes or
      // its error go nowhere; the cancel of the task stops the read itself where the source can.
      guard await isFed(request) else {
        return
      }
      let length = Int(min(Int64(Self.maximumReadLength), bytes.upperBound - offset))
      let data: Data
      do throws(SourceError) {
        data = try await stream.read(at: offset, maxLength: length)
      } catch {
        await end(request, with: .source(error))
        return
      }
      guard !data.isEmpty, data.count <= length else {
        await end(request, with: .source(.failed(code: "read-length")))
        return
      }
      guard await hand(data, to: request) else {
        return
      }
      offset += Int64(data.count)
    }
    await end(request, with: nil)
  }

  /// True, on `queue`, while `request` is in the registry: neither cancelled nor finished.
  private func isFed(_ request: any LoadingRequest) async -> Bool {
    await onQueue {
      self.loads.withLock { $0[request.id] != nil }
    }
  }

  /// Hands `data` to `request` on `queue`; false when the request was cancelled.
  private func hand(_ data: Data, to request: any LoadingRequest) async -> Bool {
    await onQueue {
      guard self.loads.withLock({ $0[request.id] != nil }) else {
        return false
      }
      request.respond(with: data)
      return true
    }
  }

  /// Finishes `request` on `queue`, with `failure` or without, unless it was cancelled.
  private func end(_ request: any LoadingRequest, with failure: StreamFailure?) async {
    await onQueue {
      guard self.loads.withLock({ $0.removeValue(forKey: request.id) }) != nil else {
        return
      }
      if let failure {
        self.onFailure(failure)
        request.finishLoading(with: failure)
      } else {
        request.finishLoading()
      }
    }
  }

  /// Runs `body` on `queue` and returns its result.
  private func onQueue<Value: Sendable>(_ body: @escaping @Sendable () -> Value) async -> Value {
    await withCheckedContinuation { continuation in
      queue.async {
        continuation.resume(returning: body())
      }
    }
  }

  // MARK: - Helpers

  /// The bytes of the stream that `range` asks for, or nil when it holds none of them.
  /// `range.length` can be `Int.max` (Apple, `requestedLength`), so the end is not computed as a
  /// sum that could overflow.
  static func bytes(of range: RequestedRange, size: Int64) -> Range<Int64>? {
    let start = range.offset
    guard start >= 0, start < size else {
      return nil
    }
    if range.toEnd {
      return start..<size
    }
    guard range.length > 0 else {
      return nil
    }
    let length = Int64(range.length)
    return start..<(length >= size - start ? size : start + length)
  }

  /// The type of the content: of the MIME type of the stream, or else of the track, when the
  /// system knows it; or else of the extension of the file name, when the system knows it; or
  /// else nil, which is "unplayable". A MIME type counts without its parameters, and in any case.
  ///
  /// The system knows a type when `UTType` gives one that conforms to `public.audiovisual-content`
  /// (`UTType.audiovisualContent`), such as `public.mp3`. A MIME type or an extension that the
  /// system does not know gives a dynamic type, which conforms to no such type, and a type such as
  /// `public.plain-text` or `public.data` does not conform either. Whether the player can decode
  /// what is known is the player's to find out.
  static func contentType(streamMIMEType: String?, trackMIMEType: String?, fileName: String?)
    -> UTType?
  {
    if let mimeType = streamMIMEType ?? trackMIMEType,
      let type = UTType(mimeType: essence(of: mimeType)), isKnown(type)
    {
      return type
    }
    if let fileExtension = fileExtension(of: fileName),
      let type = UTType(filenameExtension: fileExtension), isKnown(type)
    {
      return type
    }
    return nil
  }

  private static func isKnown(_ type: UTType) -> Bool {
    type.conforms(to: .audiovisualContent)
  }

  /// The MIME type without its parameters: `audio/mpeg` of `audio/mpeg; charset=binary`.
  private static func essence(of mimeType: String) -> String {
    let essence = mimeType.split(separator: ";", maxSplits: 1, omittingEmptySubsequences: false)[0]
    return essence.trimmingCharacters(in: .whitespaces)
  }

  /// What follows the last dot of `fileName`, or nil when there is none or the dot is its first
  /// or its last character.
  private static func fileExtension(of fileName: String?) -> String? {
    guard let fileName, let dot = fileName.lastIndex(of: "."), dot != fileName.startIndex else {
      return nil
    }
    let fileExtension = fileName[fileName.index(after: dot)...]
    return fileExtension.isEmpty ? nil : String(fileExtension)
  }

  /// True when `type` is among `allowed`, or `allowed` names no type.
  private static func allows(_ allowed: [String]?, _ type: UTType) -> Bool {
    guard let allowed, !allowed.isEmpty else {
      return true
    }
    return allowed.contains(type.identifier)
  }
}
