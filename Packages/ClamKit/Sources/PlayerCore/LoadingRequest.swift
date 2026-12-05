import Foundation

/// What `StreamLoader` needs of a request of the player: the part of
/// `AVAssetResourceLoadingRequest` that the adapter uses. `ResourceLoadingRequest` maps the request
/// of AVFoundation onto it; the tests give a stand-in, because a test cannot make the request of
/// AVFoundation (spec E-02, C8).
///
/// `StreamLoader` and `StreamAdapter` call every member on the queue of the resource loader, and
/// only there.
protocol LoadingRequest: AnyObject, Sendable {
  /// The same for every object that stands for one request of the player, so a cancel finds the
  /// request it is about.
  var id: ObjectIdentifier { get }
  /// True when the request asks for the content information (ADR-0003, V2).
  var asksForContentInformation: Bool { get }
  /// The content types the player accepts in the answer; nil or empty for any type.
  var allowedContentTypes: [String]? { get }
  /// The bytes the request asks for, or nil when it asks for none (ADR-0003, V1).
  var requestedRange: RequestedRange? { get }
  /// True while the request is neither finished nor cancelled: the player waits for it. Read by
  /// `StreamAdapter.close()`, which finishes the requests the player still waits for.
  var isOpen: Bool { get }

  func setContentInformation(_ information: ContentInformation)
  /// Hands on the next bytes of the range.
  func respond(with data: Data)
  /// Ends the request: the range is complete, or it asked for no bytes.
  func finishLoading()
  /// Ends the request with an error.
  func finishLoading(with error: any Error)
}

/// The answer to the content information of a request.
struct ContentInformation: Hashable, Sendable {
  /// The size of the stream in bytes.
  let contentLength: Int64
  /// The identifier of a uniform type, such as `public.mp3`.
  let contentType: String
  let isByteRangeAccessSupported: Bool
}

/// The bytes a request asks for: from `offset`, `length` of them, or all to the end of the
/// resource when `toEnd` is true, whatever `length` says (Apple,
/// `AVAssetResourceLoadingDataRequest.requestsAllDataToEndOfResource`).
struct RequestedRange: Hashable, Sendable {
  let offset: Int64
  let length: Int
  let toEnd: Bool
}
