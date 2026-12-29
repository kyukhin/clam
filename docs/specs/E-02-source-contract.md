# E-02: Source contract and fake source

> Status: implemented (approved by kyukhin 2026-12-02) · Milestone: v0.1.0 · Epic: #7 · Tickets: none yet · Updated: 2026-12-11

Read first: `docs/architecture/OVERVIEW.md`; `docs/architecture/CONTRACTS.md`
with ADR-0003 (the source contract) and ADR-0004 (track identity and
positions), all three accepted by kyukhin on 2026-12-02 together with this
spec. ADR-0001 (the rows "Audio" and "Tests", assumption A3) and ADR-0002
(the graph and the rules).
`docs/specs/E-01-project-skeleton.md`: in stage 1 E-02 comes after E-01 and
before E-09 (`docs/specs/E-09-car-screen-probe.md`), and it adds to what
E-01 creates. What it needs of E-01, by the tickets of that spec: the
package `Packages/ClamKit` and `make test` (T2); the app target, its screen
and `make ui-test` (T3); the job `compat` (T4); the `dependencies` check
(T5); the `boundaries` check (T6); the delivery to TestFlight (T7 to T9).
The state of those tickets is on GitHub.

## Why

After E-01 the app builds and reaches the phone, and nothing in it knows what
a storage is. Every later epic stands on the boundary between the sources and
the rest (invariants 1 and 2 in CLAUDE.md), and that boundary has to exist
and be tested before the first real screen and long before Telegram. E-02
covers no MVP item. It serves:

- Stage 1 of `v0.1.0`, "Skeleton", in the description of the milestone on
  GitHub, "Done when": "kyukhin installs a build from TestFlight and hears the
  test MP3".
- PRD §8: a second source requires no change in the player, the library and
  the position store.
- PRD §11: "The build contains a test source connected without edits to the
  player, the library and the position store."
- ADR-0001, assumption A3: `AVPlayer` fed through the resource loader plays
  MP3. E-02 puts the first bytes through that path on the phone.

## Behavior

### On the phone

The one screen of E-01 gets two things below its three lines, in this order:
a button, and under the button one line of text.

The screen is a stub of stage 1 (see "Decisions", 2026-11-30). It has no
mockup and carries no design decision: the button is the standard button of
the system, the line is standard text, and every part of the look that this
spec does not name is the system default. This spec says what the screen
holds and does. The stub is in the internal TestFlight builds of stage 1 and
in no build that goes to App Review or to the App Store.

The button is in the Debug builds and in the Release builds of stage 1. The
epic issue #7 calls it "one debug button": that says what the button is for,
not which build configuration holds it. A build from TestFlight is a Release
build, and stage 1 is not done before kyukhin hears the test sound in one.

The test sound lasts 30 seconds: a rising scale of eight notes, one second
each, then two seconds of silence, three times.

| State | The button | The line under the button |
|---|---|---|
| Idle | "Play test sound" | None |
| Loading: from the tap to the first sound | "Play test sound", disabled | "Loading…" |
| Playing | "Stop" | "Playing" |
| The sound ended, or kyukhin tapped "Stop" | As idle | None |
| Failed | "Play test sound" | "The test sound did not play: `notFound`", with the name of the error in place of `notFound` |

In other conditions:

| Condition | What happens |
|---|---|
| No network, airplane mode | The same. The fake source needs no network |
| The phone is in silent mode | The sound plays |
| Clam leaves the screen, or the screen is locked | The sound stops. On return the screen is idle. Sound in the background is E-08 |
| A call, an alarm, another app's sound, headphones pulled out: any pause that nobody asked for | The sound stops and the screen is idle. Nothing resumes by itself, also not when the call or the alarm is over. PRD §10 asks the opposite of a book; see "Decisions" |
| A tap while loading | Nothing |
| A phone set to Russian or Greek | English texts, until E-06 |

The app asks for no permission, stores nothing and opens no network
connection, as after E-01.

### On the Mac and on GitHub

"Was" is the repository after E-01.

| | Was | Now |
|---|---|---|
| `make test` | The tests of `Localization` and `FeatureAbout` | Also the contract suite on the fake source and the tests of the fake source, of the stream adapter and of the screen model. Some of them play sound on the simulator, at volume 0 |
| `make ui-test` | Finds the three lines | Also taps the button and sees "Playing", at volume 0 |
| `make lint` | The boundary check of E-01 holds the rules of ADR-0002 for `Localization` and `FeatureAbout`, the modules that exist | It holds them for the five new modules too, and one rule more: only test targets depend on `ContractSuite` |
| The repository | One package with two modules | Five more modules, one MP3 file of 240,000 bytes, the script that makes it, and `docs/architecture/CONTRACTS.md` |
| A build from TestFlight | Shows three lines | Also plays the test sound |

### Decisions

- 2026-11-27 (kyukhin): "ok" to the milestone plan (ADR-0002, "History"),
  whose first stage ends with a build from TestFlight in which one button
  plays a test MP3 through the fake source. The text is now in the
  description of the milestone `v0.1.0` and in the epic issue #7.
- 2026-12-02 (kyukhin): "I am OK with the doc", said while the spec of E-09
  was being approved. Asked whether that meant the edit of the milestone or
  the E-02 documents of pull request #74: "I already said I'm OK". To "the
  milestone / E-02 / both": "both". The dispatcher read "both" as the
  approval of this spec, ADR-0003, ADR-0004 and `CONTRACTS.md`, and as
  accepting the recommendation of each of the four open questions, which
  are therefore closed as accepted by default, as "Open questions" shows
  them: (1) one button, the seek on the phone in
  E-08; (2) a scale of tones we synthesize; (3) the five texts in English
  only; (4) the whole contract, the sign-in part included. Each question,
  with the options not taken, is under "Open questions".
- 2026-11-30 (kyukhin): "Do not forget that the initial UI mockups must be
  developed by the designer and agreed with me; in general all design changes
  go only through me and the designer." And "yes" to "Do we leave the stub
  screens of stage 1 (the three lines of text of E-01, the one button of
  E-02) without the designer?". The rules that follow are the section
  "Design" that #62 adds to `CLAUDE.md`. For this spec: the screen of E-02 is
  a stub in the plain system look, without a mockup and without a design
  decision. No stub is in a build that goes to App Review or to the App
  Store: the designer's screens replace the stubs in stage 2, and E-15 checks
  it before the submission.
- 2026-11-29 (ADR-0003, accepted 2026-12-02): the contract `MediaSource`,
  the contract suite and the module `ContractSuite`.
