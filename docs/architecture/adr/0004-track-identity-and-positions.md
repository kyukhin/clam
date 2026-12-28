# ADR-0004: A track is identified by its place in the storage, and the position of a book is one row in a SQLite file of our own, written every 3 seconds of playback and at every stop

Status: accepted (2026-12-02)
Needs the kyukhin gate: yes (chooses the storage engine that ADR-0001 left to this ADR; fixes the identity types of the source contract; changes ADR-0002 in three places: `Feature…` and `CarPlayUI` may no longer import `PositionStore`, the Core layer gets a module for the SQLite wrapper that `LibraryCore` and `PositionStore` may import, and rule 4 gets an automatic check)

## Context

- Invariant 3 in CLAUDE.md: the listening position is first-class data, saved
  locally and often, and bound to a stable track identifier.
- PRD M6: "Every book has its own position: the chapter and the second." It
  survives a pause, a call, the app being unloaded, a reboot and an empty
  battery.
- PRD §10: the position is written at least every 5 seconds during playback
  and immediately on pause, chapter change, a call, the sleep timer firing
  and the app going to the background; after any failure the rollback is no
  more than 5 seconds. A book that is gone from the source keeps its position
  and its bookmarks.
- PRD §9: positions are part of the phone's backup, "the architect confirms
  this is feasible"; they are stored with the time of the change and bound to
  stable identifiers, so that sync through the user's iCloud can be added
  after the MVP without converting what the user has.
- ADR-0001, row "Storage": "an Apple framework or the system SQLite; a
  third-party storage library needs its own line".
- ADR-0002: `PositionStore` knows nothing about the player or about any
  source; only `ListeningCore` writes to it (rule 4), and "ADR-0004 decides
  whether its write interface can enforce it".
- ADR-0003: the source contract. Its sketch puts the version of a file into
  the key: `tg:{chatId}:{messageId}:{remoteUniqueId}`,
  `s3:{bucket}:{key}:{etag}`.
- The identity types are needed now: E-02 puts them into `SourceAPI`.
  `PositionStore` itself is built by E-13.

### What was checked on 2026-11-29

Verified in current documentation (sources at the end):

| No. | Fact |
|---|---|
| V1 | SQLite, `PRAGMA synchronous`: "FULL is atomic, consistent, isolated, and durable (ACID) in WAL mode". With NORMAL, "a transaction committed in WAL mode with synchronous=NORMAL might roll back following a power loss or system crash. Transactions are durable across application crashes regardless of the synchronous setting or journal mode." |
| V2 | SQLite, `PRAGMA fullfsync`: "This flag determines whether or not the F_FULLFSYNC syncing method is used on systems that support it. The default value of the fullfsync flag is off. Only Mac OS X supports F_FULLFSYNC." |
| V3 | Apple, "Encrypting Your App's Files": "Complete until first user authentication. (Default) The file is inaccessible until the first time the user unlocks the device. After the first unlocking of the device, the file remains accessible until the device shuts down or reboots." And: "Complete. The file is accessible only when the device is unlocked." |
| V4 | Apple, "Optimizing Your App's Data for iCloud Backup": the backup leaves out `/tmp` and `/Library/Caches`; other data of the app is in it unless its `isExcludedFromBackup` value is set |
| V5 | Apple, `CKSyncEngine` (iOS 17.0 and later): it syncs records of a store the app keeps itself; the app persists the engine's state and handles a `serverRecordChanged` error itself |
| V6 | Apple, "Syncing model data across a person's devices": SwiftData syncs by itself through `NSPersistentCloudKitContainer`; CloudKit does not support "unique constraints and nonoptional relationships", and "CloudKit schemas are additive only, which means you're unable to delete model types or change existing model attributes after you promote a schema to production" |
| V7 | TDLib: `file.id` is an `int32` that TDLib gives; `remoteFile.unique_id` "is the same for the same file even for different users and is persistent over time" (ADR-0003, V5). Amazon S3 gives every object an `ETag` and serves it only if it matches (ADR-0003, V7) |

Assumed, not verified:

