# Contracts

> Status: in force since 2026-12-02, when kyukhin accepted ADR-0003 and ADR-0004 · Updated: 2026-12-06

The contracts between the modules of Clam. This file is the reference: the
declarations and the rules. The reasons are in the ADRs: ADR-0003 (the source
contract) and ADR-0004 (track identity and positions). A change of a
declaration or of a rule here is a change of the source contract: a new ADR
and a kyukhin gate (CLAUDE.md, "When to stop and wait for kyukhin", item 2).

The declarations of the source contract are in code, in the module
`SourceAPI` (`Packages/ClamKit/Sources/SourceAPI/`). The fake source,
`FakeSource` in `SourceFake`, implements them. `ContractSuite` holds the
sixteen cases of "The contract suite", and the fake source passes every case
in the regular checks. The stream adapter of `PlayerCore` feeds `AVPlayer`
from a `MediaStream`. Their spec is `docs/specs/E-02-source-contract.md`.
Nothing of "Positions" is in code.

## Words

| Word | Meaning |
|---|---|
| Storage | Where the files lie: Telegram, an S3 bucket, a WebDAV server |
| Source | The module that reaches one kind of storage under one account, behind `MediaSource` |
| Collection | What the user adds as one thing: a book, later an album. In Telegram a channel, in S3 a prefix |
| Track | One audio file of a collection: a chapter |
| Locator | The text the user gives to add a collection: a link, an address |
| Key | The lasting identity of a collection or a track. Positions are bound to it |
| Ref | What the source needs to find a collection or a track again |
| Revision | The version of a track's bytes |
| Stream | One opened track: its size, its revision and its bytes by offset |

## The source contract: `MediaSource`

Module `SourceAPI`. It imports Foundation and nothing else (ADR-0002).

### Declarations

Every struct has a public memberwise initializer. `CollectionKey`, `TrackKey`,
`CollectionRef`, `TrackRef` and `TrackRevision` have the shape of `SourceID`.

```swift
public struct SourceID: RawRepresentable, Hashable, Sendable, Codable {
    public let rawValue: String
    public init(rawValue: String)
}

public struct MediaCollection: Hashable, Sendable {
    public let key: CollectionKey
    public let ref: CollectionRef
    public let title: String
    public let trackCount: Int?
}

public struct MediaTrack: Hashable, Sendable {
    public let key: TrackKey
    public let ref: TrackRef
    public let revision: TrackRevision
    public let title: String
    public let fileName: String?
    public let mimeType: String?
    public let byteSize: Int64?
    public let duration: Duration?
}

public struct SourceCapabilities: Hashable, Sendable {
    public let listsCollections: Bool
}

public enum SourceState: Hashable, Sendable {
    case starting
    case ready
    case needsAuthorization(AuthForm)
}

public struct AuthForm: Hashable, Sendable, Identifiable {
    public let id: String
    public let fields: [AuthField]
}

public struct AuthField: Hashable, Sendable {
    public let kind: AuthFieldKind
    public let detail: String?
}

public enum AuthFieldKind: String, Hashable, Sendable, CaseIterable {
    case phoneNumber
    case oneTimeCode
    case password
}

public enum SourceError: Error, Hashable, Sendable {
    case unsupportedLocator
    case notFound
    case accessDenied
    case authorizationRequired
    case rejected(AuthFieldKind)
    case rateLimited(retryAfter: Duration?)
    case network
    case contentChanged
    case invalidRequest
    case cancelled
    case failed(code: String)
}

public protocol MediaSource: Sendable {
    var id: SourceID { get }
    var capabilities: SourceCapabilities { get }

    func states() -> AsyncStream<SourceState>
    func submit(_ answers: [AuthFieldKind: String], to form: AuthForm.ID) async throws(SourceError)
    func signOut() async throws(SourceError)

    func collection(at locator: String) async throws(SourceError) -> MediaCollection
    func collection(_ ref: CollectionRef) async throws(SourceError) -> MediaCollection
    func collections() async throws(SourceError) -> [MediaCollection]
    func tracks(in collection: CollectionRef) async throws(SourceError) -> [MediaTrack]

    func open(_ track: TrackRef) async throws(SourceError) -> any MediaStream
}

public protocol MediaStream: Sendable {
    var size: Int64 { get }
    var revision: TrackRevision { get }
    var mimeType: String? { get }

    func read(at offset: Int64, maxLength: Int) async throws(SourceError) -> Data
}
```

`SourceID` names a connected source in the records of the library: the app
target gives it (`fake`, `telegram`). Another implementation that reaches the
same storage for the same user takes the same `SourceID`, so the library does
not change when access to Telegram moves to a gateway (invariant 2).

