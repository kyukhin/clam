#!/bin/bash
# Writes the test sound of the fake source again from nothing:
# Packages/ClamKit/Sources/SourceFake/Resources/scale.mp3, or the path given as the one argument.
#
# The content: three times the eight notes of the C major scale from C4 (261.63 Hz) to C5
# (523.25 Hz), one second each, a sine at a quarter of full scale with a fade of 20 ms at both
# ends of a note, then two seconds of silence; 48 kHz, mono, 16 bits. 30 seconds in all.
#
# The steps: Swift computes the samples into a WAV file; LAME encodes them as MPEG-1 Layer III,
# 64 kbit/s constant, mono, without the bit reservoir and without the LAME tag
# (`--cbr -b 64 -m m --nores -t`); Swift then keeps the first 1,250 frames of the stream and
# nothing else: no ID3 tag at either end, no Xing, Info or LAME frame. Each frame is 192 bytes, so
# the file is 240,000 bytes. The encoder delay shifts the content by a few milliseconds, and the
# cut drops the end of the last silence.
#
# The one tool to install is LAME (https://lame.sourceforge.io; `brew install lame`). Everything
# else comes with macOS and Xcode. No check and no `make` target runs this script: the checks read
# the stored file. LAME is no dependency of the app or of the build.
#
# Spec: docs/specs/E-02-source-contract.md, "The test sound".
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
output="${1:-$root/Packages/ClamKit/Sources/SourceFake/Resources/scale.mp3}"

if ! command -v lame >/dev/null 2>&1; then
  echo "make-test-sound.sh: LAME is not on the path; install it (brew install lame) and run again" >&2
  exit 2
fi

work="$(mktemp -d "${TMPDIR:-/tmp}/make-test-sound.XXXXXX")"
trap 'rm -rf "$work"' EXIT

cat >"$work/tool.swift" <<'SWIFT'
import Foundation

let rate = 48_000
let level = 0.25
let fadeSamples = rate * 20 / 1_000
let notes = [261.63, 293.66, 329.63, 349.23, 392.00, 440.00, 493.88, 523.25]
let repeats = 3
let silenceSeconds = 2

let frameCount = 1_250
let frameSize = 192
// Side information of an MPEG-1 mono frame, in bytes; it follows the header and the CRC.
let sideInfoSize = 17

func fail(_ message: String) -> Never {
  FileHandle.standardError.write(Data("make-test-sound.sh: \(message)\n".utf8))
  exit(1)
}

func appendLittleEndian<T: FixedWidthInteger>(_ value: T, to data: inout Data) {
  withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) }
}

/// The 16-bit samples of the whole sound.
func samples() -> [Int16] {
  var result: [Int16] = []
  for _ in 0..<repeats {
    for frequency in notes {
      for index in 0..<rate {
        let fadeIn = Double(index) / Double(fadeSamples)
        let fadeOut = Double(rate - 1 - index) / Double(fadeSamples)
        let gain = min(1, fadeIn, fadeOut)
        let value = level * gain * sin(2 * Double.pi * frequency * Double(index) / Double(rate))
        result.append(Int16((value * Double(Int16.max)).rounded()))
      }
    }
    result.append(contentsOf: repeatElement(0, count: rate * silenceSeconds))
  }
  return result
}

func writeWAV(to path: String) {
  let pcm = samples()
  let dataSize = UInt32(pcm.count * 2)
  var wav = Data()
  wav.append(contentsOf: Array("RIFF".utf8))
  appendLittleEndian(UInt32(36) + dataSize, to: &wav)
  wav.append(contentsOf: Array("WAVEfmt ".utf8))
  appendLittleEndian(UInt32(16), to: &wav)
  appendLittleEndian(UInt16(1), to: &wav)  // PCM
  appendLittleEndian(UInt16(1), to: &wav)  // one channel
  appendLittleEndian(UInt32(rate), to: &wav)
  appendLittleEndian(UInt32(rate * 2), to: &wav)
  appendLittleEndian(UInt16(2), to: &wav)
  appendLittleEndian(UInt16(16), to: &wav)
  wav.append(contentsOf: Array("data".utf8))
  appendLittleEndian(dataSize, to: &wav)
  for sample in pcm { appendLittleEndian(sample, to: &wav) }
  guard FileManager.default.createFile(atPath: path, contents: wav) else {
    fail("cannot write \(path)")
  }
}

