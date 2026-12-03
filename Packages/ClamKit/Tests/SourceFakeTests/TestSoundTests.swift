import Foundation
import Testing

@testable import SourceFake

/// The stored test sound is what spec E-02, "The test sound", says: nothing but 1,250 frames of
/// 192 bytes, each of them MPEG-1 Layer III, 64 kbit/s, 48 kHz, mono, no padding, with
/// `main_data_begin` 0. Spec E-02, C7.
@Suite struct TestSoundTests {
  @Test func theFileIs240000Bytes() throws {
    #expect(try TestSound.bytes().count == 240_000)
  }

  @Test func theWalkFinds1250FramesFromTheFirstByteToTheLast() throws {
    let frames = try walkFrames([UInt8](TestSound.bytes()))
    #expect(frames.count == 1_250)
    #expect(frames.first?.offset == 0)
    #expect(frames.last?.offset == 240_000 - frameSize)
    #expect(frames.map(\.offset) == Array(stride(from: 0, to: 240_000, by: frameSize)))
  }

  @Test func everyFrameStartsItsSoundInItself() throws {
    let frames = try walkFrames([UInt8](TestSound.bytes()))
    #expect(frames.allSatisfy { $0.mainDataBegin == 0 })
  }

  /// The walk already refuses anything before the first frame and after the last; this test names
  /// the tags that the spec rules out, so that a failure says which one is there.
  @Test func thereIsNoTagAtEitherEnd() throws {
    let bytes = [UInt8](try TestSound.bytes())
    try #require(bytes.count >= frameSize)
    #expect(!bytes.starts(with: Array("ID3".utf8)))
    #expect(!bytes.suffix(128).starts(with: Array("TAG".utf8)))
    let firstFrameWord = String(decoding: bytes[21..<25], as: UTF8.self)
    #expect(firstFrameWord != "Xing" && firstFrameWord != "Info")
  }

  @Test func everyHeaderSaysMPEG1LayerIII64KbitPerSecond48KHzMonoNoPadding() throws {
    let bytes = [UInt8](try TestSound.bytes())
    try #require(bytes.count == 1_250 * frameSize)
    for offset in stride(from: 0, to: bytes.count, by: frameSize) {
      // 0xFFFA or 0xFFFB: the sync word, MPEG-1, Layer III, with or without a CRC.
      #expect(bytes[offset] == 0xFF && bytes[offset + 1] & 0xFE == 0xFA, "frame at \(offset)")
      // Bitrate index 0101 (64 kbit/s), sample rate 01 (48 kHz), padding 0.
      #expect(bytes[offset + 2] & 0xFE == 0x54, "frame at \(offset)")
      // Channel mode 11 (mono).
      #expect(bytes[offset + 3] & 0xC0 == 0xC0, "frame at \(offset)")
    }
  }

  @Test func aBundleWithoutTheResourceThrowsResourceMissing() {
    #expect(throws: TestSoundError.resourceMissing) {
      try TestSound.bytes(in: Bundle(for: BundleMarker.self))
    }
  }
}

/// A class of the test target, so that `Bundle(for:)` gives the bundle of the tests, which holds
/// no `scale.mp3`.
private final class BundleMarker {}
