# ADR-0003: A source finds collections, lists their tracks and serves the bytes of an opened track by offset, behind one Swift protocol with typed errors

Status: accepted (2026-12-02)
Needs the kyukhin gate: yes (fixes the source contract; changes ADR-0002 in two places: the Contract layer gets a second module, `ContractSuite`, and rule 7 lets the tests of `Packages/SourceTelegram` depend on it)

## Context

- Invariant 1 in CLAUDE.md: the player, the library and the position store
  know nothing about Telegram; every storage works through `MediaSource`.
  Invariant 2: access to Telegram can move from the phone to a gateway.
- PRD §8: a second source requires no change in the player, the library and
  the position store.
- `2026-11-27 (kyukhin)`, PRD Q2: "a link to the channel with the book is
  given". A book gets into the library by a link (PRD M2), and Clam ships no
  catalog and no search for channels (PRD §3).
- PRD M3: chapters go as in the source, with a switch to the order "by file
  name". PRD §10: seeking in a 12-hour file without downloading it; a book
  that is gone from the source keeps its position.
- ADR-0001: Swift in language mode 6; `AVPlayer` fed through
  `AVAssetResourceLoaderDelegate`; assumption A3, that this path plays and
  seeks MP3, is unproven.
- ADR-0002: `SourceAPI` imports Foundation only; sources return typed states
  and errors, never text for the user (rule 5).
- The starting point is the sketch of the architect's skill,
  `.claude/skills/architect/references/media-source-contract.md`, with the
  five questions it leaves open: authorization, errors, track order, changes
  in the source, the link to the player.

### What was checked on 2026-11-29

Verified in current documentation (sources at the end):

| No. | Fact |
|---|---|
| V1 | Apple, `AVAssetResourceLoadingDataRequest`: the delegate "is informed of the range of bytes within the resource that are required by the underlying media system", and "the data can be provided in increments determined by the resource loading delegate". With `requestsAllDataToEndOfResource` the delegate provides data "until all available data was successfully loaded, the request was cancelled, or an error occurs" |
| V2 | Apple, `AVAssetResourceLoadingContentInformationRequest`: the delegate sets `contentLength`, `contentType` (a UTI) and `isByteRangeAccessSupported`: "If this property is not true for resources that must be loaded incrementally, loading of the resource may fail. Such resources include anything that contains media data." |
| V3 | Apple, `AVURLAssetPreferPreciseDurationAndTimingKey`: the default `false` is enough to play, "because AVPlayer supports approximate random access by time when full precision isn't available" |
| V4 | TDLib, `downloadFile(file_id, priority, offset, limit, synchronous)`: `offset` is "the starting position from which the file needs to be downloaded", `limit` the "number of bytes that need to be downloaded starting from the "offset" position before the download will automatically be canceled"; a synchronous call returns when the download "has succeeded, has failed, has been canceled, or a new downloadFile request with different offset/limit parameters was sent". `readFilePart(file_id, offset, count)`: "Pass 0 to read all available data from the specified position" |
| V5 | TDLib, `file`: `id` is an `int32`. `size` is the "File size, in bytes; 0 if unknown", and `expected_size` an "Approximate file size in bytes in case the exact file size is unknown" (read again on 2026-11-30). `remoteFile.unique_id`: "The identifier is the same for the same file even for different users and is persistent over time" |
| V6 | TDLib: `searchChatMessages` takes a filter (`searchMessagesFilterAudio`, `searchMessagesFilterDocument`) and returns at most 100 messages a call. `audio` has `duration`, `title`, `performer`, `file_name`, `mime_type`; `document` has `file_name` and `mime_type` and no duration. `searchPublicChat`, `getMessageLinkInfo` and `checkChatInviteLink` read the three kinds of links; `chatInviteLinkInfo` has `chat_id` and `accessible_for` |
| V7 | Amazon S3, `GetObject`: the `Range` header returns a part of an object, with `Content-Range: bytes 0-9/443` in the answer. `If-Match`: "Return the object only if its entity tag (ETag) is the same as the one specified in this header; otherwise, return a 412 Precondition Failed error." |
| V8 | TDLib, the class `AuthorizationState`, read on 2026-11-30 in `td_api.tl`, lines 222 to 281, at commit `fb93d53` of `master`. It has 13 states: `authorizationStateWaitTdlibParameters` ("Initialization parameters are needed"); `…WaitPhoneNumber`; `…WaitPremiumPurchase` ("The user must buy Telegram Premium as an in-store purchase to log in"); `…WaitEmailAddress` ("TDLib needs the user's email address to authorize"); `…WaitEmailCode` (a code "sent to an email address"; its `code_info` has the pattern of the address and the length of the code); `…WaitCode` (its `code_info` has the way the code was sent, the next way and the time before it can be sent again); `…WaitOtherDeviceConfirmation` (a link for a QR code; `requestQrCodeAuthentication` asks for this way of signing in); `…WaitRegistration` ("The user is unregistered and needs to accept the terms of service and enter their first name and last name to finish registration"); `…WaitPassword` (with `password_hint`); `…Ready`; `…LoggingOut`; `…Closing`; `…Closed` |