| No. | Assumption | Where it gets verified |
|---|---|---|
| A1 | The SQLite of iOS honors `fullfsync`; the SQLite page names only Mac OS X (V2) | E-13 |
| A2 | Writing one row with a full flush every 3 seconds costs nothing the user notices, in battery or in sound | E-13, measured on the phone |
| A3 | In Telegram the file of a message can be replaced while the message keeps its id, and the `unique_id` of the file then changes | The ADR before E-10 |
| A4 | A channel id and a message id of Telegram are the same for every account that sees the channel (ADR-0003, A4) | The ADR before E-10 |
| A5 | A seek to a stored time lands within the 5 seconds of the PRD also in a file with a variable bitrate, where `AVPlayer` seeks approximately (ADR-0003, V3) | E-12 |

## Options

What identifies a track:

| Option | Pros | Cons |
|---|---|---|
| I1. The place and the version of the file in one key (the sketch) | One value | A chapter that is uploaded again into the same place gets a new key: its position and every bookmark in it are orphaned |
| I2. The place is the key; the version is a second value, the revision | A replaced file keeps its position. The revision tells a cache and a download that the bytes changed | Two values. After a replacement a position can point into other audio |
| I3. A hash of the content | Survives a move and a rename | Needs the whole file before the first listing; not possible for a 12-hour file over the network |
| I4. Ids we generate and map in the library | Free of any storage | Different on a second device and after a reinstall: breaks restore and "ready for sync" |

What a position is:

| Option | Pros | Cons |
|---|---|---|
| P1. One for a book: the track and the place in it | PRD M6 word for word. "Continue" and the progress read one row | A chapter the user left in its middle and jumped away from does not remember its own place |
| P2. One for every track, and a pointer for the book | Every chapter remembers | More rows and more rules; the PRD does not ask for it; for music later it is unwanted |
| P3. A log of every write | A history, an undo | Grows without end and needs pruning; the PRD does not ask for it |

Where the records are stored:

| Option | Pros | Cons |
|---|---|---|
| D1. The system SQLite, through a small wrapper of our own | We set when a write is on the disk (V1) and can test it. A plain schema that `sqlite3` reads on the Mac. Migrations are explicit. No third-party code. Sync later maps rows to records by hand (V5) | About 300 lines of our own over the C API; SQL written by hand; sync later is our own code |
| D2. SwiftData | The least code; Apple's automatic sync exists (V6) | When a save reaches the disk is the framework's business. The schema on the disk is not ours. Automatic sync dictates the model: no unique constraints, and a schema that can only grow (V6). Model objects are not `Sendable`, so a mapping layer is needed anyway |
| D3. Core Data | As D2, older | As D2, more code |
| D4. One small file for a book, replaced atomically | No database | "The last book" is a scan of up to 3,000 files (PRD §10); bookmarks need another layout |
| D5. UserDefaults or one property list | Trivial | The whole file is rewritten on every write; not made for data that has to survive a crash seconds after a write |

How often a position is written while sound plays:

| Option | Pros | Cons |
|---|---|---|
| W1. Every 5 seconds, the limit of the PRD | The fewest writes | No margin: a failure just before a write, plus the write itself, is over 5 seconds |
| W2. Every 3 seconds | 2 seconds of margin for a late timer and for the write | 1,200 writes in an hour of listening |
| W3. Every second | The smallest loss | Three times the writes for a gain the PRD does not ask for |

## Decision

**I2, P1, D1 and W2.** Proposed by the architect; kyukhin decides.

### Identity

A source gives every collection and every track three values. The rules are
ID-1 to ID-7 in `docs/architecture/CONTRACTS.md`.

| Value | What it is | Who uses it |
|---|---|---|
| Key (`CollectionKey`, `TrackKey`) | The place of the item in its storage, built from what the storage itself keeps for that place. The same on every device, under every account and through every implementation | Positions, bookmarks, the library, sync later |
| Ref (`CollectionRef`, `TrackRef`) | What the source needs to find the item again. It can change between two listings | The library stores it and hands it back to the source |
| Revision (`TrackRevision`) | The version of the bytes of a track. It changes when the file is replaced | The player, a cache, a download; the position store keeps it next to the position |

A key starts with the name of its kind of storage: `fake:`, `tg:`. The fake
source uses `fake:<book>` and `fake:<book>/<track>`. For Telegram the key is
made of the channel id and the message id, and the revision is the
`unique_id` of the file (V7); the exact text is fixed by the ADR before E-10.
The id that TDLib gives a file never enters a key, a ref or a revision.

### The position

