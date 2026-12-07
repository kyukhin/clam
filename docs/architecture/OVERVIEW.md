# Overview

> As of 2026-12-07. **The first checks and the review of pull requests exist,
> and so does the app. It builds, runs on a simulator and on kyukhin's phone,
> and shows its one screen: its name, its version and its build number. Under
> them the screen has the button of the sound check, which plays a test sound
> from the fake source.**
> E-03, E-01 and E-02 are implemented. E-02 made the source contract, the fake
> source, the contract suite, the first part of the player and the sound
> check. The app uses all of them but the contract suite, which is for tests.
> The repository holds a `Makefile`, the Swift package of the check tool,
> `Packages/ClamKit` with seven modules, and the Xcode project. The project
> holds the app target `Clam` and its UI tests.
> `make testflight` puts a build of the tree into TestFlight on kyukhin's word
> (spec E-01, "TestFlight delivery"). A build reached the phone that way on
> 2026-12-02: kyukhin installed it from TestFlight and saw its screen.

Read this file before every task. Each part below is marked **exists** or
**decided**. A decided part names the document that owns it and the epic that
makes it real; this file does not repeat that document. The state of tickets
and the statuses of specs are not here: the issues of `kyukhin/clam` on GitHub
own the first, the index in `docs/specs/README.md` the second.

## What exists

