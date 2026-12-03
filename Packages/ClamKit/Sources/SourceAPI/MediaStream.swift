import Foundation

/// One opened track: its size, its revision and its bytes by offset. There is nothing to close
/// (MS-26). The rules are MS-20 to MS-26 of `docs/architecture/CONTRACTS.md`.
public protocol MediaStream: Sendable {
  /// The size of the file in bytes when it was opened (MS-20).
  var size: Int64 { get }
  /// The revision every byte of the stream belongs to (MS-20, MS-24).
  var revision: TrackRevision { get }
  /// The MIME type of the file when it was opened, or nil (MS-20).
  var mimeType: String? { get }

  /// Bytes of the file from `offset`, at most `maxLength` of them (MS-21 to MS-25).
  func read(at offset: Int64, maxLength: Int) async throws(SourceError) -> Data
}
