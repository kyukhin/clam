import AVFoundation
import Foundation
import SourceAPI

/// The asset of one opened track, whose bytes come from its `MediaStream` through the stream
/// adapter: the player item of the track is made from it. Spec E-02, "The first part of the
/// player"; ADR-0003, "The link to the player".
///
/// - Its URL has the scheme `clam-stream`, which AVFoundation does not load by itself, so its
///   resource loader asks the adapter for every byte. The URL is made for this asset only, names
///   nothing of the storage, and is no link to fetch: a source hands out bytes, never a URL
///   (`docs/architecture/CONTRACTS.md`, "Not in the contract").
/// - It is made without `AVURLAssetPreferPreciseDurationAndTimingKey`, whose default is enough to
///   play (ADR-0003, V3).
/// - It holds the adapter, which its resource loader holds only weakly, so the adapter lives as
///   long as the asset.
///
/// `onFailure` learns of every failure of the stream, on the queue of the resource loader and
/// before the request of the player is finished with it.
///
/// `@unchecked Sendable` is safe here: AVFoundation declares `AVURLAsset` `@unchecked Sendable` and
/// requires a subclass used from Swift to be `Sendable`, and Swift requires the subclass to
/// restate it. What this class adds is one constant, `adapter`, of a type that is `Sendable`
/// without exceptions, and nothing that changes.
public final class StreamAsset: AVURLAsset, @unchecked Sendable {
  /// The delegate of `resourceLoader`.
  let adapter: StreamAdapter

  /// The asset of `stream`, the opened `track`. The content type comes from the MIME type of the
  /// stream or of the track, or else from the extension of the track's file name.
  public init(
    stream: any MediaStream, track: MediaTrack,
    onFailure: @escaping @Sendable (StreamFailure) -> Void
  ) {
    let queue = DispatchQueue(label: "PlayerCore.StreamAsset")
    adapter = StreamAdapter(
      loader: StreamLoader(stream: stream, track: track, queue: queue, onFailure: onFailure))
    super.init(url: Self.makeURL(), options: nil)
    resourceLoader.setDelegate(adapter, queue: queue)
  }

  /// A URL of the scheme `clam-stream` that no other asset has.
  private static func makeURL() -> URL {
    var components = URLComponents()
    components.scheme = "clam-stream"
    components.host = "stream"
    components.path = "/\(UUID().uuidString)"
    guard let url = components.url else {
      preconditionFailure("A URL of the scheme clam-stream could not be made")
    }
    return url
  }
}