| What | Where | Note |
|---|---|---|
| The kit | `CLAUDE.md`, `.claude/agents/`, `.claude/skills/` | The pipeline of roles, its gates and the git rules |
| Product and plan | `docs/product/PRD.md`; the plan is on GitHub, in `kyukhin/clam`: milestones, an issue for every epic and an issue, a ticket, for every task (CLAUDE.md, "The plan lives on GitHub") | The milestone is `v0.1.0`, the first release to the App Store. The work is in its stage 1, "Skeleton", whose order is E-03, E-01, E-04, E-02, E-09. A milestone is a release to the App Store, named by its version; `wishlist` holds what is not sorted into a release yet. No file of the repository holds the plan or the state of a ticket. These are kyukhin's decisions of 2026-11-28 and 2026-11-29; E-09 joined stage 1, after E-02, on kyukhin's word of 2026-12-02 (spec E-09, "Decisions") |
| Decisions | `docs/architecture/adr/`: ADR-0001 (stack), ADR-0002 (modules), ADR-0005 (review), ADR-0006 (the test target of a skin), ADR-0003 (the source contract), ADR-0004 (track identity and the position store) | kyukhin accepted the first three on 2026-11-27 and ADR-0006 on 2026-11-30. ADR-0006 gives rule 2 of ADR-0002 its exception for the test target of a skin. kyukhin accepted ADR-0003 and ADR-0004 on 2026-12-02, with the spec of E-02. Of the modules that the two ADRs name, `SourceAPI`, `ContractSuite`, `SourceFake` and the first part of `PlayerCore` exist, since #99 to #107 of E-02. `PositionStore` does not exist. What the two ADRs change in the table of ADR-0002 reaches it together with the data of the boundary check. The tool tests of the check compare the two. What ADR-0003 changes is there since #100 of E-02: the row of `ContractSuite`, made for tests, and rule 7. What ADR-0004 changes still comes with E-13 and with the epic of the SQLite wrapper |
| Specs | `docs/specs/`: E-01, E-02, E-03, E-04, E-09 | What the tickets of E-03, E-01 and E-02 made exists: the rows below. E-04 rewrites `README.md` and adds `SECURITY.md`: their rows say what of it exists. The index in `docs/specs/README.md` holds the statuses |
| `LICENSE` | the root | MIT |
| `README.md` | the root | Describes Clam: what it is, the four promises, how to contribute, where the security policy is and the license. "Building Clam" and "Your own keys" come with the last ticket of E-04. Spec E-04, "The README" |
| `SECURITY.md` | the root | The security policy: how to report a vulnerability privately, what counts, which versions get a fix. Spec E-04, "SECURITY.md" |
| `.gitignore` | the root | Rewritten by #38 for the Swift stack: it holds the patterns of the table of `tracked-files`, by group, and the check holds it in place. Spec E-03, "The four checks" |
| `Makefile` | the root | `lint`, `format`, `test-tools`, `build`, `test`, `ui-test`, `archive`, `check`, `clean-check`, `testflight`. `lint` and `format` run `swift format` through `scripts/swift-format.sh` with the rules of `.swift-format`; `build`, `test`, `ui-test` and `archive` run `scripts/build.sh`, `scripts/test.sh`, `scripts/ui-test.sh` and `scripts/archive.sh`, and the first three pick the simulator with `scripts/pick-simulator.sh`. `clean-check` runs `scripts/clean-check.sh`, which takes the clean copy from `scripts/clean-copy.sh`; `testflight` runs `scripts/testflight.sh`. Spec E-03, "Commands"; spec E-01, "Commands", "The clean copy" and "TestFlight delivery" |
| `scripts/` | the root | The shell scripts behind the `make` targets, which the row of the `Makefile` names. No `make` target runs `testflight-tests.sh` or `make-test-sound.sh`. `testflight-tests.sh` tests `testflight.sh` with stand-ins and fakes and is run by hand. `make-test-sound.sh` writes the test sound of E-02 again (see "Modules"). Spec E-01, "Layout" and "Commands". Spec E-02, "The test sound" |
| `.swift-format` | the root | The rules of `swift format`. `make lint` checks the Swift files of the checked set against them, and `make format` rewrites those files by them. Spec E-01, "Layout" and "Commands" |
| `Clam.xcodeproj` | the root | The Xcode project, written and kept by hand: the app target `Clam`, the UI test target `ClamUITests`, the shared scheme `Clam`, and `Packages/ClamKit` as a local package. `App/` and `UITests/` are synchronized folders: a new source file needs no project edit. Spec E-01, "Layout" and "Project settings" |
| `App/` | the root | The source of the app target: `ClamApp.swift`, `Info.plist` and `Assets.xcassets` with the placeholder icon, a plain shape of our own that E-05 replaces. See "Modules" |
| `UITests/` | the root | XCUITest: `AboutScreenUITests` starts the app and finds the three lines of its screen and its one button, and `SoundCheckScreenUITests` taps the button of the sound check. Every UI test launches the app with `-ClamOutputVolume 0`, so that none is heard |
| `Config/` | the root | `Base.xcconfig`, `Debug.xcconfig`, `Release.xcconfig`, `Local.xcconfig.example` and `allowed-dependencies.txt`. The settings of the build live there; the project file names the files. See "Secrets". `allowed-dependencies.txt` lists the third-party code that the check `dependencies` allows: it has no entry, because the app links none (ADR-0001, "The dependency rule"; spec E-01, "Checks") |
| `Packages/ClamKit` | | The Swift package of the app's modules, no package dependency: `Localization`, `FeatureAbout`, `SourceAPI`, `ContractSuite`, `SourceFake`, `PlayerCore` and `FeatureSoundCheck`, each with a test target. See "Modules" |
| `Tools/ClamChecks` | | The check tool `clam-checks`: a Swift package for macOS with tests, no dependency. It has the four commands of E-03: `language`, `whitespace`, `tracked-files` and `secrets`, and the commands `dependencies` and `boundaries` of E-01. `boundaries` holds ADR-0002: its layer table is the one file `Sources/ClamChecksCore/LayerTable.swift`. It also has the command `release-guard` of E-01, which `make lint` does not run: the snapshot id of the tree and the conditions of a delivery (spec E-01, "TestFlight delivery"). Spec E-03, "The check tool"; the exceptions of `whitespace`, what `dependencies` counts and what `boundaries` holds are in spec E-01, "Checks"; the rules are ADR-0002 and ADR-0006 |
| `.github/workflows/ci.yml` | | The workflow with two jobs for a pull request into `master` and a push to `master`: `check` runs `make check` on the `xcode-27` runner, and `compat` runs `make build test` on the `macos-26` runner with Xcode 26.6. Both keep the result bundles of a failed run. Specs E-03 and E-01, "Checks on GitHub: the second line" |
| `.coderabbit.yaml` | the root | The settings of the review bot. Spec E-03, "`.coderabbit.yaml`". The bot reads it since 2026-11-29, when kyukhin added `clam` to its installation (#43) |
| The repository `kyukhin/clam` on GitHub | | Public. Its settings are in force, see "GitHub" |

`docs/architecture/CONTRACTS.md` exists and is in force since 2026-12-02,
when kyukhin accepted ADR-0003 and ADR-0004. Its "Declarations" are in code,
in `SourceAPI`, and `SourceFake` implements them. `ContractSuite` holds the
sixteen cases of "The contract suite", and the fake source passes all of them
in `make test`. Nothing of "Positions" is in code. The sound check of E-02
exists, and the app shows it (see "Modules").
`CHANGELOG.md` was created by #54, the first task that changed something for
the user.

## Commands

**Exists:** `make lint`, `make format`, `make test-tools`, `make build`,
`make test`, `make ui-test`, `make archive`, `make check`,
`make clean-check` and `make testflight` (spec E-03, "Commands"; spec E-01, "Commands"). `make lint` starts with
`swift format lint --strict` over the Swift files of the checked set, then runs
the checks of the tool (`language`, `whitespace`, `tracked-files`, `secrets`,
`dependencies` and `boundaries`), every step even when another fails;
`make format` rewrites those Swift files in place; `make test-tools` runs the tests of the tool;
`make build`, `make test` and `make ui-test` print the Xcode version and run on
an iPhone simulator that `scripts/pick-simulator.sh` picks from the installed
ones (it creates none and downloads no runtime): `make build` builds the app,
Debug; `make test` runs the unit tests of every module of `Packages/ClamKit`
and `make ui-test` the UI tests of the app. Both boot the simulator and wait
for it before the run and, on every way out, shut it down when it was shut
down before the run (the boot and the wait are best effort). `make archive` prints the Xcode version and makes a
Release archive of the app for a device without signing. All four write their
output under `DerivedData/` and nothing into `~/Library/Developer/Xcode/Archives/`.
`make check` prints the Swift version, then runs `make lint`, `make test-tools`,
`make build`, `make test`, `make ui-test` and `make archive`. The developer runs
`make check`. `make clean-check` runs `make check` on a clean copy of the tree:
`scripts/clean-copy.sh` makes the copy and `scripts/clean-check.sh` runs the
checks in it (spec E-01, "The clean copy"). `make testflight` runs
`scripts/testflight.sh`: without `CONFIRM` it prints the plan of a delivery
(the branch, the commit, the files that differ from it, the snapshot id and
the conditions of the release guard) and builds nothing but the check tool;
with `CONFIRM=<the snapshot id>` it delivers: the release guard, a clean copy
and `make check` in it, the signed Release archive and the upload to
TestFlight (spec E-01, "TestFlight delivery"). `scripts/testflight-tests.sh`
tests that script with stand-ins and fakes and uploads nothing; it is run by
hand and is no step of `make check`.

Who runs what. The developer: `make check`. QA and the committer's final
check: `make clean-check`. `make testflight CONFIRM=…` uploads a build to TestFlight: only the
dispatcher runs it, on kyukhin's word for that one build, and no subagent ever
does (spec E-01, "Getting a build into TestFlight").

## Stack

**Decided,** ADR-0001; of the app the repository holds the Xcode project and
the package `Packages/ClamKit`. Native Swift in language mode 6, SwiftUI, AVFoundation, CarPlay templates, SwiftPM only;
Xcode 27; minimum iOS 26.0, iPhone only; no third-party code except TDLib,
which arrives in stage 3 of `v0.1.0`, "Telegram reads". The reference is the
table under "What the decision fixes" in ADR-0001.

kyukhin's Mac on 2026-11-29: macOS 26.7.3 with Xcode 27.2 (Swift 6.4.2) as
the selected and only Xcode; simulator runtimes iOS 26.4 and iOS 17.5.
`make check` runs with it, and E-01 needs no other Xcode. An Xcode 26.x,
from the `.xip` of developer.apple.com, is needed before E-09 (spec E-01,
K1; #40).

## Modules

**Exists:** `Localization`, `FeatureAbout`, `SourceAPI`, `ContractSuite`,
`SourceFake`, `PlayerCore` and `FeatureSoundCheck`, in `Packages/ClamKit`.
**Decided,** ADR-0002: the layers, what each module may import, the eight
rules and how a violation is caught. Read its sections "The graph" and "Rules"
before designing or writing a module.

The diagram shows the modules that exist and what each one depends on. It
follows `Packages/ClamKit/Package.swift` and the products that the app target
links in the Xcode project. An arrow points from a target to the modules it
depends on. The test targets are below the modules.

```text
Assembly        Clam (the app target) ──► FeatureAbout, FeatureSoundCheck,
                                          Localization, PlayerCore,
                                          SourceFake, SourceAPI

Phone screens   FeatureAbout       ──► Localization
                FeatureSoundCheck  ──► PlayerCore, SourceAPI, Localization
UI resources    Localization
Core            PlayerCore         ──► SourceAPI
Sources         SourceFake         ──► SourceAPI
Contract        ContractSuite      ──► SourceAPI     only test targets depend on it
                SourceAPI

Test targets    LocalizationTests       ──► Localization
                FeatureAboutTests       ──► FeatureAbout
                SourceAPITests          ──► SourceAPI
                ContractSuiteTests      ──► ContractSuite, SourceAPI, SourceFake
                SourceFakeTests         ──► SourceFake, ContractSuite
                PlayerCoreTests         ──► PlayerCore, SourceAPI, SourceFake
                FeatureSoundCheckTests  ──► FeatureSoundCheck, PlayerCore,
                                            SourceAPI, SourceFake
                ClamUITests             no module: it starts the app
```

- `Localization` (layer "UI resources"): the String Catalog
  `Resources/Localizable.xcstrings`, English only until E-06, and the access to
  its strings (`AboutStrings`, and `SoundCheckStrings` for the five texts of
  the sound check). It imports Foundation only.
- `FeatureAbout` (layer "Phone screens"): the version model `AboutModel`, made
  from an info dictionary that is handed in, and the screen `AboutView`. Of the
  project it imports `Localization` only. Spec E-01, "On the phone".
- `FeatureSoundCheck` (layer "Phone screens"): the stub of stage 1 that plays
  the test sound. `SoundCheckModel`, on the main actor, gets any `MediaSource`
  and a `MinimalPlayer`; on a tap it asks the source for `collections()` and
  `tracks(in:)`, takes the first track of the first collection and plays it. Its
  state is idle, loading, playing or failed with a `StreamFailure`, and its
  failure line names the case of the error without its associated values. A
  source with no collection, or a first collection with no track, is the failure
  `notFound`. `SoundCheckView` is a standard button and a standard text with an
  identifier each, and it stops the sound when the scene goes to the background.
  The five texts are `SoundCheckStrings` of `Localization`, English only. Of the
  project it imports `PlayerCore`, `SourceAPI` and `Localization`, and no
  source; its tests use `SourceFake`. The app target shows the view (ticket #109).
  Spec E-02, "On the phone" and "The sound check screen".
- `SourceAPI` (layer "Contract"): the declarations of `CONTRACTS.md`,
  "Declarations", and nothing else. It imports Foundation only. `SourceFake`
  implements the declarations. The app target links `SourceAPI`, for the
  `SourceID` of the fake source. Spec E-02, "Modules".
- `ContractSuite` (layer "Contract", made for tests): the cases every source
  has to pass, `MediaSourceContract.cases`, the fixture that a source's test
  target gives them, and `ContractViolation`. What the cases hold is
  `CONTRACTS.md`, "The contract suite". It has all sixteen cases of that
  table, in its order, the optional ones included. Of the project it imports
  `SourceAPI` only, besides Foundation, and no test framework. Only test
  targets depend on it (ADR-0002, the row of `ContractSuite`), and there are
  two. `ContractSuiteTests` runs the cases on sources that each break one
  rule. `SourceFakeTests` runs them on the fake source. Spec E-02, "Modules"
  and "The contract suite".
- `SourceFake` (layer "Sources"): the fake source `FakeSource`, which conforms
  to `MediaSource` over a `FakeCatalog`, a value of books and tracks whose
  bytes it computes from the test sound, and `FakeCatalog.standard`, "Sound
  check" and then "Twelve hours" (spec E-02, "The fake source"). Its controls,
  for tests only and unused by the app target (spec E-02, "The fake source",
  C6): failures of a kind of call (`FakeSource.Call`), a gate that holds the
  calls of a kind until the test opens it, changed and removed tracks and
  books, a sign-in script (`FakeSignIn`) and the end of a session from
  outside, a source that does not list its collections, and the log of reads
  (`FakeRead`). Everything that changes is kept under one lock. The test
  sound is the resource
  `Resources/scale.mp3`, copied byte for byte, and `TestSound`, the access to
  its bytes. Of the project it imports `SourceAPI` only, besides Foundation.
  `scripts/make-test-sound.sh` writes the file again from
  nothing; it needs LAME, which is no dependency of the app or of the build,
  and no check and no `make` target runs it. Only the app target and test
  targets may depend on the module (ADR-0002, rule 1); the app target links
  it and uses none of its controls. Spec E-02, "Modules" and "The test sound".
- `PlayerCore` (layer "Core"): the stream adapter, which feeds `AVPlayer`
  from a `MediaStream` through the resource loader of an asset, and the
  minimal player. `StreamAsset`, an `AVURLAsset`, holds the adapter;
  `StreamLoader` answers the content information and feeds each range with
  reads of at most 256 KiB; `StreamFailure` is what the owner of the asset
  learns when a stream fails. `MinimalPlayer`, on the main actor, plays one
  track of any source from a given time and stops. Its states are idle,
  loading, playing and failed with a `StreamFailure`, read and followed
  through `states()`. It sets the category `playback` of the audio session
  when it plays, and its volume is set when it is made. At a stop, a new
  play, the end, a failure and a pause it did not ask for it takes the item
  out of its system player and closes the adapter, which then reads nothing
  more. Each player has a system player of its own; nothing is shared but
  the audio session. Of the project it imports `SourceAPI` only, besides
  Foundation, AVFoundation and UniformTypeIdentifiers; its tests use
  `SourceFake`. The app target links it and makes the minimal player. Spec
  E-02, "Modules" and "The first part of the player".
- The app target `Clam` (layer "Assembly"), in `App/`: the entry point
  `ClamApp`, with the SwiftUI life cycle, makes once per process, before the
  first scene, `FakeSource` (the `SourceID` `fake`, the standard catalog), the
  `MinimalPlayer` and the `SoundCheckModel` over the two. The output volume of
  the player is the launch argument `-ClamOutputVolume` (0 to 1; 1 without it;
  a value that is no number is 0, and a number outside 0 to 1 is cut to it by
  the player; a negative value written as `-1` and the form
  `-ClamOutputVolume=0` are read by `UserDefaults` as a missing key, which
  gives 1; the argument matters only for the UI tests, which pass 0, and a
  Release build on a phone gets none). It hands `Bundle.main.infoDictionary` to `AboutModel` and shows
  `AboutView` and, under it, `SoundCheckView`, with the defaults of the system.
  It links the products `Localization`, `FeatureAbout`, `SourceAPI`,
  `SourceFake`, `PlayerCore` and `FeatureSoundCheck` of `Packages/ClamKit`; it
  is the only target besides test targets that links `SourceFake` (ADR-0002,
  rule 1). It holds no text for the user and no logic beyond making these
  objects (ADR-0002, rule 5), and it uses none of the controls of the fake
  source. Its `Info.plist` holds the launch screen key,
  `ITSAppUsesNonExemptEncryption` = `NO`, portrait as the only orientation, and
  no background mode and no usage description; the app has no entitlements file.

The seven modules compile in Swift language mode 6 with warnings as errors.
Spec E-01, "Layout" and "Project settings"; spec E-02, "Modules".

| Modules | Made real by |
|---|---|
| `DesignSystem`, `SkinRetro` | E-05 |
| `CarPlayUI` | E-09 |
| `SourceTelegram`, in its own package `Packages/SourceTelegram` | Stage 3 of `v0.1.0`, "Telegram reads" |
| `LibraryCore`, the rest of `PlayerCore`, `PositionStore`, `ListeningCore`, further `Feature…` | The epic that fills each. Its spec says so |

The invariant behind the layers (CLAUDE.md, invariant 1): nothing except the
app target depends on a concrete source. CLAUDE.md and the skills use general
names; in this project `source-api`, `source-fake` and `source-telegram` are
`SourceAPI`, `SourceFake` and `SourceTelegram`, `core-*` is the Core layer,
`feature-*` is `Feature…`, and `app` is the app target `Clam`.

## Screens and data

**Exists:** the screen `AboutView` in `FeatureAbout`, which the app target
shows, and an empty system launch screen. `AboutView` has three lines of text
in the plain system look and no control. On a simulator it shows `Clam`,
`Version 0.1.0` and `Build 1`.

Under `AboutView` the app target shows `SoundCheckView` of
`FeatureSoundCheck`, a stub of stage 1 in the plain system look. The view has
one standard button, "Play test sound" and then "Stop", and under the button a
line in the states loading, playing and failed. A tap plays the 30-second test
sound of the fake source, in Debug and in Release alike. The sound stops when
the app leaves the screen, and nothing resumes by itself (spec E-02, "On the
phone"). The mockups of the real screens come with the spec of E-05.

There is no stored data (spec E-01, "On the phone", and spec E-02). The
declarations of the source contract, the track key among them, are in
`SourceAPI`. `SourceFake` implements them, and the app uses them for the sound
check. The position store is decided and not built: ADR-0004 and
`CONTRACTS.md`, "Positions", accepted on 2026-12-02.

## Localization paths

**Decided,** ADR-0001, row "Languages". The first path exists and holds
English only until E-06; the other three do not exist yet. Russian and Greek
text lives only here (CLAUDE.md, "Language"):

- `Packages/ClamKit/Sources/Localization/Resources/Localizable.xcstrings`
- `App/InfoPlist.xcstrings`
- `AppStore/metadata/ru/`
- `AppStore/metadata/el/`

The base language is English. These are the paths to exclude in the language
commands of the QA and committer skills. The `language` check of `make lint`
holds the same list, in one place in `Tools/ClamChecks` (spec E-03, "The four
checks"); a test compares it with the row of ADR-0001.

## Secrets

**Exists:** nothing secret, in the repository or on GitHub.
`Config/Local.xcconfig.example` is the only file about the local settings: it
explains the five keys (`CLAM_TEAM_ID`, `CLAM_RELEASE_PROFILE`, `CLAM_ASC_KEY_ID`,
`CLAM_ASC_ISSUER_ID` and, for a build with an own account, `CLAM_BUNDLE_ID`) and
holds no value. kyukhin copies it to `Config/Local.xcconfig`, which git ignores
and `Config/Base.xcconfig` includes when it is there (step K5). The delivery
reads its values as plain lines and passes them to `xcodebuild` as build
settings; the file does not enter the clean copy. It names the App Store
Connect key only by its path under `~/.appstoreconnect/private_keys/`, and
only `xcodebuild` opens that file. Where the signing material, the key and
the local settings live, all on kyukhin's Mac and outside git: spec E-01,
"Secrets and signing material". What keeps a secret out of git, line by line: spec E-03, "What
GitHub's scanner does not see". The Telegram keys get their place in the spec
that brings them (stage 3 of `v0.1.0`).

## GitHub

| Part | State | Owner |
|---|---|---|
| The repository settings: a ruleset `master` (a pull request required, merges by rebase only, no required check), secret scanning with push protection, Dependabot, a read-only Actions token, no Actions secrets, and since 2026-11-30 private vulnerability reporting | **Exists,** in force since 2026-11-27 (private vulnerability reporting: 2026-11-30) | spec E-03, "GitHub settings" |
| The workflow `.github/workflows/ci.yml` with the jobs `check` and `compat` | `check`: **Exists** (#37). It runs for every pull request into `master` and every push to `master` since 2026-11-29, when the workflow reached `master`; the pull request that added it got no run. `compat`: **Exists** (#55). It runs `make build test` on `macos-26` with Xcode 26.6, the default of the image; both jobs keep the result bundles of a failed run | specs E-03 and E-01, "Checks on GitHub: the second line" |
| The review of every pull request by CodeRabbit | **Exists** since 2026-11-29 (#43), with the settings of `.coderabbit.yaml`. The bot starts by itself, 11 to 13 seconds after a pull request is opened, and a review takes 6 to 8 minutes. One review an hour is included: the push to #50, 4 minutes after its review, got "Review rate limited" | ADR-0005; spec E-03, "On a pull request" and C10; the steps are in CLAUDE.md, "Review of a pull request" |

The jobs and the review are a second line, and neither is required for a
merge. The checks on kyukhin's Mac decide whether a task is done, and
kyukhin's "yes" merges.

## Keeping this file current

The architect updates this file when an epic becomes `implemented`. A task
that first creates a command, a module or a path named here has this file in
its change scope and updates that part in the same commit. Move a part from
"decided" to "exists", keep the pointer to its owner and do not copy the
owner's text.

The last ticket of E-04 changes this file as it lands (spec E-04, C9): it
changes the row of `README.md`. A ticket that adds a module, or changes what
a target depends on, updates "Modules" and its diagram.
