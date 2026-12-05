import AVFoundation
import Foundation

/// The delegate of the resource loader of a `StreamAsset`: the thin layer that hands the requests
/// of AVFoundation to `StreamLoader`, which does the work. Spec E-02, "The first part of the
/// player"; ADR-0003, "The link to the player". That the player plays through it is proved by C9.
///
/// The resource loader calls it on `loader.queue` (`AVAssetResourceLoader.setDelegate(_:queue:)`).
/// It holds its delegate weakly, so the asset holds the adapter. When the adapter goes, with its
/// asset, the reading of every range stops.
final class StreamAdapter: NSObject, AVAssetResourceLoaderDelegate, Sendable {
  let loader: StreamLoader

  init(loader: StreamLoader) {
    self.loader = loader
  }

  deinit {
    let loader = self.loader
    loader.queue.async {
      loader.cancelAll()
    }
  }

  /// Takes every request: `StreamLoader` finishes each, with or without an error, unless the
  /// player cancels it first.
  func resourceLoader(
    _ resourceLoader: AVAssetResourceLoader,
    shouldWaitForLoadingOfRequestedResource loadingRequest: AVAssetResourceLoadingRequest
  ) -> Bool {
    loader.start(ResourceLoadingRequest(loadingRequest, queue: loader.queue))
    return true
  }

  func resourceLoader(
    _ resourceLoader: AVAssetResourceLoader,
    didCancel loadingRequest: AVAssetResourceLoadingRequest
  ) {
    loader.cancel(ObjectIdentifier(loadingRequest))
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