Verified on kyukhin's Mac (macOS 26.7.3, Xcode 27.2, Swift 6.4.2), with
throwaway code that is not in the repository:

| No. | Fact |
|---|---|
| L1 | The declarations of `CONTRACTS.md` compile in language mode 6 with warnings as errors: protocols whose methods are `async throws(SourceError)`, an actor that conforms to `MediaSource`, calls through `any MediaSource` |
| L2 | A list of cases exported by a library module and run by one parameterized Swift Testing test of another target shows every case by its name |
| L3 | On macOS, from the command line: `AVPlayer` plays a 30-second MP3 (made by LAME: MPEG-1 Layer III, 48 kHz, mono, 64 kbit/s constant, no tags, no bit reservoir) through `AVAssetResourceLoaderDelegate` with the content type `public.mp3`. It plays 0.6 s after `play()`. The player makes two requests: bytes 0 and 1 together with the content information, then everything to the end |
| L4 | The frames of that file repeated 1,440 times, served as one file of 345,876,480 bytes that exists nowhere: the player reports 43,234.56 s, which is exact. Fed without a pause, it cancels its own request after 34.9 MB, and the process holds 49 MB. A seek to 11:00:00 makes one new request, at byte 316,735,488, and plays 0.32 s later. Nothing before that byte is asked for again |
| L5 | The same as a test of a Swift package on the iOS 26.4 Simulator, without a host app: playing after 0.9 s, playing again 0.32 s after the seek |

Assumed, not verified:

| No. | Assumption | Where it gets verified |
|---|---|---|
| A1 | On an iPhone the resource loader behaves as in L3 to L5 | E-02, by hand on the phone, for playing; E-08 for seeking on the phone and for the background; E-12 over the network. ADR-0001 named E-02 for all of this on the fake source (its A3) until 2026-12-02; since then its A3 names E-08 for the seek on the phone and for the background: see "Consequences" |
| A2 | The declarations compile with Xcode 26.6, the `compat` job of E-01. Typed throws are in Swift since 6.0; there is no Xcode 26 on the Mac today | The first ticket of E-02, on the first run of `compat`. Answered on 2026-12-03: the `compat` job of pull request #111 (#99) passed |
| A3 | TDLib serves two readers of one file at different offsets only in turns (V4: a new `downloadFile` with another offset ends the one before), and that is enough for the player: in L3 to L5 `AVPlayer` cancelled a range before it asked for the next | E-12 |
| A4 | A channel id and a message id of Telegram are the same for every account that sees the channel, and a gateway can report them | The ADR before E-10 |
| A5 | The S3 and gateway columns of the check below come from documentation and general knowledge. No code was written for them | The ADRs of those sources |

## Options

How the player gets the bytes:

