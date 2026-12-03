import Foundation

/// The test sound is not where the build should have put it.
public enum TestSoundError: Error, Equatable {
  case resourceMissing
}

/// The test sound of the fake source: `Resources/scale.mp3`, 30 seconds of a rising scale in
/// 1,250 MP3 frames of 192 bytes, 240,000 bytes in all, with nothing but frames in the file.
/// `scripts/make-test-sound.sh` makes it. Spec E-02, "The test sound".
public enum TestSound {
  /// The bytes of `scale.mp3` as they are stored: the package copies the file without processing
  /// it.
  public static func bytes() throws -> Data {
    try bytes(in: .module)
  }

  /// The bytes of `scale.mp3` in the bundle; the tests hand in a bundle without it.
  static func bytes(in bundle: Bundle) throws -> Data {
    guard let url = bundle.url(forResource: "scale", withExtension: "mp3") else {
      throw TestSoundError.resourceMissing
    }
    return try Data(contentsOf: url)
  }
}