One row for a book (PS-1, PS-2 in `CONTRACTS.md`):

| Field | Meaning |
|---|---|
| Collection key | The book. One row for one key |
| Track key | The chapter the position is in |
| Offset | The place in that chapter: whole milliseconds of playing time from its start |
| Track revision | The revision of the chapter's file when the row was written |
| Track duration | The duration of the chapter as the player knew it then, or nothing |
| Written at | UTC, in milliseconds. For one row it never goes back: the later of the clock and the previous value plus 1 |

"Continue" is the row with the latest time. The progress of a book and the
order "by the last listening" (PRD M2) are computed from these rows and the
library. Returning to another place of a book is what bookmarks are for
(E-17).

### The store

- **Engine.** The system SQLite, for every record Clam keeps: positions now,
  bookmarks in E-17, and the library when E-07 designs it. One wrapper of our
  own over the C API, without third-party code. The first epic that stores
  records creates it as a module, and its spec names it (see "What this
  changes in ADR-0002").
- **File.** Positions have a file of their own,
  `Library/Application Support/Positions/positions.sqlite` in the app's
  container. It is small and written often, and a migration of the library
  does not touch it. Bookmarks go into the same file.
- **Backup.** The file is in the phone's backup (V4). This confirms PRD §9
  for positions.
- **Protection.** The file has the level "complete until first user
  authentication", set by our code and not left to the default (V3).
  Positions are written while the phone is locked; with the level "complete"
  those writes fail.
- **Durability.** WAL journal, `synchronous = FULL`, `fullfsync` on (V1, V2,
  A1). A write is one transaction of one row and is on the disk before it is
  reported as done (PS-4).
- **Access.** One connection, owned by one actor. The schema version is the
  `user_version` of the file; a migration runs forward, in one transaction,
  when the store opens.

### When a position is written

PS-3: while sound plays, at most 3 seconds pass between two writes. A write
also follows at once on each of: a pause, by the user, by a remote command or
by the sleep timer; the start of an interruption, a call among them; the loss
of the output route; the end of a seek; a change of the chapter or of the
book; the end of the book; the app going to the background; the app being
terminated; a failure of the player.

### When the storage changes

- **A file is replaced** (the same key, another revision). The row stays. On
  the next start of that chapter the offset is kept if it is inside the new
  duration, and is 0 if it is not. Nobody is asked. What a cache or a
  download holds of the old revision is dropped by its owner. We keep the
  time, not the bytes (PS-7).
- **A track is gone** (deleted, or posted again under a new id). The row
  stays (PS-6). `ListeningCore` looks for a track of the same book with the
  same revision, which is the same file in a new place, and moves the
  position to it. What the user sees when there is none is the spec of E-13.
- **A book is gone from the storage.** Nothing is deleted (PRD §10).
- **The phone is restored from a backup.** The rows come back, and the keys
  match again after the user signs in, because a key holds nothing of the
  old phone (ID-1, ID-3).

### What this changes in ADR-0002

Three places of ADR-0002 change, and nothing else in it. Its text is edited
together with the data of the boundary check, with a line in its "History"
that names this ADR: the tool tests of the check compare the table of
ADR-0002 with the data of the check, so the table and the data change
together. The first two places change when E-13 creates `PositionStore` and
adds the import rule to the check; the third when the first epic that stores
records creates the SQLite wrapper and its spec names it, because a row of
the check names its modules. Until then ADR-0002 shows the table as it was
before this ADR.

- **The layer table, the rows "Phone screens" and "Car screen".** `Feature…`
  and `CarPlayUI` may import the Core layer except `PositionStore` (PS-5).
  `PositionStore` is imported by `ListeningCore`, by the app target, which
  creates it, and by their tests. Both interfaces read positions from
  `ListeningCore`, as ADR-0002 already says.
- **"How violations are caught", item 3.** It says that rule 4 has no
  automatic check before `PositionStore` exists. The import rule above is
  that check: the boundary check gets it when E-13 creates the module.
- **The layer table, the Core layer.** The SQLite wrapper is one more module
  of it. It imports nothing from the project, and `LibraryCore` and
  `PositionStore` may import it, which the row of those modules does not
  allow today. It holds no record of its own and knows no source.

### Ready for sync

A row is addressed by a key that is the same on every device, and it carries
the time of its write. That is what a later sync needs to pick the newer of
two rows. How sync works, and what a deleted row leaves behind, is the ADR of
the sync epic.

### Not decided here

The Swift interface of `PositionStore` and the table definitions (E-13);
what happens to a position when the user removes a book from the library
(E-13); what a bookmark holds (E-17); the files of the library (E-07); sync.

## Consequences

Easier:
- A chapter that is uploaded again keeps its position and its bookmarks.
- Moving Telegram behind a gateway, a new phone and a later sync all find the
  same rows.
- The store can be opened and read on the Mac with `sqlite3`, by QA too.
- The promise "the position is never lost" rests on settings we choose and
  test, not on a framework's defaults.

Harder, and what we risk:
- **Our own SQLite code.** A wrapper to write and to keep; SQL by hand.
- **Sync later is our own code** over `CKSyncEngine` (V5), not SwiftData's
  automatic one. If the sync ADR prefers SwiftData, the rows are few and
  plain, and moving them is one migration.
- **After a replacement a position can point into other audio.** If the new
  file is another recording, the user lands at the same time in it.
- **A position is a time.** Where a seek to that time lands in a file with a
  variable bitrate is A5.
- **The flush has a cost** (A2). If E-13 measures one the user notices, the
  first step is `fullfsync` off: a kernel crash can then lose more than the
  last write, an app crash still loses nothing (V1).
- **A1.** If iOS ignores `fullfsync`, durability is that of `fsync`.
- **One row for a book** means a chapter does not remember a place of its
  own (P1).

What appears:
- E-02 puts `CollectionKey`, `TrackKey`, `CollectionRef`, `TrackRef` and
  `TrackRevision` into `SourceAPI`. The contract suite checks ID-1, ID-2 and
  ID-6 on every source, and ID-4 and ID-5 on a source whose tests can
  replace a file in the storage: that case of the suite is optional
  (`CONTRACTS.md`, "The contract suite"). The fake source runs it.
- E-13 builds `PositionStore` to PS-1 to PS-8, measures A1 and A2, and adds
  the import rule to the boundary check.
- The ADR before E-10 fixes the text of Telegram's keys and refs (A3, A4).

## Sources

- sqlite.org, "Pragma statements supported by SQLite": `synchronous`, `fullfsync`, `checkpoint_fullfsync` (V1, V2)
- Apple, "Encrypting Your App's Files" (V3)
- Apple, "Optimizing Your App's Data for iCloud Backup" (V4)
- Apple, `CKSyncEngine` (V5)
- Apple, "Syncing model data across a person's devices" (V6)
- TDLib, `td_api.tl`; Amazon S3 API Reference, `GetObject` (V7)

## History
- 2026-11-29: proposed.
- 2026-11-30, after QA's check 1 (`docs/qa/0007.md`); the status stays
  `proposed`, and no decision changes. N5: "What appears" said that the
  suite checks ID-4 and ID-5 on every source; it does so only where the
  tests of a source can replace a file. N6: the gate line names every change
  of ADR-0002, and "What this changes in ADR-0002" lists three places and no
  longer says that ADR-0002 stays as it is.
- 2026-12-02: accepted by kyukhin, together with ADR-0003, `CONTRACTS.md`
  and the spec of E-02. His words, translated: "I am OK with the doc", said
  while the spec of E-09 was being approved; asked whether that meant the
  edit of the milestone or the E-02 documents of pull request #74, "I
  already said I'm OK"; and to "the milestone / E-02 / both", "both", which
  the dispatcher read as the approval of the E-02 documents. No decision
  changes. The three changes of ADR-0002 are not made at the acceptance: the
  tool tests of the boundary check compare the table of ADR-0002 with the
  data of the check, so the table and the data of the check change
  together. "What this changes in ADR-0002" said that ADR-0002 is edited
  when this ADR is accepted; it now says when: the import rule of
  `PositionStore` and item 3 with E-13, which adds the rule to the check, as
  the bullet about item 3 already said; the SQLite wrapper when its epic
  creates and names it. Only the moment of the edit moves: the three changes stay as they
  were.
- 2026-12-26: E-07 keeps the books of the library in memory, so it makes no
  file for them (spec E-07, "Decisions", 3). "Not decided here" names E-07
  for the files of the library. The spec of E-11 now designs these files and
  the SQLite module of "The store". No decision changes, and the status stays
  `accepted`.