| Option | Pros | Cons |
|---|---|---|
| R1. A stream opened at an offset, read forward, closed by the caller (the sketch) | The familiar shape | `AVPlayer` asks for several ranges and drops them at will (L4): every range is an open and a close, and a missed close leaks a download. Swift cannot run asynchronous clean-up when a value goes out of scope |
| R2. An opened track that is read by offset: `read(at:maxLength:)`, no close | One open serves every range of the player and of a later download. Nothing to leak. A read is repeatable after a network error. The caller sets the pace. Fits TDLib (`offset`, `limit`), HTTP `Range` and a file | A source with an expensive start of every range pays for it on each read; none of the known storages is one |
| R3. An `AsyncSequence` of chunks from an offset | Idiomatic | The source pushes at its own pace; ending it early needs the same care as a close |
| R4. A URL for the player to fetch by itself (a presigned link, a local proxy) | No adapter for a storage that speaks HTTP | Two paths in the player. A link expires in the middle of a book. TDLib has no URL, so it needs an HTTP proxy inside the app, which ADR-0001 counts against the stacks that need one |

How a collection is found:

| Option | Pros | Cons |
|---|---|---|
| F1. Only a list of all collections (the sketch) | One method | Telegram in the MVP has no list: the user pastes a link. Listing every channel of an account is the catalog the PRD rules out |
| F2. A locator is resolved; a list is a capability | Fits the PRD; S3 keeps its list; the fake offers both | Two ways in |

How the user signs in:

| Option | Pros | Cons |
|---|---|---|
| S1. Every source brings its own sign-in screen | Each screen fits its storage exactly | A screen module would import a concrete source, against ADR-0002, rule 1; the car screen could not show that sign-in is needed without knowing the source |
| S2. The source asks through typed forms that one screen renders for any source | The core and the screens know no storage; the fake can play any script | The list of field kinds grows with the sources, and a storage can have states of sign-in that no field answers (V8) |
| S3. Leave it to the ADR before E-10 | Less to decide today | The contract would change right when the first real source arrives, which is what this ADR exists to prevent |

The smaller choices:

| Question | Options | Chosen |
|---|---|---|
| Errors | Plain `throws`; one enum with typed throws | The enum, `throws(SourceError)`: the compiler rejects a source that lets another error through (L1) |
| Identity | One id for everything; a key, a ref and a revision | Three values; ADR-0004 gives the reasons |
| Order | An index in every track; the order of the returned list | The order of the list. The order "by file name" is made by the library for every source at once |
| Changes in the storage | A feed of changes; asking again | Asking again: `tracks(in:)` is always fresh, and the library compares by key. A feed can be added later without breaking anything |
| Capabilities | `seekable`, `supportsOfflineDownload`, `requiresInteractiveAuth` (the sketch); only what callers branch on | One flag, `listsCollections`. Every source serves any offset: the player needs it (V2). Downloading is built above `read` (E-18). Whether sign-in is needed is the state |
| The state of the connection | `Unavailable` as a state (the sketch); errors of calls | Errors of calls. The state says only what the user has to do: nothing, or sign in |

## Decision

**R2, F2, S2 and the chosen column.** Proposed by the architect; kyukhin
decides.

The contract is the section "The source contract: `MediaSource`" of
`docs/architecture/CONTRACTS.md`: the declarations, the rules MS-1 to MS-26
and ID-1 to ID-7, the table of errors and the contract suite. This ADR does
not repeat them. In short:

- **Finding.** `collection(at:)` resolves what the user pasted;
  `collections()` exists only where the capability says so; `tracks(in:)`
  returns the whole list in the order of the storage, or throws.
- **Reading.** `open` asks the storage for the size and the revision of the
  file and returns a `MediaStream`; `read(at:maxLength:)` returns bytes from
  any offset and may return fewer than asked. There is no close. A stream
  never mixes two revisions.