`AuthFieldKind` holds the three kinds of the sign-in that PRD §9 describes.
It is not all a storage can ask: Telegram has states of sign-in that these
three do not answer (ADR-0003, V8 and the check). A new kind is a new case,
added by the ADR of the source that needs it.

### Rules

The last column says what holds a rule: **suite** is a case of the contract
suite (below), **compiler** is the type system, **source** is the tests of
each source module, **review** is QA and the review of a pull request.

General:

| No. | Rule | Held by |
|---|---|---|
| MS-1 | Any method of a source or of a stream may be called from any task, at the same time as any other call | suite, review |
| MS-2 | A call ends with a value or with a `SourceError`. Nothing else is thrown | compiler |
| MS-3 | A call does not wait for the network without end: when the storage cannot be reached, it throws `network` within 30 seconds | source |
| MS-4 | A call made from a cancelled task throws `cancelled` and does not touch the storage. A call whose task is cancelled while it waits throws `cancelled` as soon as the source can stop | suite (the first sentence), source |
| MS-5 | A source returns no text made for the user (ADR-0002, rule 5). `title`, `fileName` and `AuthField.detail` are data of the storage and pass unchanged. The code of `failed(code:)` is for the log: ASCII letters, digits and `-` | review |
| MS-6 | No secret leaves a source: a key, a ref, a revision, a title and an error code hold no token, no password, no presigned or expiring link and no session id. Secrets enter a source only when the app target creates it and as answers to a form; the source stores them itself, in the Keychain or in a directory the app target hands it | source, review |

State and authorization:

| No. | Rule | Held by |
|---|---|---|
| MS-7 | Every call of `states()` returns a new stream. It yields the current state at once and then every change, in order | suite |
| MS-8 | `starting` ends without the network: the source decides between `ready` and `needsAuthorization` from what is stored on the phone. A content call made during `starting` waits for that decision | source |
| MS-9 | While the state is `needsAuthorization`, every content call (`collection`, `collections`, `tracks`, `open`, `read`) throws `authorizationRequired` | suite, with the sign-in script |
| MS-10 | A form has at most one field of a kind. `submit` answers the form whose id it names: if that form is not the current one, or a field has no answer, it throws `invalidRequest`. A wrong value throws `rejected` with the kind of the field, and the form stays current. After an accepted answer the state changes: to the next form or to `ready` | suite, with the sign-in script |
| MS-11 | `signOut()` ends the session at the storage and deletes what the source stored on the phone for it; the state becomes `needsAuthorization`. A session that was ended elsewhere is reported the same way. In a source that never asks for authorization `signOut()` does nothing | suite, with the sign-in script; source |

Collections:

| No. | Rule | Held by |
|---|---|---|
| MS-12 | `collection(at:)` takes the text the user gave. It throws `unsupportedLocator` when the text is not an address of this storage, `notFound` when nothing is there, `accessDenied` when the account may not read it. It changes nothing in the storage or in the account: it joins nothing and subscribes to nothing | suite, review |
| MS-13 | `collection(_:)` returns the collection as it is now: the same key, the current title, the current ref | suite |
| MS-14 | `collections()` returns what the account holds when `capabilities.listsCollections` is true, and throws `invalidRequest` when it is false | suite |
| MS-15 | `trackCount` is what the storage tells without a listing, or nil. The count of `tracks(in:)` decides | review |

Tracks:

| No. | Rule | Held by |
|---|---|---|
| MS-16 | `tracks(in:)` returns every audio file of the collection as the storage shows it at that moment, or throws. It never returns a part of the list. A collection without audio is an empty list. A collection that is gone is `notFound` | suite |
| MS-17 | The list is in the order of the storage; the ADR of each source says what that order is. Any other order, the "by file name" of PRD M3 among them, is made above the contract | suite |
| MS-18 | A track is a file that the storage marks as audio, or whose MIME type or file name says audio. A source does not decide whether Clam can play it | source |
| MS-19 | `title` is not empty: the title the storage holds for the file, and without one `fileName` without its extension. `fileName`, `mimeType`, `byteSize` and `duration` are what the storage tells without opening the file, or nil | suite (the title), source |

Reading:

| No. | Rule | Held by |
|---|---|---|
| MS-20 | `open(_:)` asks the storage: `size`, `revision` and `mimeType` of the stream are those of the file at that moment. A track that is gone is `notFound` | suite |
| MS-21 | `read(at:maxLength:)` returns at least 1 and at most `maxLength` bytes of the file, starting at `offset`. It may return fewer than asked. At `offset == size` it returns empty data | suite |
| MS-22 | `offset < 0`, `offset > size` or `maxLength < 1` throws `invalidRequest` | suite |
| MS-23 | Reads are independent: in any order, overlapping, at the same time. The same range read twice gives the same bytes | suite |
| MS-24 | Every byte a stream returns belongs to the revision the stream reports. When the storage no longer serves that revision, `read` throws `contentChanged` | suite, with the replace hook |
| MS-25 | A read fetches what covers its range and what the source chooses to read ahead, never the whole file first | source |
| MS-26 | A stream holds nothing the caller has to release: there is no `close`. When the last reference to a stream is dropped, the source may stop the work it started for it | review |

