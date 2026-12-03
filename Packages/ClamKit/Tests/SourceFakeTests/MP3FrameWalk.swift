/// A part of a frame header that the walk holds to one value.
enum HeaderField: Equatable, Sendable {
  case version
  case layer
  case bitrate
  case sampleRate
  case padding
  case channelMode
}

/// Why the walk refused the bytes. Every offset is the byte where the frame in question starts.
enum FrameWalkError: Error, Equatable {
  /// There are no bytes at all.
  case empty
  /// The bytes at the offset do not start with the sync word: an ID3 tag, a `TAG` or garbage.
  case noFrameHeader(offset: Int)
  /// The header at the offset has another value in the field.
  case wrongField(offset: Int, field: HeaderField)
  /// The frame at the offset has fewer bytes than a frame needs.
  case truncatedFrame(offset: Int, remaining: Int)
  /// The frame at the offset holds a Xing or Info tag, the LAME tag among them, instead of sound.
  case tagFrame(offset: Int, word: String)
  /// The frame at the offset takes a part of its sound from the frames before it.
  case reservoirUsed(offset: Int, mainDataBegin: Int)
}

/// One frame that the walk accepted.
struct MP3Frame: Equatable {
  let offset: Int
  /// True when a 16-bit CRC follows the header (the protection bit is 0).
  let hasCRC: Bool
  /// The first 9 bits of the side information.
  let mainDataBegin: Int
}

/// The frames of the test sound, MPEG-1 Layer III at 64 kbit/s, 48 kHz, mono, without padding,
/// are 144 * 64,000 / 48,000 = 192 bytes each.
let frameSize = 192

/// The side information of an MPEG-1 mono frame, in bytes.
private let sideInfoSize = 17

/// Walks the bytes from byte 0 to the end, frame after frame, and returns the frames. It accepts
/// only what spec E-02, "The test sound", says the file holds: nothing but frames of MPEG-1
/// Layer III, 64 kbit/s, 48 kHz, mono, no padding, none of them a Xing or Info frame, each with
/// `main_data_begin` 0. Anything else throws, at the first frame that breaks the rule.
func walkFrames(_ bytes: [UInt8]) throws(FrameWalkError) -> [MP3Frame] {
  guard !bytes.isEmpty else { throw .empty }
  var frames: [MP3Frame] = []
  var offset = 0
  while offset < bytes.count {
    let remaining = bytes.count - offset
    guard remaining >= 4 else { throw .truncatedFrame(offset: offset, remaining: remaining) }
    let header = bytes[offset..<offset + 4].reduce(UInt32(0)) { $0 << 8 | UInt32($1) }
    try checkHeader(header, at: offset)
    guard remaining >= frameSize else {
      throw .truncatedFrame(offset: offset, remaining: remaining)
    }
    let hasCRC = header >> 16 & 0x1 == 0
    let sideInfo = offset + 4 + (hasCRC ? 2 : 0)
    let tagStart = sideInfo + sideInfoSize
    let word = String(decoding: bytes[tagStart..<tagStart + 4], as: UTF8.self)
    if word == "Xing" || word == "Info" {
      throw .tagFrame(offset: offset, word: word)
    }
    let mainDataBegin = Int(bytes[sideInfo]) << 1 | Int(bytes[sideInfo + 1]) >> 7
    guard mainDataBegin == 0 else {
      throw .reservoirUsed(offset: offset, mainDataBegin: mainDataBegin)
    }
    frames.append(MP3Frame(offset: offset, hasCRC: hasCRC, mainDataBegin: mainDataBegin))
    offset += frameSize
  }
  return frames
}

/// The header, bit by bit: 11 bits of sync, 2 of version, 2 of layer, 1 of protection, 4 of
/// bitrate index, 2 of sample rate, 1 of padding, 1 private, 2 of channel mode, then the mode
/// extension, copyright, original and emphasis, which the walk does not hold.
private func checkHeader(_ header: UInt32, at offset: Int) throws(FrameWalkError) {
  guard header >> 21 == 0x7FF else { throw .noFrameHeader(offset: offset) }
  let fields: [(HeaderField, UInt32, UInt32)] = [
    (.version, header >> 19 & 0x3, 0b11),  // MPEG-1
    (.layer, header >> 17 & 0x3, 0b01),  // Layer III
    (.bitrate, header >> 12 & 0xF, 0b0101),  // 64 kbit/s
    (.sampleRate, header >> 10 & 0x3, 0b01),  // 48 kHz
    (.padding, header >> 9 & 0x1, 0),
    (.channelMode, header >> 6 & 0x3, 0b11),  // mono
  ]
  for (field, value, expected) in fields where value != expected {
    throw .wrongField(offset: offset, field: field)
  }
}