- **Signing in.** The state is `starting`, `ready` or `needsAuthorization`
  with a form of typed fields; `submit` answers it. The kinds of fields are a
  closed list in `SourceAPI`. Today it holds three: the phone number, the
  code and the password, which is the sign-in that PRD §9 describes. That is
  not all Telegram can ask (V8): the check below names what is missing, and
  the ADR before E-10 adds it. A source that needs another kind adds it by
  its own ADR. The contract gives the screen that shows a form the kinds of
  its fields and nothing of its look: the look is the designer's page,
  approved by kyukhin (the section "Design" that #62 adds to `CLAUDE.md`).
- **Errors.** Eleven cases; each names what the caller does.
- **Secrets** enter a source and never leave it (MS-6).

The five questions of the sketch:

| Question | Answer |
|---|---|
| Authorization | Typed forms inside the state; MS-7 to MS-11 |
| Errors | `SourceError`, as typed throws; the source translates its own errors, a flood wait into `rateLimited` |
| Track order | The order of the list is the order of the storage (MS-17). The library makes any other order |
| Changes in the source | The library asks again and compares by key. No feed |
| The link to the player | An adapter in `PlayerCore` from `MediaStream` to `AVAssetResourceLoaderDelegate`. It imports `SourceAPI` and no source. It answers the content information from `size` and `mimeType` and feeds each range with `read` until the range ends or the player cancels it |

### The check with three implementations

| Part of the contract | Telegram through TDLib on the phone | S3 with presigned links | Telegram through a gateway of ours |
|---|---|---|---|
| `collection(at:)` | A `t.me` link: a public name, a message link or an invite link, read by `searchPublicChat`, `getMessageLinkInfo`, `checkChatInviteLink` (V6). An invite to a channel the user has not joined is `accessDenied`; nothing is joined | An `s3://bucket/prefix` address; any other text is `unsupportedLocator` | The same links, passed to the gateway |
| `collections()` | `listsCollections` is false in the MVP. Later: the user's channels | The prefixes of a bucket | False until the gateway lists |
| `tracks(in:)` | `searchChatMessages` with the audio and the document filter, 100 a call to the end (V6); the order of posting; a flood wait is `rateLimited` | A listing under the prefix; the order of the object keys; no MIME type and no duration, so both are nil | One request; the gateway keeps the order of posting |
| `open` | `getMessage`, then the `file` of its audio or document: `size` and `remote.unique_id`. TDLib can report a size of 0 for "unknown" (V5): a duty below | A `HEAD`: `Content-Length` and `ETag` | A `HEAD` to the gateway |
| `read(at:maxLength:)` | `downloadFile` with `offset` and `limit`, then `readFilePart` (V4). Fewer bytes than asked are allowed, so the source returns what is on the phone already. Two readers of one file take turns inside the source (A3) | A `GET` of a link the source signs for that one request, with `Range` and `If-Match`; `412` is `contentChanged` (V7) | A `GET` with `Range`; the gateway answers a replaced file with `412` |
| Key | The channel id and the message id (A4) | The bucket and the object key, with the name this storage has in the library | The same as through TDLib |
| Revision | `remote.unique_id` (V5) | `ETag` | The same as through TDLib |
| Ref | What TDLib needs to find the chat again after a restore: the id, and the public name or the invite link | The bucket and the object key | The form TDLib's source uses (ID-6) |
| The state and the forms | The sign-in of PRD §9 is one form after another: the phone number (`…WaitPhoneNumber`), the code (`…WaitCode`), the password (`…WaitPassword`, its hint as `detail`). `…WaitTdlibParameters` is `starting`: the source answers it itself. `…LoggingOut`, `…Closing` and `…Closed` end a session, also one ended from another device: the source reports `needsAuthorization` again. Five more states are not covered by the three kinds (V8): a duty below | One form: the address, the access key, the secret key. Its field kinds are added by the ADR of that source | One form: the address of the gateway and its token. If the gateway relays Telegram's own sign-in, the same forms as through TDLib |
| Secrets | `api_id` and `api_hash` come from the app target. The TDLib database lies in a directory outside the backup, its key in the Keychain | The keys lie in the Keychain. A presigned link lives for one request, inside the source | The token lies in the Keychain |
| `SourceID` | `telegram` | One for each connected bucket | `telegram`: the library does not notice the move |

Every row can be served through the contract as it is built: nothing in it
has to be undone for any of the three. It is not complete for Telegram's
sign-in, and five rows put a duty on a later decision:

- **Telegram's sign-in asks for more than the three field kinds** (V8).
  `phoneNumber`, `oneTimeCode` and `password` answer `…WaitPhoneNumber`,
  `…WaitCode` and `…WaitPassword`. Five states are not covered, and the ADR
  before E-10 decides each:
  - `…WaitEmailAddress` asks for an e-mail address. That is a fourth kind.
  - `…WaitEmailCode` asks for a code that was sent by e-mail: the kind
    `oneTimeCode` with the pattern of the address as its `detail`, or a kind
    of its own.
  - `…WaitRegistration` means that the number has no account. The PRD speaks
    only of signing in to an account that exists (M1, §9). If Clam registers
    none, no field answers this state, and the source ends the attempt with
    an error of `submit`. Which error, and whether it is a new case, is open.
  - `…WaitPremiumPurchase` asks for a purchase, and Clam has none (PRD §3).
    As the line above.
  - `…WaitOtherDeviceConfirmation` belongs to signing in by QR code, which
    PRD §9 puts after the MVP. A form then has to show a link instead of
    asking for a value: an addition to `AuthForm`.

  The mechanism stays in each case: a new kind is a new case of
  `AuthFieldKind`, and a state that no field answers is an error of `submit`.
  What a form carries besides the kind can grow too: the length of a code,
  the time before a code can be sent again.
- The S3 form needs field kinds that `AuthFieldKind` does not have. Adding a
  case is an addition; the mechanism stays.
- `open` needs the size of the file (MS-20), and TDLib can report 0 for
  "unknown" (V5). The ADR before E-10 says when that happens for a file of a
  channel and what the Telegram source does then.
- TDLib reads one range of a file at a time (A3). The contract allows
  concurrent reads (MS-1), so the Telegram source queues them.
- A gateway has to report Telegram's own ids and accept the refs of the
  TDLib source (ID-1, ID-6). That is a requirement for the gateway, not a
  change of the contract.

What the check changed in the sketch: a locator next to the list (F2); a
track opened once and read by offset instead of a stream with a close (R2);
the version of the file taken out of the key (ADR-0004); three capability
flags and the `Unavailable` state removed. A presigned link is neither a key
nor a ref: it never crosses the contract.

### What this changes in ADR-0002

Two places of ADR-0002 change, and nothing else in it. Ticket #100 of E-02,
the first ticket that changed the data of the boundary check, made both
changes on 2026-12-03. It added the row of `ContractSuite`, marked as made
for tests, to `Tools/ClamChecks/Sources/ClamChecksCore/LayerTable.swift`.
The tool tests compare the table of ADR-0002 with the data of the check, so
the table and the data change together. The table, that file and the tool
tests therefore changed in one change, with a line in the "History" of
ADR-0002 that names this ADR. ADR-0006, accepted on 2026-11-30, changed
rule 2 of ADR-0002, about skins, and the two ADRs do not touch each other.

- **The layer table.** The Contract layer gets a second module,
  `ContractSuite`: the cases every source has to pass. It imports `SourceAPI`
  and Foundation, and only test targets depend on it. The boundary check
  holds that rule with the mark for a module made for tests, which T6 of the
  spec of E-01 (#75) built. Ticket #100 of E-02 added the row of
  `ContractSuite`, with the mark, to ADR-0002 and to the data of the check.
  It also added a fixture for it to the tests of the check. The name
  `ContractSuite` does not start with `Source`, because every `Source…`
  module except `SourceAPI` is a concrete source to the boundary check and
  to the review bot.

  The check does not read what a target of the Xcode project links. So it
  does not report a link of the app target to `ContractSuite` without an
  import. Only QA's reading of the project file catches such a link (spec
  E-01, "The Xcode project").
- **Rule 7.** It says that `Packages/SourceTelegram` depends on `ClamKit`
  "only for `SourceAPI`". Its test target depends on `ClamKit` for
  `ContractSuite` as well.

## Consequences

Easier:
- Everything above `SourceAPI` is built and tested on `SourceFake`: the
  library, the player, sign-in screens, error states.
- A new source is one module that passes one list of cases. The cases are the
  same for the fake and for Telegram.
- Moving Telegram behind a gateway changes one line in the app target.
- A source cannot leak an error of its own library: it does not compile.

Harder, and what we risk:
- **The contract is fixed before the first real source exists.** The check
  above is done on paper for all three. What TDLib needs beyond it shows in
  E-10 to E-12; the order of answers is the one in the architect's skill:
  inside the source, then an addition to the contract, then a break with a
  gate.
- **The sign-in part is short for Telegram, and we know it** (V8, the
  check). E-02 builds the three kinds. An e-mail address as a fourth kind,
  and the answer to the states that no field answers, come with the ADR
  before E-10 and change `SourceAPI`, the fake source and the suite then.
- **A1: the phone.** If the resource loader does not hold on the phone, the
  fallback of ADR-0001 applies (our own decoding, by a new ADR). The contract
  does not change with it: a decoder reads the same `MediaStream`.
- **Less of A3 is verified in E-02 than ADR-0001 said.** ADR-0001 named E-02
  as the place where its assumption A3 is verified on the fake source:
  playing and seeking, a 12-hour file included, also in the background. E-02
  verifies playing on the phone and the seek in a 12-hour file on the
  simulator. The seek on the phone and the background wait for E-08 (A1).
  That narrowed a row of an accepted ADR: since the spec of E-02 was
  approved on 2026-12-02, A3 of ADR-0001 names E-02 for those two and E-08
  for the seek on the phone and for the background, with a line in its
  "History".
- **The player reads ahead as much as it is given** (L4: 34.9 MB without a
  pause). Over a network the storage sets the pace. The adapter gets a limit
  of its own if E-12 measures a need.
- **A source has to end its calls by itself** (MS-3), also when TDLib would
  wait for the network without end. That is work inside the Telegram source.
- **The list of field kinds and the list of errors are closed.** A new case
  breaks every exhaustive `switch` over them, which is intended: the compiler
  shows each place that has to decide.
- **A track is opened before every play.** The size and the revision of the
  listing can be old; `open` is one more request to the storage.

What appears:
- `docs/architecture/CONTRACTS.md`.
- E-02 creates `SourceAPI`, `ContractSuite`, `SourceFake` and the first part
  of `PlayerCore`, the adapter.
- ADR-0004: keys, refs, revisions and positions.
- The ADR before E-10: the format of Telegram's keys and refs (A4), the
  order of its tracks, the field kinds and the answers for the five states
  of sign-in that the three kinds do not cover, and what the source does
  with a file whose size TDLib does not know.
- E-18 decides how a book is kept on the phone, above `read`.

## Sources

- Apple, `AVAssetResourceLoadingDataRequest`, `requestsAllDataToEndOfResource`, `respond(with:)` (V1)
- Apple, `AVAssetResourceLoadingContentInformationRequest`, `isByteRangeAccessSupported`, `contentLength`, `contentType` (V2)
- Apple, `AVURLAssetPreferPreciseDurationAndTimingKey` (V3)
- TDLib: `td/generate/scheme/td_api.tl` of `tdlib/td`, the branch `master`, read on 2026-11-29 (V4, V5, V6); `file` and the class `AuthorizationState` read again on 2026-11-30 at commit `fb93d53452290a7d3baa471e0e527e2a81e3411d` (V5, V8)
- Amazon S3 API Reference, `GetObject` (V7)

## History
- 2026-11-29: proposed.
- 2026-11-30: two additions before kyukhin's first reading; no decision
  changes and the status stays `proposed`. "Signing in" says that the look of
  the screen that shows a form is the designer's, after kyukhin's words of
  that day: "in general all design changes go only through me and the
  designer". "What this adds to ADR-0002" names ticket T6 of E-01, #60 and
  ADR-0006.
- 2026-11-30, after QA's check 1 (`docs/qa/0007.md`); the status stays
  `proposed`, and no decision changes.
  - B1: fact V6 listed nine authorization states of TDLib as if they were
    all of them, and the ADR concluded from it that three field kinds are
    what the first source needs and that no row of the check needs a
    stretch. The scheme has 13 states. They are now fact V8, read again with
    the place and the commit. The three kinds answer the sign-in of PRD §9
    and not everything Telegram can ask: "Signing in", the TDLib cell of the
    check, the list of duties under it (now five), "Consequences" and "What
    appears" say which five states are not covered and that the ADR before
    E-10 decides them. The decision S2 stands: typed forms, a closed list,
    additions by the ADR of a source.
  - N8: V5 said that `size` is given; TDLib says "0 if unknown". V5, the
    cell `open` of the check and a new duty say so.
  - N4: "Consequences" says that E-02 verifies less of assumption A3 than
    ADR-0001 names, and that ADR-0001 is edited at the approval.
  - N6: the gate line names both changes of ADR-0002. The section "What
    this adds to ADR-0002" is now "What this changes in ADR-0002" and no
    longer says that ADR-0002 stays as it is.
  - N1: the pointer to the design rules names the section that #62 adds to
    `CLAUDE.md`, so it reads right before and after that ticket is merged.
- 2026-12-02: accepted by kyukhin, together with ADR-0004, `CONTRACTS.md`
  and the spec of E-02. His words, translated: "I am OK with the doc", said
  while the spec of E-09 was being approved; asked whether that meant the
  edit of the milestone or the E-02 documents of pull request #74, "I
  already said I'm OK"; and to "the milestone / E-02 / both", "both", which
  the dispatcher read as the approval of the E-02 documents. No decision
  changes. Assumption A3 of ADR-0001 names E-08 for the seek on the phone
  and for the background since the same day ("Consequences"), with a line
  in its "History". The two changes of ADR-0002 are not made at the
  acceptance: the tool tests of the boundary check compare the table of
  ADR-0002 with the data of the check, so the table and the data of the
  check change together, in the first ticket of E-02 that changes that data.
  "What this changes in ADR-0002" said that ADR-0002 is edited when this ADR
  is accepted; it now names that ticket. Only the moment of the edit moves:
  the two changes stay as they were.
- 2026-12-02: "What this changes in ADR-0002" names ADR-0006 as accepted on
  2026-11-30, as it was, with its change of rule 2 made; it said "proposed on
  2026-11-29". No decision changes, and the status stays `accepted`.
- 2026-12-02, after the review of pull request #74: the row A1 of the
  assumptions and the consequence "Less of A3 is verified in E-02" said in
  the present tense that ADR-0001 names E-02 for the seek on the phone and
  for the background, which its A3 no longer does since that day. Both now
  say that ADR-0001 named E-02 until then and names E-08 since. No decision
  changes, and the status stays `accepted`.
- 2026-12-03: ticket #100 of E-02 made the two changes of ADR-0002, with
  the data of the boundary check. "What this changes in ADR-0002", the
  bullet "The layer table", said that T6 of the spec of E-01 gets the rule
  and its fixture and that the need is noted in #60; T6 (#75) built the
  mark, and the bullet now says that #100 added the row and its fixture. No
  decision changes, and the status stays `accepted`.
- 2026-12-06: small details. No decision changes, and the status stays
  `accepted`.
  - "What this changes in ADR-0002" spoke in the future tense. It said that
    the first ticket of E-02 that changes the data of the boundary check
    edits ADR-0002. It also said that ADR-0002 shows the old table until
    then. Ticket #100 made the edit on 2026-12-03, and the paragraph now
    says so.
  - The bullet "The layer table" says that the check does not read what the
    targets of the Xcode project link. The review of pull request #110 asked
    for this.
  - Assumption A2 is answered: the `compat` job of pull request #111 (#99)
    passed on 2026-12-03.
