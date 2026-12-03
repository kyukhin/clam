import Foundation
import SourceAPI
import Testing

/// The values of `SourceAPI` hold what they are made with, compare by every property, and their
/// enums have the cases of `CONTRACTS.md`, "Declarations", and no other: the switches below have
/// no `default`, so a case more or less fails the build of this target. Spec E-02, C1.
@Suite struct DeclarationTests {
  @Test func aTrackKeepsEveryValueItIsMadeWith() {
    let track = MediaTrack(
      key: TrackKey(rawValue: "fake:sound-check/1"), ref: TrackRef(rawValue: "sound-check/1"),
      revision: TrackRevision(rawValue: "240000"), title: "Rising scale", fileName: "scale.mp3",
      mimeType: "audio/mpeg", byteSize: 240_000, duration: .seconds(30))

    #expect(track.key.rawValue == "fake:sound-check/1")
    #expect(track.ref.rawValue == "sound-check/1")
    #expect(track.revision.rawValue == "240000")
    #expect(track.title == "Rising scale")
    #expect(track.fileName == "scale.mp3")
    #expect(track.mimeType == "audio/mpeg")
    #expect(track.byteSize == 240_000)
    #expect(track.duration == .seconds(30))
  }

  @Test func aTrackHoldsNilWhereTheStorageTellsNothing() {
    let track = MediaTrack(
      key: TrackKey(rawValue: "k"), ref: TrackRef(rawValue: "r"),
      revision: TrackRevision(rawValue: "v"), title: "t", fileName: nil, mimeType: nil,
      byteSize: nil, duration: nil)

    #expect(track.fileName == nil)
    #expect(track.mimeType == nil)
    #expect(track.byteSize == nil)
    #expect(track.duration == nil)
  }

  @Test func tracksDifferWhenAnyPropertyDiffers() {
    let base = MediaTrack(
      key: TrackKey(rawValue: "k"), ref: TrackRef(rawValue: "r"),
      revision: TrackRevision(rawValue: "v1"), title: "t", fileName: "f.mp3", mimeType: nil,
      byteSize: 1, duration: nil)
    let sameValues = MediaTrack(
      key: TrackKey(rawValue: "k"), ref: TrackRef(rawValue: "r"),
      revision: TrackRevision(rawValue: "v1"), title: "t", fileName: "f.mp3", mimeType: nil,
      byteSize: 1, duration: nil)
    let otherRevision = MediaTrack(
      key: TrackKey(rawValue: "k"), ref: TrackRef(rawValue: "r"),
      revision: TrackRevision(rawValue: "v2"), title: "t", fileName: "f.mp3", mimeType: nil,
      byteSize: 1, duration: nil)

    #expect(base == sameValues)
    #expect(Set([base, sameValues]).count == 1)
    #expect(base != otherRevision)
  }

  @Test func aCollectionKeepsEveryValueItIsMadeWith() {
    let collection = MediaCollection(
      key: CollectionKey(rawValue: "fake:twelve-hours"), ref: CollectionRef(rawValue: "twelve"),
      title: "Twelve hours", trackCount: nil)

    #expect(collection.key.rawValue == "fake:twelve-hours")
    #expect(collection.ref.rawValue == "twelve")
    #expect(collection.title == "Twelve hours")
    #expect(collection.trackCount == nil)
    #expect(
      collection
        != MediaCollection(
          key: collection.key, ref: collection.ref, title: collection.title, trackCount: 1))
  }

  @Test func identifiersCompareByTheirRawValue() {
    #expect(TrackKey(rawValue: "fake:a") == TrackKey(rawValue: "fake:a"))
    #expect(TrackKey(rawValue: "fake:a") != TrackKey(rawValue: "fake:b"))
    #expect(Set([SourceID(rawValue: "fake"), SourceID(rawValue: "fake")]).count == 1)
    #expect(SourceID(rawValue: "telegram").rawValue == "telegram")
  }

  @Test func capabilitiesKeepTheirFlag() {
    #expect(SourceCapabilities(listsCollections: true).listsCollections)
    #expect(!SourceCapabilities(listsCollections: false).listsCollections)
    #expect(
      SourceCapabilities(listsCollections: true) != SourceCapabilities(listsCollections: false))
  }

  @Test func aFormIsIdentifiedByItsIDAndHoldsItsFieldsInOrder() {
    let fields = [
      AuthField(kind: .password, detail: "hint"), AuthField(kind: .phoneNumber, detail: nil),
    ]
    let form = AuthForm(id: "password-1", fields: fields)
    let id: AuthForm.ID = "password-1"

    #expect(form.id == id)
    #expect(form.fields == fields)
    #expect(form.fields.map(\.kind) == [.password, .phoneNumber])
    #expect(form.fields.map(\.detail) == ["hint", nil])
    #expect(form != AuthForm(id: "password-2", fields: fields))
  }

  @Test func theFieldKindsAreTheThreeOfTheContractWithTheirNamesAsRawValues() {
    #expect(AuthFieldKind.allCases == [.phoneNumber, .oneTimeCode, .password])
    #expect(AuthFieldKind.allCases.map(\.rawValue) == ["phoneNumber", "oneTimeCode", "password"])
    #expect(AuthFieldKind(rawValue: "email") == nil)
  }

  @Test func theStatesAreTheThreeOfTheContract() {
    let form = AuthForm(id: "f", fields: [AuthField(kind: .oneTimeCode, detail: nil)])
    let states: [SourceState] = [.starting, .ready, .needsAuthorization(form)]

    #expect(states.map(Self.name) == ["starting", "ready", "needsAuthorization"])
    #expect(SourceState.needsAuthorization(form) == .needsAuthorization(form))
    #expect(
      SourceState.needsAuthorization(form)
        != .needsAuthorization(AuthForm(id: "g", fields: form.fields)))
  }

  @Test func theErrorsAreTheElevenOfTheContract() {
    #expect(
      ContractUsabilityTests.errors.map(Self.name)
        == [
          "unsupportedLocator", "notFound", "accessDenied", "authorizationRequired", "rejected",
          "rateLimited", "rateLimited", "network", "contentChanged", "invalidRequest",
          "cancelled", "failed",
        ])
    #expect(Set(ContractUsabilityTests.errors.map(Self.name)).count == 11)
  }

  @Test func errorsCompareByTheirValues() {
    #expect(SourceError.rejected(.password) != .rejected(.oneTimeCode))
    #expect(SourceError.rateLimited(retryAfter: nil) != .rateLimited(retryAfter: .seconds(1)))
    #expect(SourceError.failed(code: "a-1") == .failed(code: "a-1"))
    #expect(SourceError.failed(code: "a-1") != .failed(code: "a-2"))
    #expect(Set(ContractUsabilityTests.errors).count == ContractUsabilityTests.errors.count)
  }

  private static func name(_ state: SourceState) -> String {
    switch state {
    case .starting: "starting"
    case .ready: "ready"
    case .needsAuthorization: "needsAuthorization"
    }
  }

  private static func name(_ error: SourceError) -> String {
    switch error {
    case .unsupportedLocator: "unsupportedLocator"
    case .notFound: "notFound"
    case .accessDenied: "accessDenied"
    case .authorizationRequired: "authorizationRequired"
    case .rejected: "rejected"
    case .rateLimited: "rateLimited"
    case .network: "network"
    case .contentChanged: "contentChanged"
    case .invalidRequest: "invalidRequest"
    case .cancelled: "cancelled"
    case .failed: "failed"
    }
  }
}