- 2026-11-29 (ADR-0004, accepted 2026-12-02): keys, refs and revisions.
- 2026-12-02 (architect, after the job `check` of pull request #74 failed):
  ADR-0002 is not edited with the approval. The tool tests of the boundary
  check compare the table of ADR-0002 with the data of the check, so the two
  change together: the ticket of this epic that adds the row of
  `ContractSuite` to the data makes what ADR-0003 changes in ADR-0002 in the
  same change ("Checks", C15). What ADR-0004 changes there comes with E-13
  and with the epic that creates the SQLite wrapper (ADR-0004).
- 2026-11-30 (architect): the button is in every build of stage 1, Debug and
  Release, although the epic issue #7 says "one debug button". The reason:
  the stage is tried from TestFlight, and the delivery of E-01 archives the
  Release configuration; a button that only a Debug build holds would never
  reach the phone. It leaves the app with the stub screen in stage 2, and the
  spec of the epic that replaces the screen removes `FeatureSoundCheck`. A
  sound check that is meant to stay in the product is a screen of its own,
  with a page of the designer, and no part of this epic.
- 2026-11-29 (architect): the test sound is a tone we synthesize ourselves,
  with no voice and nobody's recording (open question 2).
- 2026-11-29 (architect): one MP3 file is stored. The 12-hour track of the
  fake source is the same frames served 1,440 times; it exists in no file.
- 2026-11-29 (architect): E-02 creates the first part of `PlayerCore`: the
  stream adapter and a minimal player. E-08 designs the real player and may
  replace everything except the adapter.
- 2026-11-29 (architect): the button gets a module of its own,
  `FeatureSoundCheck`. `FeatureAbout`, which E-14 grows into the About
  screen, stays free of the player and of the stub.
- 2026-11-29 (architect): leaving the app stops the sound, and any pause the
  app did not ask for ends the sound check. E-02 adds no background mode.
  The audio background mode comes with E-09, for the car probe (spec E-09,
  question 3, kyukhin's "yes" of 2026-12-02), and with E-08, for the player.
  The sound check stops its sound when Clam leaves the screen also when the
  app has that mode.
- 2026-11-30 (architect): the stub does the opposite of PRD §10,
  "Interruptions", on purpose. The PRD says: "a call and the navigator's
  voice pause the book, after them it continues by itself". The test sound
  stops and does not continue. The reason: it is a sound check and not a
  book, and continuing after an interruption is the audio session work of
  E-08, which builds it for the real player with the background mode.
- 2026-11-29 (architect): one button. The seek inside a 12-hour file is
  proved by a test on the simulator in this epic and on the phone in E-08
  (open question 1). This is less than ADR-0001 named for E-02 in its
  assumption A3 before this spec was approved; see "Not verified yet".
- 2026-11-29 (architect): the new texts are English only, as the lines of
  E-01 are, whose ticket #53 states the same exception (open question 3).
  Until the item of #60 about the skills is settled, every ticket of this
  epic that adds a text states the exception too.
- 2026-11-29 (architect): the whole contract is built, the sign-in part
  included, although no screen uses it before E-10 (open question 4). No
  sign-in screen is built here. The three field kinds are not all Telegram
  can ask (ADR-0003, V8): what is missing comes with the ADR before E-10.
- 2026-11-29 (architect): every automated test plays at volume 0. A run of
  `make check` on kyukhin's Mac makes no sound.

## Design

### Modules

All in `Packages/ClamKit`. The layers and what a layer may import are
ADR-0002; the contract is `CONTRACTS.md`. Neither is repeated here.

| Module | Layer | Imports from the project | Holds |
|---|---|---|---|
| `SourceAPI` | Contract | Nothing | The declarations of `CONTRACTS.md`, "Declarations" |
| `ContractSuite` | Contract (added by ADR-0003) | `SourceAPI` | The cases of `CONTRACTS.md`, "The contract suite", and the fixture type |
| `SourceFake` | Sources | `SourceAPI` | The fake source, its catalog, its controls and the test sound |
| `PlayerCore` | Core | `SourceAPI` | The stream adapter and a minimal player |
| `FeatureSoundCheck` | Phone screens | `PlayerCore`, `SourceAPI`, `Localization` | The button and its model |

The package holds `Localization` and `FeatureAbout` today, each a library
product with a test target, in language mode 6 with warnings as errors
(`Packages/ClamKit/Package.swift`). The five modules are added the same way.
The tests of `ContractSuite`, `PlayerCore` and `FeatureSoundCheck` use
`SourceFake`, which ADR-0002, rule 1, allows to test targets.

### The test sound

`Packages/ClamKit/Sources/SourceFake/Resources/scale.mp3`.

- **Format.** MPEG-1 Layer III, 48 kHz, mono, 64 kbit/s constant. 1,250
  frames of 192 bytes: 240,000 bytes, 30.000 seconds. No ID3 tag, no Xing or
  LAME frame, no bit reservoir: every frame decodes without the one before
  it. That is what lets the fake source repeat the frames.
- **Content.** Three times: the eight notes of the C major scale from C4
  (261.63 Hz) to C5 (523.25 Hz), one second each, a sine at a quarter of full
  scale with a fade of 20 ms at both ends of a note; then two seconds of
  silence.
- **How it is made.** `scripts/make-test-sound.sh` writes the file again from
  nothing: it computes the samples itself, encodes them with LAME
  (`--cbr -b 64 -m m --nores -t`) and keeps the first 1,250 frames. LAME is
  the only tool it needs besides macOS and Xcode. No check runs the script;
  the checks read the stored file. LAME is used once, on the developer's Mac:
  it is no dependency of the app or of the build and gets no line in
  ADR-0001 or in `Config/allowed-dependencies.txt`.

### The fake source

`FakeSource` conforms to `MediaSource`. The app target gives it the
`SourceID` `fake`. It lists its collections: `collections()` returns the
books in the order of its catalog. Its locators are `fake://<book>`.

A catalog is a value: books in order, their tracks in order, and for each
track its content, which is a number of frames from the start of the test
sound, repeated a number of times. The standard catalog, in its order,
"Sound check" first: the sound check screen plays the first track of the
first collection, and the car probe lists "Sound check" before "Twelve
hours" (spec E-09, C9 step 4).

| Book | Key | Track | Content |
|---|---|---|---|
| "Sound check" | `fake:sound-check` | "Rising scale", `scale.mp3` | The 1,250 frames once: 240,000 bytes, 30 seconds |
| "Twelve hours" | `fake:twelve-hours` | "Twelve hours in one file", `twelve-hours.mp3` | The 1,250 frames 1,440 times: 345,600,000 bytes, 12:00:00. A read computes its bytes; the track is never held in memory |

Later epics add books to the standard catalog by their own specs.

The controls are methods of `FakeSource` beyond the contract. Only tests use
them:

- the next calls of a named kind fail with a given `SourceError`;
- a gate: calls of a named kind wait until the test opens it, so a loading
  state and a cancellation are tested without a `sleep`;
- a track gets other content, which gives it a new revision; a track or a
  book is removed;
- a sign-in script: the forms in order and the right answers. The source then
  starts at `needsAuthorization`; the session can be ended from outside;
- `listsCollections` is false;
- the log of reads: the track, the offset and the length of every read.

The controls never make the fake break a rule of `CONTRACTS.md`. Every call
checks, in this order: a cancelled task, which throws `cancelled` (MS-4); the
gate of its kind, where it waits; for a content call, a source that is not
signed in, which throws `authorizationRequired` (MS-9); then the failure set
for its kind; then it does its work. A set failure is a failure of the
storage, which a source that is not signed in does not reach: a call that
throws `cancelled` or `authorizationRequired` leaves the failure to the next
call of its kind. `submit` and `signOut()` are no content calls, so they throw
a failure set for them in any state.

### The contract suite

What it is and what a fixture gives: `CONTRACTS.md`, "The contract suite".
`SourceFakeTests` runs every case, the optional ones included, on a
`FakeSource` with a test catalog.

The suite judges every later source, so it is tested itself:
`ContractSuiteTests` holds, for every case, a source that breaks the rule of
that case and nothing else, and the case has to fail on it.

### The first part of the player

In `PlayerCore`; both parts import `SourceAPI` and no source.

- **The stream adapter** turns a `MediaStream` into what `AVPlayer` asks of
  an `AVAssetResourceLoaderDelegate` (ADR-0003, "The link to the player"). It
  answers the content information with the size of the stream, byte-range
  access and a content type taken from `mimeType`, or else from the
  extension of `fileName`; MP3 is `public.mp3`. A type the system does not
  know is the failure "unplayable". It feeds a range with reads of at most
  256 KiB, hands each on as it arrives, and stops when the range ends or the
  player cancels it. A `SourceError` of a read ends the range and reaches the
  state of the player. The asset is created without the precise-timing option
  (ADR-0003, V3).
- **The minimal player** plays one track of a source from a given time and
  stops. Its states are idle, loading, playing and failed, with a
  `SourceError` or "unplayable". A new play replaces what plays. The end of
  the track, and any pause the app did not ask for, lead to idle. It learns
  of such a pause from the system player under it, which pauses by itself at
  an interruption (Apple, "Handling audio interruptions": "AVPlayer monitors
  your app's audio session and automatically pauses playback in response to
  interruption events"). It then frees the track, so that the system player
  cannot go on by itself when the interruption is over. It sets the audio
  session category `playback` when it plays. Its output volume is set when it
  is created.

Not in it: pause and resume, a seek while playing, the lock screen, remote
commands, the background, interruptions that resume. They are E-08.

### The sound check screen

`FeatureSoundCheck` holds a model and a view.

The view is the stub of "Behavior": a standard button and a standard text,
built as `AboutView` of `FeatureAbout` is. It sets no color, font, size or
spacing; everything of the look is the system default. It stops the sound
when the scene goes to the background. The button and the line have
accessibility identifiers, as the lines of `AboutView` have, and the UI test
finds them by these.

The model gets a `MediaSource` and the player. On a tap it asks the source
for its collections, takes the first track of the first one and plays it from
the start. Nothing in the module names the fake source: handed another source
that lists its collections, it plays that source's first track. A source
whose `listsCollections` is false throws `invalidRequest` from
`collections()` (MS-14), and the screen shows that as its failure. A source that
lists no collection, or whose first collection has no track, is the failure
`notFound`: nothing was found to play. The word in the line of a failure is the
name of the case of `SourceError` without its associated values, or
`unplayable`.

The five texts are keys of the String Catalog of `Localization`, in English,
with an accessor type next to `AboutStrings`.

### Assembly

The app target, which E-01 creates in its T3, makes the fake source with the
standard catalog, the player and the model when the process starts, and
shows the view of `FeatureSoundCheck` under the view of `FeatureAbout`. It
holds no text for the user. It is the only target that names `SourceFake`,
apart from test targets. The launch argument `-ClamOutputVolume` sets the
output volume of the player, from 0 to 1; without it the volume is 1. The UI
tests pass 0.

No background mode, no entitlement and no usage description is added.

### Checks

- **`boundaries`** (E-01, T6): the check holds the rules of ADR-0002 for the
  five modules, each in the layer of "Modules", and one new rule: only test
  targets depend on `ContractSuite`. Its data,
  `Tools/ClamChecks/Sources/ClamChecksCore/LayerTable.swift`, holds the ten
  rows of the table of ADR-0002, and the row of `ContractSuite`, in the
  Contract layer, is the one with the mark for a module made for tests
  (spec E-01, "What `boundaries` holds"). `SourceAPI`, `ContractSuite`,
  `SourceFake`, `PlayerCore` and `FeatureSoundCheck` fit rows that exist.
  The ticket that added the row of `ContractSuite`, with the mark (T2),
  changed in the same change what ADR-0003 changes in ADR-0002 (the row of
  `ContractSuite` in its table and its graph, and rule 7), the tests of
  `BoundaryRulesTests` that compare that table with the data or said that no
  row was marked or was for `ContractSuite`, and the "History" of ADR-0002.
  The tool tests compare the table with the data, so the two change
  together, and `make check` stays green (C15). What ADR-0004
  changes in the table is not part of this epic (ADR-0004, "What this
  changes in ADR-0002").
- **`dependencies`** (E-01, T5): `Config/allowed-dependencies.txt` stays
  empty.
- **`swift format`** (E-01, T1) covers the new Swift files.
- **The checks of E-03.** `scale.mp3` holds NUL bytes, so it is a binary file
  to the tool: its name and its size are checked, and 240,000 bytes is under
  the 1 MiB of `tracked-files`. No pattern, no exception and no line of
  `.gitignore` is added.
- **The review bot** skips `**/*.mp3` by default (CodeRabbit's
  documentation, "Choose which files are reviewed", read on 2026-11-29).
  `.coderabbit.yaml` does not change.

### Not verified yet

- **The phone.** That the resource loader plays on an iPhone as it does on
  the Mac and on the simulator (ADR-0003, L3 to L5, A1). C12 answers it for
  playing.
- **The rest of assumption A3 of ADR-0001.** Until this spec was approved,
  that ADR named E-02 as the place where A3 is verified on the fake source:
  playing and seeking, a 12-hour file included, also in the background. This
  epic verifies playing on the phone (C12) and the seek in a 12-hour file on
  the simulator (C9). The seek on the phone and the background are not
  verified here: they wait for E-08. That narrowed a row of an accepted ADR:
  since this spec was approved, A3 of ADR-0001 names E-02 for those two and
  E-08 for the seek on the phone and for the background, with a line in its
  "History".
- **Sound on the GitHub runner.** No longer asked: no job runs on GitHub
  (spec E-03, "Decisions", 2026-12-10).
- **Xcode 26.6.** Answered: the declarations compiled in the `compat` job of
  E-01 (its T4) on 2026-12-03 (ADR-0003, A2). kyukhin had that job removed
  on 2026-12-08 (spec E-09, "Decisions"), so no later change is built with
  Xcode 26.6.

### Not in E-02

`PositionStore`, `ListeningCore` and `LibraryCore` (E-13, E-07); the real
player (E-08); any screen of the product, its look and its mockup (E-05 and
the epics of the screens); Russian and Greek (E-06); the sign-in screen
(E-10); Telegram and TDLib (stage 3 of `v0.1.0`); keeping a book on the phone
(E-18).

## Test plan

What the rows need of E-01, by the tickets of its spec: every row needs T2;
C2 needs T5 and T6; C15 needs T6; C11 needs T3; the `compat` part of C1 needs T4; C12 needs
T9, with T7 and T8 before it.

| No. | Acceptance criterion | Ticket | Proved by |
|---|---|---|---|
| C1 | `SourceAPI` declares what `CONTRACTS.md`, "Declarations", declares and imports Foundation only. It builds in language mode 6 without a warning. The identifier types encode to a plain string and decode back | — | QA reads the module against `CONTRACTS.md`; `make check`; the `compat` job for Xcode 26.6; unit (`SourceAPITests`): `IdentifierCodingTests` (each of the six identifiers is a plain JSON string and decodes back; an object with `rawValue` decodes into none), `ContractUsabilityTests` (an actor and a stream that conform, every method called through `any MediaSource` and `any MediaStream`, every error caught as a `SourceError` without a cast), `DeclarationTests` |
| C2 | The boundary check of E-01 passes on the repository with the five modules, each held to the layer that "Modules" names. It fails when a target that is not a test target depends on `ContractSuite`. No target except the app target and test targets depends on `SourceFake`. `Config/allowed-dependencies.txt` has no entry. The table of ADR-0002 changes with the data of the check: C15 | — | tool tests: a fixture for the new rule, kept as T6 of E-01 keeps the fixtures of the check; `make lint` on the repository. T2: `BoundariesCheckTests` on the stored fixture `contract-suite`, read with the table of the repository: `aLibraryTargetThatDependsOnContractSuiteFails` (directly and through another library), `aLibraryTargetThatImportsContractSuiteFails`, `aTestTargetThatDependsOnContractSuiteAndImportsItPasses` (also `SourceAPITests`, whose row imports nothing, and the UI tests), and the control `theMarkIsWhatTheCasesOfContractSuiteTurnOn`; on the fixture `clean`, which has `ContractSuite` and test targets that use it: `aCleanFixtureWithAModuleInEveryRowPasses`, `theCleanFixtureHasAModuleInEveryRowOfTheTable`, `theTelegramSourceMayNotDependOnContractSuiteButItsTestTargetMay`. `BoundaryRulesTests` on source text with the table of the repository: `aLibraryTargetThatImportsContractSuiteFails`, `aTestTargetAndTheUITestsImportContractSuiteWhateverTheirRowSays`, `contractSuiteIsHeldToItsOwnRow`. T11 (#109): `boundaries` does not read what the targets of the project link (E-01, "The Xcode project"), so QA reads `Clam.xcodeproj/project.pbxproj`: `SourceFake` is a package product of the app target `Clam` only, together with `SourceAPI`, `PlayerCore` and `FeatureSoundCheck`, which `App/ClamApp.swift` imports, and `ClamUITests` links no product; no target of `Packages/ClamKit` that is not a test target depends on `SourceFake`; `make lint` passes on the repository, and `Config/allowed-dependencies.txt` has no entry |
| C3 | `ContractSuite` has a case for every row of the table in `CONTRACTS.md`, "The contract suite". Every case fails on a source that breaks its rule | — | unit (`ContractSuiteTests`): for every case a source that breaks that rule and nothing else. T6 and T7, the sixteen cases: `theCaseOfTheFaultFindsItAndNamesItsRule` and `everyOtherCasePassesOnTheFaultySource`, each over the 67 faults of `FaultySource` (a `FakeSource` behind one changed answer; T7 adds 47 for its seven cases and one for the listing of a second instance in the case of keys), `everyRuleOfEveryCaseHasAFault`, the control `everyCasePassesOnTheSameSourceWithoutAFault`, `everyCasePassesOnASourceThatReturnsFewerBytesThanAsked`, `theReadsAtTheSameTimeAreAllUnderWayTogether` (the gate of the fake holds the reads of the task group until all twelve wait), `theListHoldsTheCasesOfTheTableInItsOrder`, `aCaseShowsAndIsKnownByItsName`, `aFixtureWithoutAnOptionalPartLeavesOutOnlyTheCaseThatNeedsIt`, `aFixtureWithEveryOptionalPartRunsTheWholeList`, `aViolationSaysTheRuleAndWhatTheCaseSaw` |
| C4 | `FakeSource` passes every case of the suite, the optional ones included | — | contract test on `SourceFake`: one parameterized test over the list of cases. T6 and T7: `FakeContractTests`: `theFakeSourcePasses` over the list for the fake's fixture, all sixteen cases, on a test catalog, with sources signed in by a sign-in script and a replace hook that changes the content of the sample; `theListForTheFakesFixtureIsTheWholeList`; `theFixtureSaysWhatTheCatalogHolds`; `theFixturesSourceIsSignedInWithTheScriptOfTheFixture`; `theReplaceHookChangesTheContentOfTheSample` |
| C5 | The standard catalog holds the two books of "The fake source". `collections()` returns the books of a catalog in its order: for the standard catalog "Sound check" first and "Twelve hours" second. The 12-hour track reports 345,600,000 bytes, and a read at any offset returns the bytes of the test sound at that offset modulo 240,000 | — | unit: `theStandardCatalogListsSoundCheckFirst`, and a catalog of three books in a chosen order listed in that order; reads at the first byte, across the joint of two repetitions and at the last byte. T4: `FakeSourceTests`: `theStandardCatalogListsSoundCheckFirst`, `aCatalogOfThreeBooksIsListedInItsOwnOrder`, `aBookWithoutATrackHasAnEmptyListAndAShortTrackItsOwnSize` (42 frames: 8,064 bytes, 1.008 seconds), the keys, refs and revisions, the errors of each call and `aCallFromACancelledTaskThrowsCancelled`; `FakeReadTests`: `theTwelveHourTrackIs345600000Bytes`, `aReadAtTheFirstByteOfTheTwelveHourTrackIsTheStartOfTheTestSound`, `aReadAcrossTheJointOfTwoRepetitionsWrapsToTheStartOfTheTestSound`, `aReadAtTheLastByteOfTheTwelveHourTrackIsTheLastByteOfTheTestSound`, `aReadAtTheSizeIsEmpty`, `aReadAtAnyOffsetIsTheTestSoundAtThatOffsetModulo240000`, `aRangeOutsideTheFileIsAnInvalidRequest`; `FakeCatalogTests` (sizes, durations, what is no catalog) |
| C6 | The controls of the fake source: a failure set for a kind of call is thrown by the next call of that kind that MS-4 and MS-9 do not refuse; a gated call waits until the gate opens and throws `cancelled` if its task is cancelled first; a track with new content has the same key, a new revision, and its old stream throws `contentChanged`; a removed track and a removed book are `notFound`; the sign-in script moves through its forms and rejects a wrong answer; the log lists every read | — | unit (`SourceFakeTests`), every suite with a time limit of 1 minute and every wait ended by an event. T5: `FakeFailureTests`: `aFailureIsThrownByTheNextCallsOfItsKindAsManyTimesAsSet` and `aCallOfAnotherKindIsNotTouched` (each over the eight kinds of call), `aFailureThatIsClearedIsNoLongerThrown`, `aFailureSetAgainReplacesTheOneBefore`, `eachFailureIsThrownWithItsOwnError`, `aCallFromACancelledTaskDoesNotCount`, `aFailureSetWhileACallWaitsIsThrownByIt`, `aContentCallThatNeedsTheSignInLeavesTheFailureForTheFirstCallAfterIt` (over the six content calls), `aFailureOfSubmitOrSignOutIsThrownInAnyState`; `FakeGateTests`: `aGatedCallWaitsUntilTheGateOpensAndThenEnds` (over the eight kinds), `aGatedCallReturnsItsValueAndOtherKindsPassMeanwhile`, `anOpeningReleasesEveryWaitingCallUntilTheGateClosesAgain`, `aWaitingCallWhoseTaskIsCancelledThrowsCancelledBeforeTheGateOpens`, `aCancellationAfterTheOpeningChangesNothing`, `aCallEndsOnceWhenTheOpeningAndTheCancellationComeTogether` and `aCallCancelledOnItsWayToTheGateThrowsCancelled` (200 times each), `theGateDoesNotHoldACallWhoseTaskWasCancelledBefore`, `aCallPassesAnOpenGateAndAGateThatWasNeverClosed`, `aWaitForCallsThatAlreadyWaitReturnsAtOnce`, `aWaitForCallsEndsWhenItsTaskIsCancelled`, `aWaitFromACancelledTaskEndsWithoutRegistering`, `aWaitCountsOnlyTheCallsOfItsKind`; `FakeContentChangeTests`: `aTrackWithNewContentKeepsItsKeyAndGetsANewRevision`, `moreRepeatsOfTheSameFramesAreNewContent`, `theSameContentAgainKeepsTheRevisionAndTheStream`, `aChangeOfOneTrackLeavesTheOtherTracksAlone`, `aReadThatWaitedWhileTheContentChangedThrowsContentChanged`, `readsWhileTheContentChangesGiveTheOldBytesOrContentChanged`, `aRemovedTrackIsNotListedAndNotFound`, `aRemovedBookIsNotListedAndNotFound`, `theLastTrackOfABookCanBeRemovedAndTheBookStays`, `aControlForATrackThatIsNotThereIsNotFound`, `aControlForABookThatIsNotThereIsNotFound`, `aTrackOrABookRemovedTwiceIsNotFoundTheSecondTime`; `FakeSignInTests`: `aSourceWithAScriptStartsAtTheFirstForm`, `everyContentCallThrowsAuthorizationRequiredWhileNotSignedIn` (after `signOut()` and after the end of the session from outside), `rightAnswersLeadThroughTheFormsToReady`, `aWrongAnswerIsRejectedWithItsKindAndTheFormStays`, `anAnswerToAnotherFormOrWithoutAFieldIsAnInvalidRequest`, `anAnswerForAKindTheFormDoesNotAskForIsIgnored`, `twoAnswersAtTheSameTimeMoveTheStateOnOnce`, `theEndOfTheSessionLeadsToTheFirstFormAgain`, `withoutAScriptTheEndOfTheSessionChangesNothing`, `twoStreamsOfStatesSeeEveryChangeInOrder`, `aStreamMadeLaterStartsAtTheCurrentState`, `streamsSeeTheSameOrderWhenTheChangesComeFromManyTasks`, `cancellingStreamsWhileTheSessionChangesLeavesTheSourceWorking` (100 times), `aSignOutDuringAnOpenGivesAStreamOrAuthorizationRequired` (300 times), and what is no script; `FakeReadLogTests`: `theLogListsEveryReadWithWhatWasAskedAndReturned`, `aReadThatFailsIsLoggedWithItsError`, `readsAtTheSameTimeAreAllLogged`, `aReadIsLoggedWhenItStartsAndCompletedWhenItEnds`, `theLogIsTheSameForEveryStreamOfTheSourceAndNotSharedWithAnother`, `aNewSourceHasReadNothing`, `aSourceThatDoesNotListItsCollectionsSaysSoAndRefusesTheList` |
| C7 | `scale.mp3` is what "The test sound" says: 240,000 bytes; 1,250 frames; every frame header says MPEG-1 Layer III, 48 kHz, mono, 64 kbit/s, no padding; no tag before or after the frames; `main_data_begin` is 0 in every frame. `scripts/make-test-sound.sh` exists and names LAME as its only tool | — | unit (`SourceFakeTests`): `TestSoundTests` (the size, the 1,250 frames from byte 0 to the end, every header, `main_data_begin`, no tag at either end, a bundle without the file) walks the resource with `walkFrames`, and `MP3FrameWalkTests` gives the walk damaged copies (an ID3v2 header, the padding bit, `main_data_begin` other than 0, a byte cut from the end, an ID3v1 tag, a Xing or Info frame, another version, layer, bitrate, sample rate or channel mode, a CRC) and sees each refused; `make lint`; QA reads the script and does not have to run it. How it sounds: C12 |
| C8 | The adapter answers the content information with the size and `public.mp3`; feeds a range with reads of at most 256 KiB; stops reading when the range is cancelled; reads nothing outside the range; passes a `SourceError` of a read on as the failure of the player | — | unit (`PlayerCoreTests`), on the fake source with its log, its gate and its failures. The part that touches the request objects of AVFoundation is proved by C9. T8, every suite with a time limit of 1 minute and every wait ended by an event, on a stand-in for the request of the player: `ContentInformationTests`: `anAudioMpegTrackIsItsSizeByteRangeAccessAndPublicMP3`, `withoutAMIMETypeTheExtensionMP3GivesPublicMP3`, `aMIMETypeAndAnExtensionTheSystemDoesNotKnowAreUnplayable`, `aTypeThePlayerDoesNotAllowIsUnplayable`, `aTypeThePlayerAllowsIsAnswered`, `theContentInformationComesBeforeTheBytesOfTheSameRequest`, `theContentTypeComesFromTheMIMETypeOrElseFromTheExtension` (19 cases); `RangeFeedingTests`: `aRangeIsFedWithReadsOfAtMost256KiBInOrderUntilItIsComplete` (the log at every hand-over), `aRangeThatAsksForAllDataIsFedToTheEndOfTheStream`, `aRangeOfTheLargestLengthEndsAtTheEndOfTheStream`, `afterAShortReadTheNextReadStartsWhereTheBytesEnded`, `aRangeLongerThanTheStreamEndsAtItsEnd`, `aRangeWithNothingOfTheStreamInItIsFinishedWithoutARead`, `aRequestForNeitherInformationNorBytesIsFinished`, `twoRangesAtTheSameTimeAreEachFedRight`; `CancellationTests`: `aCancelledRangeStartsNoFurtherReadAndGetsNoBytes`, `theBytesOfAReadInFlightAtTheCancelAreNotHandedOn`, `aCancelInTheMiddleOfARangeStopsItAfterTheBytesBefore`, `aCancelBeforeTheFirstReadReadsNothing`, `aCancelOfOneRangeLeavesTheOtherFeeding`, `aCancelOfAFinishedOrUnknownRequestChangesNothing`, `anAdapterThatIsGoneStopsItsReading`; `ReadErrorTests`: `aSourceErrorOfAReadFinishesTheRequestAndReachesTheOwner` (six errors), `anErrorInTheMiddleOfARangeEndsItAfterTheBytesBefore`, `anErrorOfOneRangeLeavesTheNextRangeAlone`, `aReadOfTheWrongLengthEndsTheRequest`; `StreamAssetTests`: `theAssetKeepsTheAdapterAsTheDelegateOfItsResourceLoader`, `theURLIsNoAddressAVFoundationLoadsByItself`, and, with AVFoundation loading the asset through the adapter without a player and without sound, `theSoundCheckTrackLoadsThroughTheResourceLoader` and `anUnplayableTrackDoesNotLoadAndTheOwnerLearnsWhy` |
| C9 | The player plays through the adapter on the simulator. A track of 1 second goes loading, playing, idle. The 12-hour track started at 11:00:00 is playing within 5 seconds, and the log of the fake source shows less than a quarter of the file read. A failure set on the fake source gives the state failed with that error | — | unit (`PlayerCoreTests`) on the simulator, at volume 0; no `sleep`: the tests wait for a state with a time limit. T9, every player at volume 0, every wait ended by an event or by a limit of 10 seconds of the time the test process ran (a stop of the whole process, which a heartbeat on a queue of its own measures, does not count, and a blocked main actor does; `StallLedgerTests`), the suite of the player run one test at a time: `MinimalPlayerTests`: `aTrackOfOneSecondGoesLoadingPlayingIdleInThisOrder` (42 frames, the item freed at the end), `whileTheOpenWaitsTheStateIsLoading`, `theStateIsPlayingWhenTheSystemPlayerPlaysAndNotBefore`, `theTwelveHourTrackStartedAt11HoursPlaysWithin5SecondsAndReadsLessThanAQuarter` (also at 11:00:00, and read at byte 316,800,000), `aStartBeforeZeroPlaysFromTheStart`, `aStartAfterTheEndLeadsToIdle`, `aFailureOfOpenGivesFailedWithThatError` and `aFailureOfAReadGivesFailedWithThatError` (five errors each), `aTrackOfATypeTheSystemDoesNotKnowGivesUnplayable`, `aTrackWhoseBytesAreNoSoundGivesUnplayable`, `theFirstFailureOfTheReadsIsTheState`, `aSecondFailureOfThePlayChangesNothing`, `aFailureOfAnEarlierPlayDoesNotReachTheNextOne`, `aNewPlayReplacesWhatPlays`, `aNewPlayWhileTheFirstBytesOfAnotherTrackDoNotComePlaysTheNewTrack`, `aNewPlayWhileLoadingReplacesTheLoad`, `stopLeadsToIdleAndNoReadFollows`, `stopWhileLoadingLeadsToIdleAndLeavesTheNextPlayAlone`, `stopWhileIdleChangesNothing`, `twoPlayersPlayAtTheSameTimeAndStopApart`, `theVolumeOfTheSystemPlayerIsTheOneGivenAtCreation`, `aVolumeOutsideZeroToOneIsCutToIt`, `theCategoryOfTheAudioSessionIsPlaybackWhileItPlays` (from `ambient`, and from `playback` with a mode and an option), `aStreamStartsAtTheCurrentStateAndSeesEveryChange`, `theStreamsEndWhenThePlayerIsGone`, and in `UnaskedPauseTests.swift` `aPauseFromOutsideInTheMomentOfPlayLeadsToIdle`, `aPauseFromOutsideBeforeItPlaysLeadsToIdle` and `aPauseRightAfterTheSystemPlayerReportedPlayingGoesThroughPlaying` (the state is playing only when the system player reports that it plays; the second and the third on a stand-in for the system player, whose status never changes in the second and goes to playing and back in the third); the close of the adapter, on the stand-in for the request of the player: `AdapterCloseTests`: `aCloseFinishesAnOpenRequestAndStopsItsReading`, `aRequestAfterTheCloseIsFinishedAtOnceWithoutARead`, `aCloseLeavesFinishedAndCancelledRequestsAlone` |
| C10 | The model of the screen, on the fake source: a tap leads through loading to playing with the first track of the first collection; while a call is gated the state is loading and a second tap does nothing; a failure shows as failed with the name of the error, and so does a source that does not list its collections, with `invalidRequest`; "Stop" and the end of the sound lead to idle | — | unit (`FeatureSoundCheckTests`) on the simulator, with the controls of the fake source and the player at volume 0. T10, every suite with a time limit of 2 minutes, the suites run one at a time, and every wait ended by an event (the states of the model are awaited through `Observations`) or by a limit of 60 seconds: `SoundCheckModelTests`: `beforeATapTheScreenIsIdleWithTheButtonAndNoLine`, `aTapLeadsThroughLoadingToPlayingWithTheFirstTrackOfTheStandardCatalog` (the log of the fake holds reads of the first track only, and the button and the line follow the table), `theTrackThatPlaysIsTheFirstOfTheFirstCollectionWhateverTheCatalogHolds` (two books of two tracks each), `whileACallIsHeldTheStateIsLoadingAndASecondTapDoesNothing` (the gate on each of `collections`, `tracks`, `open` and `read`: loading, the button disabled, two more taps change nothing, and after the opening each of `collections()`, `tracks(in:)` and `open` was called once), `stopWhilePlayingLeadsToIdleWithTheButtonAndNoLine`, `aTapAfterStopPlaysAgain`, `theEndOfTheSoundLeadsToIdleWithTheButtonAndNoLine` (a first track of 42 frames, two rounds, the whole file read), `leavingWhileTheSoundPlaysStopsItAndTheScreenIsIdle`, `leavingWhileTheCallsOfTheSourceWaitEndsThemAndTheScreenIsIdle`, `leavingWhileThePlayerWaitsForItsBytesEndsThePlayAndTheScreenIsIdle`, `leavingWhileIdleChangesNothing`; `SoundCheckFailureTests`: `aFailureOfTheSourceShowsAsFailedWithTheWordOfTheError` (a failure set for each of `collections`, `tracks`, `open` and `read`, six errors each), `aTapAfterAFailurePlaysWhenTheFailureIsGone`, `aSecondFailureReplacesTheFirstOneInTheLine`, `aSourceThatDoesNotListItsCollectionsShowsInvalidRequest`, `aTrackTheSystemDoesNotKnowShowsUnplayable`, `aSourceThatListsNoCollectionShowsNotFound`, `aFirstCollectionWithoutATrackShowsNotFound`, `leavingAfterAFailureLeadsToIdleAndNoLine`, `everyErrorOfTheContractHasItsOwnWordWithoutItsAssociatedValues`, `theWordOfAnUnplayableTrackIsUnplayable`. That the view stops the sound at the background, and its two controls and their identifiers, QA reads; the phone shows it in steps 5 and 6 of C12 |
| C11 | In the app the screen shows the three lines of E-01 and the button. A tap shows "Stop" and "Playing". A tap on "Stop" shows "Play test sound" again | — | UI test on the simulator, launched with `-ClamOutputVolume 0`. T11 (#109): `SoundCheckScreenUITests`: `testTheScreenShowsTheThreeLinesAndTheButtonWithNoLineUnderIt` (the three lines, the button "Play test sound" enabled, no line) and `testATapPlaysAndStopLeadsBackToIdle` (a tap: "Stop" and "Playing"; a tap on "Stop": "Play test sound" again and no line), every wait ended by the event of a predicate within 30 seconds, the elements found by identifiers written out in the test; `AboutScreenUITests` launches with the same argument and says that the screen has one button, the one of the sound check, and no other control. QA reads `App/ClamApp.swift`: the objects are made once per process, the value of `-ClamOutputVolume` reaches the player, the volume is 1 without it, a value that is no number is 0, a number outside 0 to 1 is cut to it by the player, and a negative value written as `-1` (or the form `-ClamOutputVolume=0`) is read by `UserDefaults` as a missing key and gives 1; the argument matters only for the UI tests, which pass 0 |
| C12 | On kyukhin's phone, in a build from TestFlight, the test sound is heard, and it stops and stays stopped when Clam leaves the screen, when the phone is locked, at a call and when the headphones are disconnected | — | by hand on the device, kyukhin, steps below. T11 (#109) is the last ticket, so a build of its tree holds the whole epic. AC4 of #109, by QA: the built `Info.plist` has no `UIBackgroundModes` and no key that ends with `UsageDescription`, the app has no entitlements file, and no condition of a build configuration hides the button, so the Release archive of `make archive` holds it as Debug does |
| C13 | A pause that the minimal player did not ask for leads to idle, and nothing plays again by itself: when the system player under it is paused from outside, as the system does at an interruption and when the headphones are pulled out, the state is idle, the track is freed, and a later play of that system player starts no sound | — | unit (`PlayerCoreTests`) on the simulator, at volume 0. On the phone: steps 6 to 8 of C12. T9: `aPauseFromOutsideLeadsToIdleAndNothingPlaysAgainByItself` (`MinimalPlayerTests`, in `UnaskedPauseTests.swift`): the system player paused from outside while a read ahead is in flight; idle, the item freed, the read ended and the stream released; a later `play()` of the system player waits with no item to play (`AVPlayer.WaitingReason.noItemToPlay`), never reports playing, and reads nothing; `aPauseFromOutsideInTheMomentOfPlayLeadsToIdle`: the system player paused from outside in the moment it is asked to play; idle and the item freed, with playing in between only if the system player reported it; `aPauseFromOutsideBeforeItPlaysLeadsToIdle`: a stand-in for the system player that is stopped within `play()`, so only its rate tells of it, as the system player of iOS 26.4 does; idle without playing, and the item freed; `aPauseRightAfterTheSystemPlayerReportedPlayingGoesThroughPlaying`: a stand-in for the system player that reports playing within `play()` and paused right after, as the system player of iOS 27.2 can; playing, then idle, and the item freed |
| C14 | The five texts of the stub are keys of the String Catalog of `Localization` with an English text each and no other language, so a phone set to Russian or Greek shows English | — | unit (`LocalizationTests`), as `AboutStringsTests` proves it for the lines of E-01. T10: `SoundCheckStringsTests`: `theButtonSaysPlayTestSound`, `theButtonSaysStopWhileItPlays`, `theLineSaysLoadingWithTheEllipsisCharacter`, `theLineSaysPlaying`, `theFailureLinePutsTheWordAfterTheColon` and `theFailureLineKeepsTheWordAsItIs` (the key with `%@`, with a value), `theCatalogStillOffersEnglishOnly` |
| C15 | The change that adds the row of `ContractSuite` to `LayerTable.swift`, with the mark for a module made for tests, also changes ADR-0002 as ADR-0003 says: the row of `ContractSuite` in the Contract layer of its table, on which only test targets depend, the graph, and rule 7. In the same change the tests of `BoundaryRulesTests` that compare the table with the data, or say that no row is marked or is for `ContractSuite`, follow, and ADR-0002 gets a line in its "History" that names ADR-0003. Nothing of ADR-0004 enters the table or the data. `make test-tools` and `make check` pass | — | `make check`; QA reads ADR-0002 against ADR-0003, and `LayerTable.swift` and its tests against ADR-0002. T2: `BoundaryRulesTests`: `theTableHoldsTheTenRowsOfAdr0002InItsOrder`, `theTableHoldsTheMayImportColumnOfAdr0002ForEveryRow`, `theTableOfTheRepositoryMarksExactlyTheRowOfContractSuite` (the rows that ADR-0002 says only test targets depend on are the marked rows), `theTableHoldsNothingOfAdr0004Yet`, `theFrameworkBansAreTheNeverEntriesAndCarPlay`, `theTableFileHoldsNoLogic`; `BoundariesCheckTests`: `supportKitFitsNoRowOfTheTableOfTheRepositoryAndIsNotMarked` |

C12, by hand, in a build of the tree of the last ticket, delivered on
kyukhin's word (E-01, "Getting a build into TestFlight"):

1. Put the phone into silent mode and set the volume to the middle. Open
   Clam. Expected: the three lines and the button "Play test sound".
2. Tap the button. Expected: within 1 second a rising scale of eight notes;
   the button says "Stop" and the line says "Playing".
3. Listen to the end. Expected: the scale sounds three times, with two
   seconds of silence after each; after 30 seconds the button says "Play test
   sound" again.
4. Turn on airplane mode and tap the button. Expected: the same sound. Turn
   airplane mode off again.
5. Wait until the sound of step 4 has ended and the button says "Play test
   sound". Tap the button. While it sounds, go to the Home Screen and come
   back. Expected: the sound stopped when Clam left the screen; the button
   says "Play test sound".
6. Tap the button. While it sounds, lock the phone, then unlock it. Expected:
   the sound stopped at the lock; the button says "Play test sound".
7. Tap the button. While it sounds, let somebody call the phone, and decline
   the call. Expected: the sound stops when the phone rings and does not
   start again after the call; the button says "Play test sound".
8. Connect headphones, wired or Bluetooth, and tap the button. While it
   sounds, disconnect them. Expected: the sound stops and does not go on
   from the speaker of the phone; the button says "Play test sound".
9. Tap the button, then tap "Stop". Expected: silence at once.

Expected at every step: no permission prompt and no line "The test sound did
not play". If that line appears, kyukhin tells the dispatcher the word after
the colon.

## Open questions

None open. The dispatcher read kyukhin's "both" of 2026-12-02 as accepting
the recommendation of each of the four ("Decisions"), and the spec is
written for it. kyukhin did not answer the four one by one, so each is
closed with its recommendation and marked "accepted by default" (CLAUDE.md,
"Agreeing documents with kyukhin", item 3; rule 7 of the spec rules). The
questions keep their numbers, which the text above cites.

What the four mean for the designer, by the rules that "Decisions" names
under 2026-11-30: under every option the only screen of this epic is the
stub, so none of them needs a mockup. Question 1 is about a second control
on the stub. Question 2 is about a sound, not about the look. Question 3 is
about the texts of the stub. Question 4 builds no screen at all.

1. **Does kyukhin also hear, in stage 1, a seek inside a 12-hour file on the
   phone?** It is the riskiest assumption of the stack (ADR-0001, A3). On
   2026-11-29 it held on the Mac and on the simulator (ADR-0003, L4, L5).
   - (a) No. One button, as the plan says. The seek in the 12-hour track is
     proved by a test on the simulator in this epic (C9) and on the phone in
     E-08, where the slider appears.
   - (b) Yes. A second button, "Play from hour 11 of 12", with one more text,
     one more UI test and one more step of C12. It is a part of the same
     stub: the system look, no designer, in no build for the store.

   Recommendation: (a). The player gets its real form in E-08 anyway, and no
   epic between now and E-08 depends on the answer. Accepted by default on
   2026-12-02: (a).
2. **What the test sound is.**
   - (a) A rising scale of plain tones that we synthesize: ours without any
     doubt, and the same in every language.
   - (b) A spoken English phrase made with a voice of macOS. Closer to an
     audiobook; whether Apple's license lets such a recording into a public
     repository is not checked.
   - (c) A recording kyukhin gives.

   Recommendation: (a). Accepted by default on 2026-12-02: (a).
3. **Russian and Greek for the five texts of the sound check.** The
   developer's and QA's skills say every string gets both translations
   (#60); E-01 leaves its screen English until E-06.
   - (a) English only. The stub is in no build for the store and leaves the
     app in stage 2. The spec of E-06 decides about any of its keys that
     still exist then.
   - (b) Translate the five texts now.

   Recommendation: (a). Accepted by default on 2026-12-02: (a).
4. **How much of the sign-in part of the contract is built in this epic?**
   Neither option builds a screen: E-02 shows no sign-in, as a stub or
   otherwise. The sign-in screen is E-10's. It stays in the product, so its
   page is drawn by the designer and approved by kyukhin before the spec of
   E-10 is approved. The declarations are in `SourceAPI` under both options:
   `MediaSource` is one protocol. Under both they hold three field kinds,
   and that is not all Telegram can ask: an e-mail address is missing, and
   two states of its sign-in have no field at all (ADR-0003, V8 and the
   check). The ADR before E-10 adds what is missing, so the sign-in part
   changes before Telegram arrives, whichever option is taken.
   - (a) All of what the contract says today: the declarations, a sign-in
     script in the fake source and the sign-in case of the suite (MS-9 to
     MS-11). `CONTRACTS.md`, `SourceAPI`, the fake source and the suite say
     the same from the first day, and the change of E-10 lands in all four
     at once. MS-9 to MS-11 do not depend on the number of kinds, so what is
     built here is extended then and not thrown away.
   - (b) The declarations only. The fake source is always `ready`; the
     script and the case are built once, in E-10, against the full list of
     kinds. Until then the suite has one case less than the table of
     `CONTRACTS.md`, and nothing tests MS-9 to MS-11.

   Recommendation: (a), by a smaller margin than in the first draft. That
   draft took the three kinds for all that the first source needs; they are
   not, so a change of the sign-in part before E-10 is certain and no longer
   only possible. What speaks for (a) is that the contract, its code and its
   tests stay one thing; what speaks for (b) is a smaller E-02. The design
   rule does not change the choice, because no screen is built either way;
   it adds one risk to both options: the page of the sign-in screen can need
   more from a form than `AuthField` carries, the length of a code for
   example. Accepted by default on 2026-12-02: (a).

## History
- 2026-11-29: first draft.
- 2026-11-30: brought onto the `master` of that day and corrected before
  kyukhin's first reading; the status stays `draft`.
  - kyukhin's decision of 2026-11-30 on design is recorded. The screen is a
    stub of stage 1: the system look, no mockup, no design decision, in no
    build for App Review or the App Store. "On the phone" lists what the
    screen holds instead of a drawing of it. The decision about the builds
    that carry the button follows the rule: the stub leaves the app in stage
    2, and `FeatureSoundCheck` with it. "The sound check screen" says that
    the view sets nothing of the look.
  - "Open questions" says what each question means for the designer.
    Question 4 is reworded: neither option builds a screen, and the
    declarations are in `SourceAPI` under both. The four recommendations
    stand.
  - What E-01 has made since the draft, and the names of its tickets: "Read
    first", the row `make test`, "Modules", "The sound check screen",
    "Assembly", "Checks", "Not verified yet" and the paragraph before the
    table of the test plan.
- 2026-11-30, after QA's check 1 (`docs/qa/0007.md`); the status stays
  `draft`.
  - B1: the three field kinds are not all Telegram can ask (ADR-0003, V8).
    The decision about the whole contract says so. Open question 4 gives its
    reasons anew; its recommendation stands, by a smaller margin.
  - N2: the rows C13 (a pause that nobody asked for) and C14 (the texts in
    English only) are new, and C12 has nine steps, with the lock, a call and
    the headphones. "The first part of the player" says how the minimal
    player learns of such a pause and why nothing plays again.
  - N3: "Decisions" says that the stub does the opposite of PRD §10,
    "Interruptions", on purpose, and why.
  - N4: "Not verified yet" and "Decisions" say that this epic verifies less
    of assumption A3 than ADR-0001 names for it.
  - N7: the model plays the first track only of a source that lists its
    collections; C10 has the other case.
  - N12: the row `make lint`, "Checks" and C2 no longer assume how T6 of E-01
    is cut.
  - N1: the pointer to the design rules names the section that #62 adds to
    `CLAUDE.md`.
  - For kyukhin's reading: "On the phone" and "Decisions" say that the button
    is in the Release builds of stage 1 too, although the epic says "one
    debug button", and why. A ticket that adds a text states the English-only
    exception (QA's N10).
- 2026-12-02: approved by kyukhin, together with ADR-0003, ADR-0004 and
  `CONTRACTS.md`. His words, translated: "I am OK with the doc", said while
  the spec of E-09 was being approved; asked whether that meant the edit of
  the milestone or the E-02 documents of pull request #74, "I already said
  I'm OK"; and to "the milestone / E-02 / both", "both". The dispatcher read
  "both" as the approval of the E-02 documents and as accepting the
  recommendation of each of the four open questions, as "Open questions"
  shows them: (1) (a), one button, the seek on the phone in E-08; (2) (a), a
  scale of tones we synthesize; (3) (a), the five texts in English only; (4)
  (a), the whole contract, the sign-in part included. "Decisions" records
  the approval, and "Open questions" holds the four as decided.
  - With the approval: "Read first" and "Decisions" name ADR-0003 and
    ADR-0004 as accepted. "Not verified yet" says that assumption A3 of
    ADR-0001 now names E-08 for the seek on the phone and for the
    background, which ADR-0001 got on the same day.
  - After the spec of E-09, approved by kyukhin on 2026-12-02. Its question
    3 gives the car probe the audio background mode, and says that the
    sentence "The app gets no background mode before E-08" has to name E-09:
    the decision about leaving the app now says that the audio background
    mode comes with E-09, for the car probe, and with E-08, for the player,
    and that the sound check still stops when Clam leaves the screen. E-09
    follows E-02 in stage 1: "Read first" no longer calls E-02 the last epic
    of stage 1, and "On the phone" no longer says that hearing the test sound
    is all that ends stage 1.
  - After the job `check` of pull request #74 failed on the first push of
    the approval: the tool tests of the boundary check compare the table of
    ADR-0002 with the data of the check, so the table and the data of the
    check change together. ADR-0002 is therefore not edited with the
    approval. The ticket of this epic that adds the row of `ContractSuite`
    to the data makes what ADR-0003 changes in ADR-0002, in the same change
    as the data and its tests; what ADR-0004 changes there comes with E-13
    and with the epic of the SQLite wrapper. "Decisions" has an entry for
    it; "Checks" says what the ticket changes; C2 points to the new row
    C15, which holds it; the paragraph before the test plan says that C15
    needs T6 of E-01. The decisions of ADR-0003 and ADR-0004 do not change:
    only the moment when ADR-0002 is edited moves.
  - Nothing changes in the fake source, the minimal player, the screen or
    the contract.
- 2026-12-02, after the review of pull request #74: small details; the
  status stays `approved`.
  - "Not verified yet" and the decision about one button said in the
    present tense that ADR-0001 names E-02 for the seek on the phone and for
    the background. They now say that it named E-02 until this spec was
    approved and names E-08 since.
  - C12, step 5: the tester waits until the sound of step 4 has ended, so
    that the tap of step 5 starts the sound instead of stopping it.
  - "Open questions" and "Decisions": kyukhin's "both" approved the
    documents and did not answer the four questions one by one, so each is
    marked "accepted by default", as CLAUDE.md, "Agreeing documents with
    kyukhin", item 3, asks. The dispatcher's reading of "both" stays, and so
    does every answer.
  - "The fake source": `collections()` returns the books in the order of
    the catalog, and "Sound check" is the first book of the standard
    catalog. The screen plays the first track of the first collection, and
    nothing required that order before: a fake source that listed "Twelve
    hours" first would have passed while the button played the long track.
    C5 proves the order. This is what the spec of E-09 already expects (its
    C9, step 4), so that spec stays `approved`.
- 2026-12-03: #99 (T1) adds `SourceAPI`; C1 names its tests. Nothing else
  changes.
- 2026-12-03: T2 (#100) implemented: the row of `ContractSuite`, with the
  mark for a module made for tests, is in the table of ADR-0002 and in
  `LayerTable.swift`. "Checks", the bullet `boundaries`, said that the data
  holds nine rows and the mark "which no row carries yet" and that
  `ContractSuite` fits no row; it now says what is true after T2. The cells
  "Proved by" of C2 and C15 name the tests. The decision of 2026-12-02
  about this ticket stays as it is, and the status stays `approved`.
- 2026-12-03: #101 (T3) adds the test sound, its script and the module
  `SourceFake`; C7 names its tests. Nothing else changes.
- 2026-12-03: #102 (T4) adds `FakeSource` and `FakeCatalog` with the
  standard catalog; C5 names its tests. Nothing else changes.
- 2026-12-03: #104 (T6) adds `ContractSuite` with the nine cases of finding
  and identity; C3 and C4 name their tests, and T7 completes both. Nothing
  else changes.
- 2026-12-03: #103 (T5) adds the controls of the fake source; C6 names
  their tests. A small detail, after the review of pull request #115: the
  spec did not say what a content call throws when a failure is set for its
  kind and the source is not signed in, the failure (C6) or
  `authorizationRequired` (MS-9). MS-9 wins: the fake conforms to
  `MediaSource`, and a source that is not signed in does not reach its
  storage, so the storage cannot fail it. "The fake source" now gives the
  order of the checks of a call, and C6 says that a call refused by MS-4 or
  MS-9 does not use up a failure. `CONTRACTS.md` does not change; the status
  stays `approved`.
- 2026-12-04: #106 (T8) adds `PlayerCore` with the stream adapter; C8 names
  its tests. Small details the spec did not say, in the doc comments of
  `StreamLoader` and `StreamAsset`: a type the system knows is a `UTType`
  that conforms to `public.audiovisual-content`; a MIME type counts without
  its parameters, and one that gives no such type falls back to the
  extension; a type that the request of the player does not allow is
  "unplayable" too, since `finishLoading()` would raise an exception. A read
  that breaks MS-21 ends its range as `failed(code: "read-length")`; a range
  with nothing of the stream in it is finished without a read; a cancelled
  request is not finished. The owner learns of a failure through a handler
  of the asset, before the request is finished with it. Nothing else
  changes, and the status stays `approved`.
- 2026-12-04: #105 (T7) adds to `ContractSuite` the seven cases of reading,
  cancellation, a replaced file and sign-in, so it holds all sixteen; C3 and
  C4 name their tests. Nothing else changes.
- 2026-12-05: #107 (T9) adds the minimal player, `MinimalPlayer`; C9 and
  C13 name its tests. Small details the spec did not say, in the doc
  comments of `MinimalPlayer` and `StreamAdapter`:
  - The player is made with a volume from 0 to 1: a value below 0 is 0, one
    above 1 is 1, and one that is no number is 0. A start time below 0 is 0.
  - Its system player has `automaticallyWaitsToMinimizeStalling` false, as
    Apple's `AVAssetResourceLoader.setDelegate(_:queue:)` asks when a
    resource loader feeds the media data. With it false, a stall pauses the
    system player by itself: that is a pause the player did not ask for, and
    it leads to idle. So does a pause before the system player played, and
    so does the end of the track, which pauses the system player
    (`actionAtItemEnd` is `pause`). Paused in the moment it is asked to
    play, the system player may report playing first or not, by the system
    and the moment: on iOS 26.4 it can stay paused with only its rate
    changing, and on iOS 27.2 it reported playing first (the `check` job of
    PR #119). The player
    follows the rate too, and a test can make it over a stand-in for the
    system player (an internal initializer).
  - The category is set with the default mode and no option, right before
    the system player is asked to play. If it cannot be set the play goes
    on: the states have no case for it.
  - The first failure of a play counts; the play ends with it, and what its
    asset reports later goes nowhere. A failure of the item, or one while it
    plays, that is no error of the source is "unplayable".
  - A fix in the thin layer over the requests of AVFoundation, which C9
    showed. AVFoundation goes on asking for ranges for a moment after the
    item has left the player, and it waits for a request that its delegate
    took until the request is finished or AVFoundation cancels it. So reads
    went on after a stop, and a player that cancelled the loader by itself
    left a request open, after which AVFoundation never loaded the next
    item. `StreamAdapter` now keeps the requests it hands to the loader and
    has `close()`: the loader stops feeding, every request still open is
    finished with `cancelled`, and a later request is finished at once
    without a read. The player closes the adapter whenever a play ends. The
    two delegate methods hand their requests to `take(_:)` and `drop(_:)`,
    which the tests drive with the stand-in for the request. The behavior of
    `StreamLoader` does not change; `LoadingRequest` tells whether a request
    is still open.
  - The time limit of a wait in the player's tests counts only the time the
    test process ran. The `compat` job of PR #119 stopped the whole process
    for about 30 seconds twice; the second time the tests that touch neither
    the main actor nor AVFoundation took that much longer too. A heartbeat
    on a queue of its own measures such a stop, and a wait is lengthened by
    it. A blocked main actor is not a stop: the heartbeat goes on, and the
    wait fails at its limit. A wait that fails says how much of it the
    process stood still and how late the wait ended.
  Nothing else changes, and the status stays `approved`.
- 2026-12-06: #108 (T10) adds `FeatureSoundCheck` and the five texts of the
  sound check; C10 and C14 name their tests. Small details the spec did not
  say, in "The sound check screen" and in the doc comments of
  `SoundCheckModel`:
  - A source that lists no collection, or whose first collection has no
    track (the catalog of the fake source is a value, so a test can make
    one; the standard catalog never is, so no user sees it), is the failure
    `notFound`: nothing was found to play, and the model does not trap. The
    word in the line of a failure is the name of the case of `SourceError`
    without its associated values, or `unplayable`.
  - The model asks the source from a task of its own, and the screen takes
    the state of the player only once the player has the track of the last
    tap, reading the player and not the report that woke it. A tap that is
    stopped while its calls are under way is cancelled, and nothing of it
    reaches the player or the screen. Leaving the screen leads to idle
    from every state, `failed` included.
  Nothing else changes, and the status stays `approved`.
- 2026-12-06: ticket #109 (T11), the assembly of the app. The cells "Proved by"
  of C2, C11 and C12 say what proves them. The launch argument
  `-ClamOutputVolume` is read from `UserDefaults`, where the system puts the
  arguments of the command line: absent, the volume is 1; a value that is no
  number is 0; a number outside 0 to 1 is cut to it by the player (C9); a
  negative value written as `-1`, and the form `-ClamOutputVolume=0`, are read
  by `UserDefaults` as other flags, so the key counts as missing and the volume
  is 1. The argument matters only for the UI tests, which pass 0; a Release
  build on a phone gets none. A small detail of "Assembly";
  nothing the user sees changes, and the status stays `approved`.
- 2026-12-07: ticket #109 (T11), the last ticket of the epic, is done and
  kyukhin passed the nine steps of C12 on the phone in a TestFlight build of
  its tree. The status becomes `implemented`; nothing else changes.
  His words on the steps of C12 in TestFlight build 202612070507, translated
  (`docs/qa/0109.md`, "Check by kyukhin on device"):
  - Steps 1 and 2: "the sound plays, also in silent mode".
  - Step 3: "yes".
  - Step 4: "airplane mode changes nothing".
  - Step 5: "yes, when you minimize the app, the playing stops".
  - Steps 6 to 9: "yes" for each.
- 2026-12-08: T4 of E-09 (#98) rewrote the item "Xcode 26.6" of "Not
  verified yet". The `compat` job answered it on 2026-12-03, and kyukhin had
  the job removed on 2026-12-08 (spec E-09, "Decisions"). The other mentions
  of `compat` in this spec are records. The status stays `implemented`.
- 2026-12-11: #135 rewrote the item "Sound on the GitHub runner" of "Not
  verified yet". No job runs on GitHub (spec E-03, "Decisions", 2026-12-10), so
  the question is gone. The status stays `implemented`.
- 2026-12-26: #177 of E-07 gave the standard catalog 12 more books. It has 14
  books now, and "Sound check" and "Twelve hours" are still first and do not
  change. The status stays `implemented`.
- 2026-12-29: #180 of E-07 took away the sound check. `FeatureSoundCheck`, its
  texts, its tests, its UI test and the `MinimalPlayer` of the phone screen are
  gone. The player core, the fake source and the car scene stay. The status
  stays `implemented`.
