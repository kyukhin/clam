import Foundation
import Testing

@testable import SourceFake

/// A changed copy of the test sound and what the walk has to say about it.
struct Damage: Sendable, CustomTestStringConvertible {
  let testDescription: String
  let change: Change
  let expected: FrameWalkError
}

/// A change of the bytes of the test sound.
typealias Change = @Sendable ([UInt8]) -> [UInt8]

/// Gives the bits of `mask` in byte `index` of the frame number `frame` the values they have in
/// `bits`, and keeps the other bits of that byte.
private func setBits(_ bits: UInt8, mask: UInt8, frame: Int, byte index: Int) -> Change {
  { bytes in
    var copy = bytes
    let position = frame * frameSize + index
    copy[position] = copy[position] & ~mask | bits & mask
    return copy
  }
}

/// A copy of the first frame with `word` where the tag of a Xing or Info frame stands, put before
/// the frames.
private func tagFrameFirst(_ word: String) -> Change {
  { bytes in
    var tag = Array(bytes[0..<frameSize])
    tag.replaceSubrange(21..<25, with: Array(word.utf8))
    return tag + bytes
  }
}

/// The frame number `frame` rewritten with a CRC: the protection bit is 0, the two bytes after
/// the header are `crc`, the side information follows them, and the last two bytes of the frame
/// make room for them.
private func withCRC(frame: Int, crc: [UInt8], sideInfoStart: [UInt8]? = nil) -> Change {
  { bytes in
    var copy = bytes
    let start = frame * frameSize
    let body = Array(bytes[start + 4..<start + frameSize - 2])
    copy[start + 1] &= 0xFE
    copy.replaceSubrange(start + 4..<start + frameSize, with: crc + body)
    if let sideInfoStart {
      copy.replaceSubrange(start + 6..<start + 6 + sideInfoStart.count, with: sideInfoStart)
    }
    return copy
  }
}

/// The walk is a function of the bytes that fails on anything but the frames of the test sound,
/// so the test of the stored file can fail. Spec E-02, C7.
@Suite struct MP3FrameWalkTests {
  static let damages: [Damage] = [
    Damage(
      testDescription: "an ID3v2 header before the frames",
      change: { Array("ID3".utf8) + [3, 0, 0, 0, 0, 0, 10] + Array(repeating: 0, count: 10) + $0 },
      expected: .noFrameHeader(offset: 0)),
    Damage(
      testDescription: "the padding bit set in frame 500",
      change: setBits(0x02, mask: 0x02, frame: 500, byte: 2),
      expected: .wrongField(offset: 500 * frameSize, field: .padding)),
    Damage(
      testDescription: "main_data_begin 256 in frame 700: its first bit",
      change: setBits(0x80, mask: 0x80, frame: 700, byte: 4),
      expected: .reservoirUsed(offset: 700 * frameSize, mainDataBegin: 256)),
    Damage(
      testDescription: "main_data_begin 1 in frame 701: its ninth bit",
      change: setBits(0x80, mask: 0x80, frame: 701, byte: 5),
      expected: .reservoirUsed(offset: 701 * frameSize, mainDataBegin: 1)),
    Damage(
      testDescription: "a byte cut from the end",
      change: { Array($0.dropLast()) },
      expected: .truncatedFrame(offset: 1_249 * frameSize, remaining: frameSize - 1)),
    Damage(
      testDescription: "an ID3v1 tag after the frames",
      change: { $0 + Array("TAG".utf8) + [UInt8](repeating: 0, count: 125) },
      expected: .noFrameHeader(offset: 240_000)),
    Damage(
      testDescription: "one stray byte after the frames",
      change: { $0 + [0xFF] },
      expected: .truncatedFrame(offset: 240_000, remaining: 1)),
    Damage(
      testDescription: "a Xing frame before the frames",
      change: tagFrameFirst("Xing"),
      expected: .tagFrame(offset: 0, word: "Xing")),
    Damage(
      testDescription: "an Info frame before the frames",
      change: tagFrameFirst("Info"),
      expected: .tagFrame(offset: 0, word: "Info")),
    Damage(
      testDescription: "the sync word broken in frame 900",
      change: setBits(0x00, mask: 0xFF, frame: 900, byte: 0),
      expected: .noFrameHeader(offset: 900 * frameSize)),
    Damage(
      testDescription: "MPEG-2 in frame 3",
      change: setBits(0b0001_0000, mask: 0b0001_1000, frame: 3, byte: 1),
      expected: .wrongField(offset: 3 * frameSize, field: .version)),
    Damage(
      testDescription: "Layer II in frame 4",
      change: setBits(0b0000_0100, mask: 0b0000_0110, frame: 4, byte: 1),
      expected: .wrongField(offset: 4 * frameSize, field: .layer)),
    Damage(
      testDescription: "128 kbit/s, bitrate index 1001, in frame 5",
      change: setBits(0b1001_0000, mask: 0b1111_0000, frame: 5, byte: 2),
      expected: .wrongField(offset: 5 * frameSize, field: .bitrate)),
    Damage(
      testDescription: "44.1 kHz in frame 6",
      change: setBits(0b0000_0000, mask: 0b0000_1100, frame: 6, byte: 2),
      expected: .wrongField(offset: 6 * frameSize, field: .sampleRate)),
    Damage(
      testDescription: "stereo in frame 7",
      change: setBits(0b0000_0000, mask: 0b1100_0000, frame: 7, byte: 3),
      expected: .wrongField(offset: 7 * frameSize, field: .channelMode)),
    Damage(
      testDescription: "a CRC of zeros in frame 10, then main_data_begin 256",
      change: withCRC(frame: 10, crc: [0x00, 0x00], sideInfoStart: [0x80]),
      expected: .reservoirUsed(offset: 10 * frameSize, mainDataBegin: 256)),
  ]

  @Test(arguments: damages) func theWalkRefusesTheDamagedCopy(_ damage: Damage) throws {
    let damaged = damage.change([UInt8](try TestSound.bytes()))
    #expect(throws: damage.expected) { try walkFrames(damaged) }
  }

  @Test func theWalkRefusesNoBytesAtAll() {
    #expect(throws: FrameWalkError.empty) { try walkFrames([]) }
  }

  /// The CRC is no part of the side information: `main_data_begin` is read after it, so a CRC of
  /// ones before a `main_data_begin` of 0 is a good frame.
  @Test func theWalkReadsMainDataBeginAfterTheCRC() throws {
    let changed = withCRC(frame: 10, crc: [0xFF, 0xFF])([UInt8](try TestSound.bytes()))
    let frames = try walkFrames(changed)
    #expect(frames.count == 1_250)
    #expect(frames[10] == MP3Frame(offset: 10 * frameSize, hasCRC: true, mainDataBegin: 0))
    #expect(frames.filter(\.hasCRC).map(\.offset) == [10 * frameSize])
  }

  /// LAME fills the unused bits of a silent frame with its name, right after the side
  /// information; that word alone does not make a tag frame.
  @Test func theWordLAMEAfterTheSideInformationIsSound() throws {
    var changed = [UInt8](try TestSound.bytes())
    changed.replaceSubrange(21..<25, with: Array("LAME".utf8))
    #expect(try walkFrames(changed).count == 1_250)
  }
}
