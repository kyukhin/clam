import Foundation
import SourceAPI
import SourceFake
import Testing

@testable import PlayerCore

/// The content information the stream adapter answers: the size of the stream, byte-range access,
/// and a content type from the MIME type or else from the extension of the file name; a type the
/// system does not know is the failure "unplayable". Spec E-02, "The first part of the player",
/// C8 (AC1 of #106); ADR-0003, V2.
@Suite(.timeLimit(.minutes(1))) struct ContentInformationTests {
  typealias Support = AdapterTestSupport

  @Test func anAudioMpegTrackIsItsSizeByteRangeAccessAndPublicMP3() async throws {
    let source = Support.standardSource()
    let (track, stream) = try await Support.open(Support.soundCheck, of: source)
    #expect(track.mimeType == "audio/mpeg")
    let failures = FailureLog()
    let loader = Support.loader(of: stream, track: track, failures: failures)
    let request = TestRequest(contentInformation: true)

    let task = Support.start(request, on: loader)
    await request.waitUntilEnded()

    #expect(task == nil)
    #expect(
      request.events == [
        .contentInformation(
          ContentInformation(
            contentLength: 240_000, contentType: "public.mp3", isByteRangeAccessSupported: true)),
        .finished,
      ])
    #expect(request.callsOffTheQueue == 0)
    #expect(failures.all.isEmpty)
    #expect(source.reads.isEmpty)
  }

  @Test func withoutAMIMETypeTheExtensionMP3GivesPublicMP3() async throws {
    let source = Support.source(fileName: "chapter-01.mp3", mimeType: nil)
    let (track, stream) = try await Support.open(TrackRef(rawValue: "book/track"), of: source)
    #expect(stream.mimeType == nil)
    let failures = FailureLog()
    let loader = Support.loader(of: stream, track: track, failures: failures)
    let request = TestRequest(contentInformation: true)

    Support.start(request, on: loader)
    await request.waitUntilEnded()

    #expect(
      request.events == [
        .contentInformation(
          ContentInformation(
            contentLength: 1_920, contentType: "public.mp3", isByteRangeAccessSupported: true)),
        .finished,
      ])
    #expect(failures.all.isEmpty)
  }

  @Test func aMIMETypeAndAnExtensionTheSystemDoesNotKnowAreUnplayable() async throws {
    let source = Support.source(fileName: "chapter-01.xyzq", mimeType: "audio/x-clam-unknown")
    let (track, stream) = try await Support.open(TrackRef(rawValue: "book/track"), of: source)
    let failures = FailureLog()
    let loader = Support.loader(of: stream, track: track, failures: failures)
    let request = TestRequest(
      contentInformation: true, range: RequestedRange(offset: 0, length: 2, toEnd: false))

    let task = Support.start(request, on: loader)
    await request.waitUntilEnded()

    #expect(task == nil)
    #expect(request.events == [.failed(.unplayable)])
    #expect(failures.all == [.unplayable])
    #expect(source.reads.isEmpty)
  }

  /// `allowedContentTypes` that do not hold the type would make `finishLoading()` raise an
  /// exception (Apple, `AVAssetResourceLoadingRequest.finishLoading()`): the request fails instead.
  @Test func aTypeThePlayerDoesNotAllowIsUnplayable() async throws {
    let source = Support.standardSource()
    let (track, stream) = try await Support.open(Support.soundCheck, of: source)
    let failures = FailureLog()
    let loader = Support.loader(of: stream, track: track, failures: failures)
    let request = TestRequest(contentInformation: true, allowedContentTypes: ["public.mpeg-4"])

    Support.start(request, on: loader)
    await request.waitUntilEnded()

    #expect(request.events == [.failed(.unplayable)])
    #expect(failures.all == [.unplayable])
  }

  @Test func aTypeThePlayerAllowsIsAnswered() async throws {
    let source = Support.standardSource()
    let (track, stream) = try await Support.open(Support.soundCheck, of: source)
    let loader = Support.loader(of: stream, track: track)
    let request = TestRequest(
      contentInformation: true, allowedContentTypes: ["public.mpeg-4", "public.mp3"])

    Support.start(request, on: loader)
    await request.waitUntilEnded()

    #expect(request.events.last == .finished)
    #expect(request.events.count == 2)
  }

  /// The player asks for the content information and the first bytes in one request (ADR-0003,
  /// L3): the information comes first, then the bytes, then the end.
  @Test func theContentInformationComesBeforeTheBytesOfTheSameRequest() async throws {
    let source = Support.standardSource()
    let (track, stream) = try await Support.open(Support.soundCheck, of: source)
    let loader = Support.loader(of: stream, track: track)
    let request = TestRequest(
      contentInformation: true, range: RequestedRange(offset: 0, length: 2, toEnd: false))

    let task = Support.start(request, on: loader)
    await Support.value(of: task)
    await request.waitUntilEnded()

    #expect(
      request.events == [
        .contentInformation(
          ContentInformation(
            contentLength: 240_000, contentType: "public.mp3", isByteRangeAccessSupported: true)),
        .bytes(try Support.expectedBytes(at: 0, count: 2)),
        .finished,
      ])
    #expect(Support.reads(of: Support.soundCheck, in: source) == [Asked(offset: 0, length: 2)])
    #expect(request.callsOffTheQueue == 0)
  }

  /// Which type each combination gives: the MIME type of the stream, or else of the track, when the
  /// system knows it as audiovisual content; or else the extension of the file name; or else
  /// nothing, which is "unplayable".
  @Test(arguments: [
    ContentTypeCase("audio/mpeg", nil, nil, "public.mp3"),
    ContentTypeCase("audio/mp3", nil, nil, "public.mp3"),
    ContentTypeCase("AUDIO/MPEG", nil, nil, "public.mp3"),
    ContentTypeCase("audio/mpeg; charset=binary", nil, nil, "public.mp3"),
    ContentTypeCase(nil, "audio/mpeg", nil, "public.mp3"),
    ContentTypeCase("audio/mp4", "audio/mpeg", "a.mp3", "public.mpeg-4-audio"),
    ContentTypeCase(nil, nil, "a.mp3", "public.mp3"),
    ContentTypeCase(nil, nil, "A.MP3", "public.mp3"),
    ContentTypeCase(nil, nil, "Chapter 1. The start.m4a", "com.apple.m4a-audio"),
    ContentTypeCase("application/octet-stream", nil, "a.mp3", "public.mp3"),
    ContentTypeCase("audio/x-clam-unknown", nil, "a.mp3", "public.mp3"),
    ContentTypeCase("text/plain", nil, nil, nil),
    ContentTypeCase("audio/x-clam-unknown", nil, "a.xyzq", nil),
    ContentTypeCase(nil, nil, "notes.txt", nil),
    ContentTypeCase(nil, nil, "mp3", nil),
    ContentTypeCase(nil, nil, ".mp3", nil),
    ContentTypeCase(nil, nil, "a.", nil),
    ContentTypeCase("", nil, "", nil),
    ContentTypeCase(nil, nil, nil, nil),
  ])
  func theContentTypeComesFromTheMIMETypeOrElseFromTheExtension(_ example: ContentTypeCase) {
    let type = StreamLoader.contentType(
      streamMIMEType: example.streamMIMEType, trackMIMEType: example.trackMIMEType,
      fileName: example.fileName)
    #expect(type?.identifier == example.expected)
  }
}

/// A row of the table of content types.
struct ContentTypeCase: Sendable, CustomTestStringConvertible {
  let streamMIMEType: String?
  let trackMIMEType: String?
  let fileName: String?
  let expected: String?

  init(
    _ streamMIMEType: String?, _ trackMIMEType: String?, _ fileName: String?, _ expected: String?
  ) {
    self.streamMIMEType = streamMIMEType
    self.trackMIMEType = trackMIMEType
    self.fileName = fileName
    self.expected = expected
  }

  var testDescription: String {
    let given = [streamMIMEType, trackMIMEType, fileName].map { $0.map { "\"\($0)\"" } ?? "nil" }
    return "\(given.joined(separator: ", ")) gives \(expected ?? "unplayable")"
  }
}
