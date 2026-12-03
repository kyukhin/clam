import Foundation
import SourceAPI
import Testing

/// Every identifier of the contract travels as a plain JSON string, its raw value, so the records
/// of the library hold `"fake:sound-check"` and never `{"rawValue":"fake:sound-check"}`.
/// Spec E-02, C1; `CONTRACTS.md`, "Declarations".
@Suite struct IdentifierCodingTests {
  /// Raw values with the parts a key or a ref can hold: a colon, a slash, a minus, quotes, a
  /// backslash, a letter outside ASCII and nothing at all.
  static let rawValues = [
    "fake",
    "fake:sound-check",
    "tg:-1001234567890/42",
    "s3:bucket/books/chapter 01.mp3",
    "with \"quotes\" and \\ backslash",
    "caf\u{E9}",
    "",
  ]

  @Test(arguments: rawValues) func sourceIDIsAPlainString(_ raw: String) throws {
    try expectPlainString(SourceID(rawValue: raw), raw)
  }

  @Test(arguments: rawValues) func collectionKeyIsAPlainString(_ raw: String) throws {
    try expectPlainString(CollectionKey(rawValue: raw), raw)
  }

  @Test(arguments: rawValues) func trackKeyIsAPlainString(_ raw: String) throws {
    try expectPlainString(TrackKey(rawValue: raw), raw)
  }

  @Test(arguments: rawValues) func collectionRefIsAPlainString(_ raw: String) throws {
    try expectPlainString(CollectionRef(rawValue: raw), raw)
  }

  @Test(arguments: rawValues) func trackRefIsAPlainString(_ raw: String) throws {
    try expectPlainString(TrackRef(rawValue: raw), raw)
  }

  @Test(arguments: rawValues) func trackRevisionIsAPlainString(_ raw: String) throws {
    try expectPlainString(TrackRevision(rawValue: raw), raw)
  }

  @Test func aSimpleIdentifierIsExactlyItsQuotedRawValue() throws {
    let data = try JSONEncoder().encode(TrackKey(rawValue: "fake:sound-check"))
    #expect(String(decoding: data, as: UTF8.self) == #""fake:sound-check""#)
  }

  @Test func anObjectWithTheKeyRawValueDecodesIntoNoIdentifier() {
    let object = Data(#"{"rawValue":"fake:sound-check"}"#.utf8)
    #expect(throws: DecodingError.self) { try JSONDecoder().decode(SourceID.self, from: object) }
    #expect(throws: DecodingError.self) {
      try JSONDecoder().decode(CollectionKey.self, from: object)
    }
    #expect(throws: DecodingError.self) { try JSONDecoder().decode(TrackKey.self, from: object) }
    #expect(throws: DecodingError.self) {
      try JSONDecoder().decode(CollectionRef.self, from: object)
    }
    #expect(throws: DecodingError.self) { try JSONDecoder().decode(TrackRef.self, from: object) }
    #expect(throws: DecodingError.self) {
      try JSONDecoder().decode(TrackRevision.self, from: object)
    }
  }

  @Test func aNumberOrNullDecodesIntoNoIdentifier() {
    for json in ["42", "null", "true", #"["fake"]"#] {
      let data = Data(json.utf8)
      #expect(throws: DecodingError.self) { try JSONDecoder().decode(TrackKey.self, from: data) }
      #expect(throws: DecodingError.self) {
        try JSONDecoder().decode(TrackRevision.self, from: data)
      }
    }
  }

  @Test func insideAnotherValueAnIdentifierIsAPlainStringToo() throws {
    let encoder = JSONEncoder()
    encoder.outputFormatting = .sortedKeys
    let keys = [TrackKey(rawValue: "fake:a"), TrackKey(rawValue: "fake:b")]
    let record = ["collection": CollectionKey(rawValue: "fake:sound-check")]

    #expect(try encoder.encode(keys) == encoder.encode(["fake:a", "fake:b"]))
    #expect(try encoder.encode(record) == encoder.encode(["collection": "fake:sound-check"]))
    #expect(try JSONDecoder().decode([TrackKey].self, from: encoder.encode(keys)) == keys)
    #expect(
      try JSONDecoder().decode([String: CollectionKey].self, from: encoder.encode(record))
        == record)
  }

  /// The identifier encodes to the JSON of its raw value as a string, and the JSON of the raw
  /// value decodes back to an identifier equal to it.
  private func expectPlainString<ID>(_ identifier: ID, _ raw: String) throws
  where ID: RawRepresentable & Codable & Equatable, ID.RawValue == String {
    #expect(identifier.rawValue == raw)

    let encoded = try JSONEncoder().encode(identifier)
    #expect(encoded == (try JSONEncoder().encode(raw)))
    #expect(try JSONDecoder().decode(String.self, from: encoded) == raw)

    let decoded = try JSONDecoder().decode(ID.self, from: JSONEncoder().encode(raw))
    #expect(decoded == identifier)
    #expect(decoded.rawValue == raw)
  }
}
