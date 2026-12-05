import AVFoundation
import Foundation
import SourceAPI
import SourceFake
import Testing

@testable import PlayerCore

/// The asset of a stream: its resource loader's delegate is the adapter, which the asset keeps
/// alive, and its URL is one that AVFoundation does not load by itself. The last two tests let
/// AVFoundation load the asset through the adapter, without a player and without sound. Spec E-02,
/// "The first part of the player"; ADR-0003, "The link to the player" and V3. That the player
/// plays through the adapter is C9.
@Suite(.timeLimit(.minutes(1))) struct StreamAssetTests {
  typealias Support = AdapterTestSupport

  /// `AVAssetResourceLoader` holds its delegate weakly; the asset holds it, so it lives as long as
  /// the asset does.
  @Test func theAssetKeepsTheAdapterAsTheDelegateOfItsResourceLoader() async throws {
    let source = Support.standardSource()
    let (track, stream) = try await Support.open(Support.soundCheck, of: source)
    let asset = StreamAsset(stream: stream, track: track) { _ in }

    let delegate = try #require(asset.resourceLoader.delegate as? StreamAdapter)
    #expect(delegate === asset.adapter)
    #expect(asset.resourceLoader.delegateQueue === asset.adapter.loader.queue)
  }

  /// The resource loader asks its delegate only for a URL whose scheme AVFoundation does not load
  /// itself. The URL names no file of the storage and is no link to fetch.
  @Test func theURLIsNoAddressAVFoundationLoadsByItself() async throws {
    let source = Support.standardSource()
    let (track, stream) = try await Support.open(Support.soundCheck, of: source)
    let first = StreamAsset(stream: stream, track: track) { _ in }
    let second = StreamAsset(stream: stream, track: track) { _ in }

    #expect(first.url.scheme == "clam-stream")
    #expect(!first.url.absoluteString.contains("sound-check"))
    #expect(!first.url.absoluteString.contains("scale"))
    #expect(first.url != second.url)
  }

  /// AVFoundation loads the duration and the playability of the sound check track through the
  /// adapter: 30 seconds, playable, every read inside the file and of at most 256 KiB.
  @Test func theSoundCheckTrackLoadsThroughTheResourceLoader() async throws {
    let source = Support.standardSource()
    let (track, stream) = try await Support.open(Support.soundCheck, of: source)
    let failures = FailureLog()
    let asset = StreamAsset(stream: stream, track: track) { failures.record($0) }

    let (duration, playable) = try await asset.load(.duration, .isPlayable)

    #expect(abs(duration.seconds - 30) < 0.1)
    #expect(playable)
    #expect(failures.all.isEmpty)
    let reads = Support.reads(of: Support.soundCheck, in: source)
    #expect(!reads.isEmpty)
    #expect(
      reads.allSatisfy {
        $0.offset >= 0 && $0.length <= Support.readLimit
          && $0.offset + Int64($0.length) <= Support.soundCheckSize
      })
  }

  /// A track of a type the system does not know: the asset does not load, and the owner learns
  /// "unplayable".
  @Test func anUnplayableTrackDoesNotLoadAndTheOwnerLearnsWhy() async throws {
    let source = Support.source(fileName: "chapter-01.xyzq", mimeType: "audio/x-clam-unknown")
    let (track, stream) = try await Support.open(TrackRef(rawValue: "book/track"), of: source)
    let failures = FailureLog()
    let asset = StreamAsset(stream: stream, track: track) { failures.record($0) }

    let playable = try? await asset.load(.isPlayable)

    #expect(playable != true)
    #expect(failures.all.first == .unplayable)
    #expect(source.reads.isEmpty)
  }
}
