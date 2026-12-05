import AVFoundation
import Foundation

/// The delegate of the resource loader of a `StreamAsset`: the thin layer that hands the requests
/// of AVFoundation to `StreamLoader`, which does the work. Spec E-02, "The first part of the
/// player"; ADR-0003, "The link to the player". That the player plays through it is proved by C9.
///
/// The resource loader calls it on `loader.queue` (`AVAssetResourceLoader.setDelegate(_:queue:)`).
/// It holds its delegate weakly, so the asset holds the adapter. When the adapter goes, with its
/// asset, the reading of every range stops.
///
/// `close()` stops it earlier, for an owner that no longer plays the asset (the minimal player at
/// a stop, a new play, the end, a failure and a pause it did not ask for). AVFoundation goes on
/// asking for ranges for a moment after its item has left the player, and it waits for a request
/// that its delegate took until the request is finished or AVFoundation cancels it: a request
/// left open keeps AVFoundation from loading the next item. So the adapter keeps the requests it
/// handed to the loader, and `close()` finishes those that are still open. The two delegate
/// methods hand their request to `take(_:)` and `drop(_:)`, which the tests call with a stand-in
/// for the request of AVFoundation (spec E-02, C9).
final class StreamAdapter: NSObject, AVAssetResourceLoaderDelegate, Sendable {
  let loader: StreamLoader
  /// Whether the adapter is closed, and the requests it handed to the loader, by id. Touched only
  /// on `loader.queue`; the lock makes that visible to the compiler.
  private let requests = Locked(Requests())

  private struct Requests: Sendable {
    var closed = false
    var handed: [ObjectIdentifier: any LoadingRequest] = [:]
  }

  /// The error a request is finished with when the adapter is closed. Nobody is told of it: the
  /// owner asked for the close.
  static let closedFailure = StreamFailure.source(.cancelled)

  init(loader: StreamLoader) {
    self.loader = loader
  }

  deinit {
    let loader = self.loader
    loader.queue.async {
      loader.cancelAll()
    }
  }

  /// Takes every request.
  func resourceLoader(
    _ resourceLoader: AVAssetResourceLoader,
    shouldWaitForLoadingOfRequestedResource loadingRequest: AVAssetResourceLoadingRequest
  ) -> Bool {
    take(ResourceLoadingRequest(loadingRequest, queue: loader.queue))
    return true
  }

  func resourceLoader(
    _ resourceLoader: AVAssetResourceLoader,
    didCancel loadingRequest: AVAssetResourceLoadingRequest
  ) {
    drop(ObjectIdentifier(loadingRequest))
  }

  /// Hands `request` to `StreamLoader`, which finishes it, with or without an error, unless the
  /// player cancels it first; returns the task that feeds its range, or nil. After `close()` the
  /// request is finished at once with `closedFailure`, without a read. Called on `loader.queue`.
  @discardableResult
  func take(_ request: any LoadingRequest) -> Task<Void, Never>? {
    dispatchPrecondition(condition: .onQueue(loader.queue))
    let closed = requests.withLock { requests in
      guard !requests.closed else {
        return true
      }
      requests.handed = requests.handed.filter { $0.value.isOpen }
      requests.handed[request.id] = request
      return false
    }
    guard !closed else {
      request.finishLoading(with: Self.closedFailure)
      return nil
    }
    return loader.start(request)
  }

  /// The player cancelled the request with this id: its reading stops, and it is not finished.
  /// Called on `loader.queue`.
  func drop(_ id: ObjectIdentifier) {
    dispatchPrecondition(condition: .onQueue(loader.queue))
    requests.withLock { _ = $0.handed.removeValue(forKey: id) }
    loader.cancel(id)
  }

  /// Stops the adapter for good, and returns when it is stopped: the loader feeds no range any
  /// more and starts no read, every request that AVFoundation still waits for is finished with
  /// `closedFailure`, and so is every request that comes later. A read already in flight ends in
  /// its cancelled task, and its bytes go nowhere. Called on another queue than `loader.queue`.
  func close() {
    dispatchPrecondition(condition: .notOnQueue(loader.queue))
    loader.queue.sync {
      // First the loader, so that it touches none of these requests again: every call it makes
      // on a request is made on this queue, after a look into its registry, which this empties.
      loader.cancelAll()
      let open = requests.withLock { requests in
        defer { requests.handed = [:] }
        requests.closed = true
        return requests.handed.values.filter { $0.isOpen }
      }
      for request in open {
        request.finishLoading(with: Self.closedFailure)
      }
    }
  }
}

/// `AVAssetResourceLoadingRequest` as a `LoadingRequest`. Apple: `AVAssetResourceLoadingRequest`,
/// `AVAssetResourceLoadingContentInformationRequest` and `AVAssetResourceLoadingDataRequest`
/// (ADR-0003, V1 and V2).
///
/// `@unchecked Sendable` is safe here: the request of AVFoundation is not `Sendable`, and this
/// type only carries it to `queue`, the queue on which the resource loader calls its delegate and
/// hands it the request. Every member touches the request there and only there, which
/// `dispatchPrecondition` asserts, so the request is never used on two threads at once.
final class ResourceLoadingRequest: LoadingRequest, @unchecked Sendable {
  private let request: AVAssetResourceLoadingRequest
  private let queue: DispatchQueue

  init(_ request: AVAssetResourceLoadingRequest, queue: DispatchQueue) {
    self.request = request
    self.queue = queue
  }

  /// The identity of the request of AVFoundation, which `resourceLoader(_:didCancel:)` passes
  /// again.
  var id: ObjectIdentifier { ObjectIdentifier(request) }

  /// True while the request is neither finished nor cancelled: AVFoundation waits for it.
  var isOpen: Bool {
    dispatchPrecondition(condition: .onQueue(queue))
    return !request.isFinished && !request.isCancelled
  }

  var asksForContentInformation: Bool {
    dispatchPrecondition(condition: .onQueue(queue))
    return request.contentInformationRequest != nil
  }

  var allowedContentTypes: [String]? {
    dispatchPrecondition(condition: .onQueue(queue))
    return request.contentInformationRequest?.allowedContentTypes
  }

  var requestedRange: RequestedRange? {
    dispatchPrecondition(condition: .onQueue(queue))
    return request.dataRequest.map { data in
      RequestedRange(
        offset: data.requestedOffset, length: data.requestedLength,
        toEnd: data.requestsAllDataToEndOfResource)
    }
  }

  func setContentInformation(_ information: ContentInformation) {
    dispatchPrecondition(condition: .onQueue(queue))
    guard let answer = request.contentInformationRequest else {
      return
    }
    answer.contentLength = information.contentLength
    answer.contentType = information.contentType
    answer.isByteRangeAccessSupported = information.isByteRangeAccessSupported
  }

  func respond(with data: Data) {
    dispatchPrecondition(condition: .onQueue(queue))
    request.dataRequest?.respond(with: data)
  }

  func finishLoading() {
    dispatchPrecondition(condition: .onQueue(queue))
    request.finishLoading()
  }

  func finishLoading(with error: any Error) {
    dispatchPrecondition(condition: .onQueue(queue))
    request.finishLoading(with: error)
  }
}