Identity (ADR-0004):

| No. | Rule | Held by |
|---|---|---|
| ID-1 | The same item has the same key: in every call, after a restart, after signing out and in, on another device, under another account that sees the item, and through every implementation that reaches the same storage | suite (two listings, two instances), source |
| ID-2 | Different items have different keys, across all sources of one library. A key starts with the name of its kind of storage and a colon: `fake:`, `tg:`, `s3:` | suite |
| ID-3 | A key is built only from identifiers the storage keeps for the place of the item for as long as the item stays there. Never from an id of a session or of a device, a token, a presigned or expiring link, a local path, a place in a list or a title | source, review |
| ID-4 | A key does not change when the bytes of the file are replaced in place, when its title or tags change, or when the order changes | suite, with the replace hook |
| ID-5 | The revision changes when the bytes of the file change, and only then, as far as the storage can tell. For a storage without a version mark the source builds one from the size and the modification time | suite, with the replace hook |
| ID-6 | A ref is valid after a restart and after a restore from a backup; it holds no secret and nothing that expires. It may differ between two listings: the caller keeps the newest, matched by key. Implementations that reach the same storage accept each other's refs | suite (two instances), source |
| ID-7 | Keys, refs and revisions are opaque outside their source: other modules compare and store them and never read into them | review |

### Errors

| Case | When | What the caller does |
|---|---|---|
| `unsupportedLocator` | `collection(at:)`: the text is not an address of this storage | Asks the next source; when none is left, the link is not recognized (PRD M2) |
| `notFound` | The collection or the track is not in the storage | Adding: nothing is behind the link. A known book: it is marked unavailable; its positions stay (PRD §10) |
| `accessDenied` | It exists, and the account may not read it | The link gives no access (PRD M2) |
| `authorizationRequired` | A content call while the source is not signed in | Shows the form of `states()` |
| `rejected(kind)` | `submit`: the value of this field is wrong | Tells the user which field is wrong; the form stays |
| `rateLimited(retryAfter:)` | The storage asks to wait | Does not repeat the call before `retryAfter`; with nil it waits 5 seconds first and doubles the wait at every repeat |
| `network` | The storage cannot be reached | Keeps what it has; repeats when the system reports the network again, or on the user's action |
| `contentChanged` | `read`: the storage no longer serves the revision of the stream | Drops the stream and what it kept of that revision, and opens the track again |
| `invalidRequest` | The caller broke a rule: a range outside the file, `collections()` without the capability, an answer to a form that is not current | A bug of ours: logged, never shown as the user's mistake |
| `cancelled` | The task of the call was cancelled | Nothing |
| `failed(code:)` | Anything else | A general failure; the code goes to the log; a repeat only on the user's action |

### Not in the contract

- Another order of tracks: the library makes it (MS-17).
- Whether a format can be played: the player decides (MS-18).
- Keeping a book on the phone for offline: built above `open` and `read`;
  E-18 designs it.
- Notice of changes: the library calls `tracks(in:)` again and compares by
  key.
- Covers, descriptions, search inside a storage, writing to a storage.
- A link for the player to fetch by itself: a source hands out bytes, never
  a URL.
- The look of anything. A form names the kinds of its fields; how the screen
  that shows it looks is the designer's page, approved by kyukhin (the
  section "Design" that #62 adds to `CLAUDE.md`).

### The contract suite

Module `ContractSuite`, next to `SourceAPI`. Only test targets depend on it.
It holds the list `MediaSourceContract.cases`. A case has a name, takes a
fixture and throws a `ContractViolation` that names the rule it found broken.
The test target of a source runs the whole list through one parameterized
test, so a failed case shows by its name.

A fixture is what the test target of a source knows about its test storage:

- a function that makes a source that is `ready`; called twice, it gives a
  second instance over the same storage;
- the name of the kind of storage, with which every key starts;
- a locator, with the title and the tracks expected behind it, in the order
  of the storage: title, file name, size;
- the whole content of one of these tracks;
- a text that is no locator of this storage; and, each of the right form
  with nothing behind it, a locator, a collection ref and a track ref;
- optional, each with the cases that need it: a locator of a collection
  without audio; a hook that replaces the bytes of the sample track in the
  storage; a sign-in script (the forms expected, an answer for each, one
  wrong answer).