/// True for the header of a frame of the test sound: MPEG-1, Layer III, 64 kbit/s, 48 kHz, no
/// padding, mono.
func isFrameHeader(_ bytes: [UInt8], at offset: Int) -> Bool {
  guard offset + 4 <= bytes.count else { return false }
  return bytes[offset] == 0xFF && bytes[offset + 1] & 0xFE == 0xFA
    && bytes[offset + 2] & 0xFE == 0x54 && bytes[offset + 3] & 0xC0 == 0xC0
}

/// True for a frame that holds a Xing or Info tag instead of sound; the LAME tag is a part of such
/// a frame. The word follows the side information. A frame of sound can hold the word "LAME"
/// there: LAME fills the unused bits of a frame, which in a silent frame start right after the
/// side information, with its name and version. So "LAME" alone does not mark a tag frame.
func isTagFrame(_ bytes: [UInt8], at offset: Int) -> Bool {
  let hasCRC = bytes[offset + 1] & 0x01 == 0
  let start = offset + 4 + (hasCRC ? 2 : 0) + sideInfoSize
  let word = String(decoding: bytes[start..<start + 4], as: UTF8.self)
  return word == "Xing" || word == "Info"
}

/// The first 9 bits of the side information.
func mainDataBegin(_ bytes: [UInt8], at offset: Int) -> Int {
  let hasCRC = bytes[offset + 1] & 0x01 == 0
  let start = offset + 4 + (hasCRC ? 2 : 0)
  return Int(bytes[start]) << 1 | Int(bytes[start + 1]) >> 7
}

func keepFrames(from input: String, to output: String) {
  guard let data = FileManager.default.contents(atPath: input) else { fail("cannot read \(input)") }
  let bytes = [UInt8](data)
  var offset = 0
  // An ID3v2 tag: "ID3", version, flags, then the size in four 7-bit bytes.
  if bytes.count >= 10, bytes[0..<3].elementsEqual(Array("ID3".utf8)) {
    let size = bytes[6..<10].reduce(0) { $0 << 7 | Int($1 & 0x7F) }
    offset = 10 + size
  }
  var frames = Data()
  var kept = 0
  while kept < frameCount {
    guard offset + frameSize <= bytes.count else {
      fail("LAME wrote \(kept) frames of sound; \(frameCount) are needed")
    }
    guard isFrameHeader(bytes, at: offset) else {
      fail("byte \(offset) of the LAME output is not a frame of the test sound")
    }
    if isTagFrame(bytes, at: offset) {
      offset += frameSize
      continue
    }
    guard mainDataBegin(bytes, at: offset) == 0 else {
      fail("the frame at byte \(offset) uses the bit reservoir")
    }
    frames.append(contentsOf: bytes[offset..<offset + frameSize])
    offset += frameSize
    kept += 1
  }
  guard FileManager.default.createFile(atPath: output, contents: frames) else {
    fail("cannot write \(output)")
  }
}

let arguments = CommandLine.arguments
switch arguments.count > 1 ? arguments[1] : "" {
case "wav" where arguments.count == 3: writeWAV(to: arguments[2])
case "frames" where arguments.count == 4: keepFrames(from: arguments[2], to: arguments[3])
default: fail("usage: tool.swift wav <out.wav> | frames <in.mp3> <out.mp3>")
}
SWIFT

xcrun swift "$work/tool.swift" wav "$work/scale.wav"
lame --cbr -b 64 -m m --nores -t "$work/scale.wav" "$work/lame.mp3"
xcrun swift "$work/tool.swift" frames "$work/lame.mp3" "$work/scale.mp3"

mkdir -p "$(dirname "$output")"
mv "$work/scale.mp3" "$output"
echo "Wrote $output: $(stat -f %z "$output") bytes"