| Case | Rules |
|---|---|
| Every caller of `states()` gets the current state at once | MS-7 |
| The locator resolves to the same key every time, and `collection(_:)` accepts its ref | MS-12, MS-13, ID-1 |
| A text that is no locator; a locator with nothing behind it | MS-12 |
| `collections()` follows the capability | MS-14 |
| The tracks are the expected ones, complete, in the order of the storage, with titles | MS-16, MS-17, MS-19 |
| Keys are unique, and equal in a second listing and in a second instance | ID-1, ID-2 |
| A second instance accepts the refs of the first | ID-6 |
| `open` reports the size of the file and the revision of the listing | MS-20 |
| Reading from the first byte to the last gives the file | MS-21 |
| Reads at chosen offsets, in any order and at the same time, give the right bytes | MS-1, MS-23 |
| A range outside the file | MS-22 |
| A collection and a track that are gone | MS-16, MS-20 |
| A call from a cancelled task | MS-4 |
| A collection without audio (optional) | MS-16 |
| The file is replaced (optional) | MS-24, ID-4, ID-5 |
| The sign-in script (optional) | MS-9, MS-10, MS-11 |

`SourceFake` runs every case, the optional ones included, in the regular
checks. A source that needs a real storage runs the suite by hand, with what
it needs taken from the environment and never from a file of the repository;
its spec says how.

## Positions

Module `PositionStore` (ADR-0002); decided by ADR-0004. Its Swift interface
comes with E-13. What is fixed now:

| No. | Rule |
|---|---|
| PS-1 | One position for a collection: the track and the place in it. A row holds the collection key, the track key, the offset in whole milliseconds of playing time from the start of the track, the revision of the track, the duration of the track if known, and the time of the write in UTC milliseconds |
| PS-2 | The time of the write never goes back for a row: it is the later of the clock and the previous value plus 1 |
| PS-3 | While sound plays, at most 3 seconds pass between two writes. A write also follows at once: a pause, the start of an interruption, the loss of the output route, the end of a seek, a change of the track or of the collection, the end of the collection, the app going to the background, the app being terminated, and a failure of the player |
| PS-4 | A write is one transaction that is on the disk before the write is reported as done |
| PS-5 | Only `ListeningCore` writes and reads the store. `Feature…` and `CarPlayUI` get positions from `ListeningCore` and do not import `PositionStore` |
| PS-6 | A row is never deleted because the storage changed: not when a track is replaced, not when a track or a collection is gone |
| PS-7 | A track with another revision than the row holds keeps the offset if the offset is inside the new duration, and starts from 0 if not. A track that is gone is looked for by its revision among the tracks of the same collection; what the user sees when it is not found is the spec of E-13 |
| PS-8 | The store knows no source and no player: keys and revisions are opaque strings to it (ID-7) |

## History

- 2026-11-29: proposed with ADR-0003 and ADR-0004.
- 2026-11-30: before kyukhin's first reading; no declaration and no rule
  changes. "Not in the contract" says that the look of a screen is the
  designer's, after kyukhin's decision of that day on design; the errors
  table says "tells the user which field is wrong" where it said "marks the
  field".
- 2026-11-30, after QA's check 1 (`docs/qa/0007.md`); no declaration and no
  rule changes. B1: a paragraph under "Declarations" says that the three
  kinds of `AuthFieldKind` are not all Telegram can ask. N1: the pointer to
  the design rules names the section that #62 adds to `CLAUDE.md`.
- 2026-12-02: in force. kyukhin accepted ADR-0003 and ADR-0004 and approved
  the spec of E-02 with them. His words, translated: "I am OK with the doc",
  said while the spec of E-09 was being approved; asked whether that meant
  the edit of the milestone or the E-02 documents of pull request #74, "I
  already said I'm OK"; and to "the milestone / E-02 / both", "both", which
  the dispatcher read as the approval of the E-02 documents. No declaration
  and no rule changes. What the two ADRs change in the table of ADR-0002 is
  edited there later, together with the data of the boundary check, because
  the tool tests of the check compare the table with that data (ADR-0003
  and ADR-0004, "What this changes in ADR-0002"). Nothing in this file
  depends on that moment.
- 2026-12-03: #99 puts "Declarations" into code, in `SourceAPI`; the
  sentence under the title says so instead of "Nothing of this is in code
  yet". No declaration and no rule changes.
- 2026-12-06: the paragraph under the title said that nothing implements the
  declarations. It also said that the contract suite, the fake source and
  the first part of the player are still to come. Tickets #101 to #107 of
  E-02 built them, and the paragraph now says so. No declaration and no rule
  changes.
