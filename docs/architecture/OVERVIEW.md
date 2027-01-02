# Overview

> As of 2026-12-29. **The first checks and the review of pull requests exist,
> and so does the app. It builds, runs on a simulator and on kyukhin's phone.
> It opens on the main screen: the picture of the main window, and under it
> the list window with the books of the fake source. The user can search the
> books and remove a book. On a CarPlay screen the app shows a list of the
> books of the fake source, and a tap plays one (spec E-09).**
> E-03, E-01 and E-02 have the status implemented. E-02 made the source
> contract, the fake source, the contract suite and the first part of the
> player. The app uses all of them but the contract suite, which is for tests.
> The repository holds a `Makefile`, the Swift package of the check tool,
> `Packages/ClamKit` with twelve modules, and the Xcode project. The project
> holds the app target `Clam` and its UI tests.
> `make testflight` puts a build of the tree into TestFlight on kyukhin's word
> (spec E-01, "TestFlight delivery"). A build reached the phone that way on
> 2026-12-02. kyukhin installed it from TestFlight and saw its screen.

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
| Decisions | `docs/architecture/adr/`. Accepted: ADR-0001 (stack), ADR-0002 (modules), ADR-0005 (review), ADR-0006 (the test target of a skin), ADR-0003 (the source contract), ADR-0004 (track identity and the position store). Also accepted: ADR-0007 (the car screen probe, the end of the Xcode 26.6 rule). | kyukhin accepted the first three on 2026-11-27 and ADR-0006 on 2026-11-30. ADR-0006 gives rule 2 of ADR-0002 its exception for the test target of a skin. kyukhin accepted ADR-0003 and ADR-0004 on 2026-12-02, with the spec of E-02. Of the modules that the two ADRs name, `SourceAPI`, `ContractSuite`, `SourceFake` and the first part of `PlayerCore` exist, since #99 to #107 of E-02. `PositionStore` does not exist. What the two ADRs change in the table of ADR-0002 reaches it together with the data of the boundary check. The tool tests of the check compare the two. What ADR-0003 changes is there since #100 of E-02: the row of `ContractSuite`, made for tests, and rule 7. What ADR-0004 changes still comes with E-13 and with the epic of the SQLite wrapper. kyukhin accepted ADR-0007 on 2026-12-11. It records what the probe of E-09 found on a car screen. It ends the rule of ADR-0001 that the code also builds with Xcode 26.6 |
| Specs | `docs/specs/`: E-01, E-02, E-03, E-04, E-09 | What the tickets of E-03, E-01 and E-02 made exists: the rows below. E-04 rewrites `README.md` and adds `SECURITY.md`: their rows say what of it exists. The index in `docs/specs/README.md` holds the statuses |
| `LICENSE` | the root | MIT |
| `README.md` | the root | Describes Clam in nine parts: the head, what Clam is, the four promises, how to build Clam, and where a builder's own keys go. It also says how to contribute, how a release works, where the security policy is and what the license covers. Spec E-04, "The README" |
| `SECURITY.md` | the root | The security policy: how to report a vulnerability privately, what counts, which versions get a fix. Spec E-04, "SECURITY.md" |
| `.gitignore` | the root | Rewritten by #38 for the Swift stack: it holds the patterns of the table of `tracked-files`, by group, and the check holds it in place. Spec E-03, "The four checks" |
| `Makefile` | the root | `lint`, `format`, `test-tools`, `build`, `test`, `ui-test`, `archive`, `check`, `clean-check`, `testflight`. `lint` and `format` run `swift format` through `scripts/swift-format.sh` with the rules of `.swift-format`; `build`, `test`, `ui-test` and `archive` run `scripts/build.sh`, `scripts/test.sh`, `scripts/ui-test.sh` and `scripts/archive.sh`, and the first three pick the simulator with `scripts/pick-simulator.sh`. `clean-check` runs `scripts/clean-check.sh`, which takes the clean copy from `scripts/clean-copy.sh`; `testflight` runs `scripts/testflight.sh`. Spec E-03, "Commands"; spec E-01, "Commands", "The clean copy" and "TestFlight delivery" |
| `scripts/` | the root | The scripts behind the `make` targets, which the row of the `Makefile` names. No `make` target runs `testflight-tests.sh`, `make-test-sound.sh`, `make-skin-retro.swift` or `make-icon.swift`. `testflight-tests.sh` tests `testflight.sh` with stand-ins and fakes and is run by hand. `make-test-sound.sh` writes the test sound of E-02 again (see "Modules"). `make-skin-retro.swift` makes the pictures of the retro skin again (see "Modules"). `make-icon.swift` makes the icon and the picture of the first screen again from the SVG files. With `--check` it writes nothing. It fails when a file differs from the SVG files, from the color of `skin.md` or from `Info.plist`. Spec E-01, "Layout" and "Commands". Spec E-02, "The test sound". Spec E-05, "The retro skin" and "The icon and the first screen" |
| `.swift-format` | the root | The rules of `swift format`. `make lint` checks the Swift files of the checked set against them, and `make format` rewrites those files by them. Spec E-01, "Layout" and "Commands" |
| `Clam.xcodeproj` | the root | The Xcode project, written and kept by hand: the app target `Clam`, the UI test target `ClamUITests`, the shared scheme `Clam`, and `Packages/ClamKit` as a local package. `App/` and `UITests/` are synchronized folders: a new source file needs no project edit. Spec E-01, "Layout" and "Project settings" |
| `App/` | the root | The source of the app target: `ClamApp.swift`, `Assembly.swift`, `MainScreen.swift`, `CarSceneDelegate.swift`, `Info.plist`, `Clam.entitlements` and `Assets.xcassets`. The catalog holds the icon in three variants, the picture and the color of the screen before the first frame, all made by `scripts/make-icon.swift`. The icon is a placeholder of E-05 (#147), and the final icon replaces it. See "Modules" |
| `UITests/` | the root | XCUITest. `LibraryUITests` starts the app and finds each control of the main screen by its label, its trait and its state. It also checks the search, the removal of a book and the areas of the controls. `AboutScreenUITests` and `KitGalleryUITests` start the app with `-ClamRoot stage1`. The first finds the three lines of the stub. The second checks each control of the kit gallery, in the retro skin and in the plain skin. Its tests that drag the list of K5 start the app with `-ClamRoot k5`. Every UI test starts the app with `-ClamOutputVolume 0`, so that none is heard |
| `Config/` | the root | `Base.xcconfig`, `Debug.xcconfig`, `Release.xcconfig`, `Local.xcconfig.example` and `allowed-dependencies.txt`. The settings of the build live there; the project file names the files. See "Secrets". `allowed-dependencies.txt` lists the third-party code that the check `dependencies` allows: it has no entry, because the app links none (ADR-0001, "The dependency rule"; spec E-01, "Checks") |
| `Packages/ClamKit` | | The Swift package of the app's modules, no package dependency: `Localization`, `DesignSystem`, `SkinRetro`, `FeatureKitGallery`, `FeatureAbout`, `SourceAPI`, `ContractSuite`, `SourceFake`, `PlayerCore`, `LibraryCore`, `FeatureLibrary` and `CarPlayUI`, each with a test target. See "Modules" |
| `Tools/ClamChecks` | | The check tool `clam-checks`: a Swift package for macOS with tests, no dependency. It has the four commands of E-03: `language`, `whitespace`, `tracked-files` and `secrets`, and the commands `dependencies` and `boundaries` of E-01. `boundaries` holds ADR-0002: its layer table is the one file `Sources/ClamChecksCore/LayerTable.swift`. It also has the command `release-guard` of E-01, which `make lint` does not run: the snapshot id of the tree and the conditions of a delivery (spec E-01, "TestFlight delivery"). Spec E-03, "The check tool"; the exceptions of `whitespace`, what `dependencies` counts and what `boundaries` holds are in spec E-01, "Checks"; the rules are ADR-0002 and ADR-0006 |
| `.coderabbit.yaml` | the root | The settings of the review bot, with a path filter for PNG files (#143). Spec E-03, "`.coderabbit.yaml`". The bot reads it since 2026-11-29, when kyukhin added `clam` to its installation (#43) |
| The repository `kyukhin/clam` on GitHub | | Public. Its settings are in force, see "GitHub" |

`docs/architecture/CONTRACTS.md` exists and is in force since 2026-12-02,
when kyukhin accepted ADR-0003 and ADR-0004. Its "Declarations" are in code,
in `SourceAPI`, and `SourceFake` implements them. `ContractSuite` holds the
sixteen cases of "The contract suite", and the fake source passes all of them
in `make test`. Nothing of "Positions" is in code. The sound check of E-02 is
gone since #180 (see "Modules").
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
the selected and only Xcode. Its simulator runtimes are iOS 26.4 and iOS 17.5.
`make check` runs with it. The Mac needs no Xcode 26. It may move to macOS 27
(ADR-0007, spec E-01, K1).

## Modules

**Exists:** `Localization`, `DesignSystem`, `SkinRetro`, `FeatureKitGallery`,
`FeatureAbout`, `SourceAPI`, `ContractSuite`, `SourceFake`, `PlayerCore`,
`LibraryCore`, `FeatureLibrary` and `CarPlayUI`, in `Packages/ClamKit`.
**Decided,** ADR-0002: the layers, what each module may import, the eight
rules and how a violation is caught. Read its sections "The graph" and "Rules"
before designing or writing a module.

The diagram shows the modules that exist and what each one depends on. It
follows `Packages/ClamKit/Package.swift` and the products that the app target
links in the Xcode project. An arrow points from a target to the modules it
depends on. The test targets are below the modules.

```text
Assembly        Clam (the app target) ──► FeatureAbout, FeatureLibrary,
                                          FeatureKitGallery, CarPlayUI,
                                          Localization, DesignSystem,
                                          SkinRetro, PlayerCore, LibraryCore,
                                          SourceFake, SourceAPI

Phone screens   FeatureAbout       ──► Localization
                FeatureKitGallery  ──► DesignSystem, Localization
                FeatureLibrary     ──► LibraryCore, SourceAPI, DesignSystem,
                                       Localization
Car screen      CarPlayUI          ──► PlayerCore, SourceAPI, Localization
UI resources    Localization
                DesignSystem
Skins           SkinRetro          ──► DesignSystem
Core            PlayerCore         ──► SourceAPI
                LibraryCore        ──► SourceAPI
Sources         SourceFake         ──► SourceAPI
Contract        ContractSuite      ──► SourceAPI     only test targets depend on it
                SourceAPI

Test targets    LocalizationTests       ──► Localization
                DesignSystemTests       ──► DesignSystem
                SkinRetroTests          ──► SkinRetro, DesignSystem
                FeatureKitGalleryTests  ──► FeatureKitGallery, DesignSystem,
                                            Localization
                FeatureAboutTests       ──► FeatureAbout
                SourceAPITests          ──► SourceAPI
                ContractSuiteTests      ──► ContractSuite, SourceAPI, SourceFake
                SourceFakeTests         ──► SourceFake, ContractSuite
                PlayerCoreTests         ──► PlayerCore, SourceAPI, SourceFake
                LibraryCoreTests        ──► LibraryCore, SourceAPI, SourceFake
                FeatureLibraryTests     ──► FeatureLibrary, LibraryCore,
                                            SourceAPI, SourceFake
                CarPlayUITests          ──► CarPlayUI, PlayerCore, SourceAPI,
                                            SourceFake
                ClamUITests             no module: it starts the app
```

- `Localization` (layer "UI resources"): the String Catalog
  `Resources/Localizable.xcstrings`, English only until E-06, and the access to
  its strings. The access types are `AboutStrings` and `CarStrings` for the
  six texts of the car scene. `KitGalleryStrings` has the 32 texts of the kit gallery, English only
  (spec E-05, "Decisions"). `LibraryStrings` has the texts of the list window
  and its labels for VoiceOver, English only (spec E-07, "Texts"). A count in
  it has the plural forms of English. It imports Foundation only.
- `DesignSystem` (layer "UI resources"): the skin contract of
  `docs/design/skin.md`. A skin is a value of the protocol `Skin`. It gives a
  color, a number, a place, a picture or an alphabet for each name of a closed
  list (`ColorName`, `NumberName`, `PlaceName`, `PictureName`, `AlphabetName`).
  It also names the look of what iOS draws, dark or light. A skin has the
  numbers and the places of `skin.md` when it gives no other. `PlainSkin` has
  system colors, the system font and no picture. It is the value of the
  environment key `skin` when nobody sets one. The module imports SwiftUI and
  no project module. Spec E-05, "The skin contract" (#142).
  It also holds the pieces of the kit: `Panel`, `TitleBar`, `KitButton`
  (with `KitButtonSample` for a state that a finger holds for a moment),
  `PixelText`, `PixelLetterGrid`, `KitList` and `PixelStage`. A piece lists what
  it draws in pixels of the look, and one surface draws the list on a grid of the
  screen. `pixel` is a rule, and no skin gives it (spec E-05, "The skin
  contract"). The view `PixelStage` holds a window. It is as wide as its parent.
  It gives its content the environment value `pixel`: that width divided by
  `window-width`. A piece outside a stage has the `pixel` of the reference
  phone: 393/275 points. `pixel` is not a whole count of screen pixels. So each
  edge is on the nearest screen pixel, and no edge is soft. A picture counts its
  pixels from its own top left pixel. A content over a picture counts them from
  the top left pixel of that picture: `pixelPlaced` adds up the place of the
  content. So an edge of the content is on the same screen pixel as the edge of
  the picture under it (#166). A picture is drawn as a bitmap of screen pixels,
  and each of its pixels is a block of one color. A letter is cut out of its
  sheet once, as the lit pixels of its cell. A letter that the alphabet lacks
  comes from the system font. `tap-min` is a whole count of pixels, 33 at most.
  A control has a tap area of that size or more: 44 points or more, and 38.4
  points on a screen 320 points wide. Spec E-05, "The kit" (#144).
  A button under the list, the search field and its clear control have the area
  of one of the five places `list-tap-button-1`, `list-tap-button-2`,
  `list-tap-button-3`, `list-tap-field` and `list-tap-clear` of `skin.md`. Each
  other tap area stays around its picture. The view `KitScrim` is the pattern
  behind a confirmation. It is one bitmap of screen pixels and covers the whole
  screen. It takes each touch and is no element for VoiceOver. Spec E-07,
  "The kit" (#178).
  A button, a row and the cross of a task window ask the port `PressPort` for
  one light impact at the touch. The environment key `pressPort` holds it. The
  real port is the only code of `Packages/` and `App/` that asks iOS for a
  vibration. Spec E-05, "The vibration" (#172).
  `KitList` can tell its screen the row at its top. Its optional argument
  `onTopRowChange` gets the first row that shows, from 0. The list calls it one
  time for each change of that row. It draws nothing. Spec E-07, "The kit"
  (#190).
- `SkinRetro` (layer "Skins"): the retro skin `RetroSkin`, the look of
  `docs/design/skin.md`. It gives each color, picture and alphabet, and asks for
  the dark look of iOS. Its pictures are data sets of its asset catalog, made by
  `scripts/make-skin-retro.swift` from `docs/design/graphics/`. It imports
  `DesignSystem` only, and only `SkinRetroTests` imports it (ADR-0006). Spec
  E-05, "The retro skin" (#143).
- `FeatureKitGallery` (layer "Phone screens"): the view `KitGalleryView`, the
  boards K1 to K15 and K17 of `docs/design/screens/kit.html` in the order of
  the page. Each board is a `PixelStage` of the pieces of `DesignSystem` with
  fixed samples, under a caption in the plain system look. A board fills the
  width of the screen and has no width of its own. Its pixel of the look is
  that width divided by 275. VoiceOver reads the captions, the texts of the
  boards and the working controls: buttons, sliders, text fields and the rows
  of the list. It reads no decoration. Board K2 has no row for the equalizer
  window, which the skin contract has no picture for. The board K16 is a later
  release. Of the project it imports `DesignSystem` and `Localization` only:
  the check `boundaries` fails a file that imports `SkinRetro`. With the
  argument `-ClamPressProbe` the gallery records the pressed looks, the taps
  and the vibrations of its pieces. The record is the port, so iOS gets no ask.
  The gallery shows one line about the record over its first board, for the UI
  test. With the same argument the list of K5 tells the row at its top. A second
  line holds the last row and the count of calls.
  Spec E-05, "The gallery and the assembly" (#144).
- `FeatureAbout` (layer "Phone screens"): the version model `AboutModel`, made
  from an info dictionary that is handed in, and the screen `AboutView`. Of the
  project it imports `Localization` only. Spec E-01, "On the phone".
- `FeatureLibrary` (layer "Phone screens"): the model `LibraryModel` of the
  list window, on the main actor, and its views. The model gets the
  `Library`, a stream of `ListeningFacts` and a closure for a tap on a
  chapter. It has the states of the levels "books" and "chapters", the text of
  the search, the state of REM and the confirmation. It gives each row by its
  place, with its texts and its label for VoiceOver. It also gives the place
  where the list stands. An answer of the library that comes late changes
  nothing. The view `LibraryWindow` shows the level "books" with the kit: the
  title bar, the list, the message, REM and the search field. The view
  `LibraryConfirmation` shows the confirmation of a removal over a scrim, at
  the place `list-confirm` of `skin.md`. When the confirmation comes, the
  keyboard goes away and the text of the search stays. `LibraryLayout` does
  the sums of the window and of that place. The views for the level
  "chapters" come with #181. Of the project the module depends on
  `LibraryCore`, `SourceAPI`, `DesignSystem` and `Localization`, and on no
  source. Its tests use `SourceFake`. The app target links it. Spec E-07, "The
  screen" (#179 and #180).
- `CarPlayUI` (layer "Car screen"): the car scene, a stub of stage 1 in the
  templates that CarPlay draws. `CarScreen`, on the main actor, gets a
  `CarInterface`, any `MediaSource` and a `MinimalPlayer`. At the start it sets
  the root template, the list "Books", with the text "Loading…" and no row.
  Then it asks the source for `collections()`. The list gets one row for each
  book. If the source lists no book, the list says "No books". If the source
  fails, the list says the name of the error. A tap on a row plays the first
  track of the book from the start. When the sound starts, the screen pushes
  the system's Now Playing template. A failure of the source or of the player
  presents an alert with the name of the failure. A tap while a row loads does
  nothing. `CarInterface` is the small protocol of what the screen asks of the
  interface controller, so that tests run without a car, and
  `CPInterfaceController` conforms to it. The six texts are `CarStrings` of
  `Localization`, English only. Of the project the module imports `PlayerCore`,
  `SourceAPI` and `Localization`, and no source. Its tests use `SourceFake`.
  The app target hands it the interface controller, the source and the car's
  player. Spec E-09, "Modules" and "The car scene".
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
- `SourceFake` (layer "Sources"): the fake source `FakeSource`. It conforms
  to `MediaSource` over a `FakeCatalog`. This is a value of books and tracks.
  The fake source computes their bytes from the test sound.
  `FakeCatalog.standard` has 14 books. These are "Sound check", then "Twelve
  hours", then 12 test books in the public domain. The first test book has 80 chapters, and one has 135
  (spec E-02, "The fake source", and spec E-07, "The test books"). The controls
  of the fake source are for tests only. The app target does not use them (spec
  E-02, "The fake source", C6). They are failures of a kind of call
  (`FakeSource.Call`) and a gate that holds the calls of a kind until the test
  opens it. They are also changed and removed tracks and books, a sign-in
  script (`FakeSignIn`) and the end of a session from outside. The last ones are
  a source that does not list its collections, and the log of reads
  (`FakeRead`). One lock keeps everything that changes. The test sound is the
  resource `Resources/scale.mp3`, copied byte for byte, and `TestSound`, the
  access to its bytes. Of the project it imports `SourceAPI` only, besides
  Foundation. `scripts/make-test-sound.sh` writes the file again from
  nothing. It needs LAME, which is no dependency of the app or of the build.
  No check and no `make` target runs it. Only the app target and test targets
  may depend on the module (ADR-0002, rule 1). The app target links it and
  uses none of its controls. Spec E-02, "Modules" and "The test sound".
- `PlayerCore` (layer "Core"): the stream adapter, which feeds `AVPlayer`
  from a `MediaStream` through the resource loader of an asset, and the
  minimal player. `StreamAsset`, an `AVURLAsset`, holds the adapter.
  `StreamLoader` answers the content information and feeds each range with
  reads of at most 256 KiB. `StreamFailure` is what the owner of the asset
  learns when a stream fails. `MinimalPlayer`, on the main actor, plays one
  track of any source from a given time and stops. Its states are idle,
  loading, playing and failed with a `StreamFailure`, read and followed
  through `states()`. It sets the category `playback` of the audio session
  when it plays, and its volume is set when it is made. Five events end a
  play: a stop, a new play, the end, a failure and a pause it did not ask for.
  At each of them it takes the item out of its system player. It also closes
  the adapter, which then reads nothing more. Each player has a system player of its own. Nothing is shared but the
  audio session. The now-playing part, `NowPlayingPart`, is off by default.
  With the part on, the system's Now Playing shows the chapter, the book and
  the time of the player. The remote commands play, pause and toggle play and
  pause then control the player. Spec E-09, "The now-playing part of
  `PlayerCore`". Of the project the module imports `SourceAPI` only, besides
  Foundation, AVFoundation, MediaPlayer and UniformTypeIdentifiers. Its tests
  use `SourceFake`. The app target links it and makes the minimal player. Spec
  E-02, "Modules" and "The first part of the player".
- `LibraryCore` (layer "Core"): the books, the chapters, their order and the
  search. The actor `Library` gets the sources from the app target, as values
  of `MediaSource`. Its first read in a run takes each collection that each
  source lists. It keeps the books in memory until E-11. Two calls at the same
  time ask a source one time, and a failed listing keeps nothing. It gives the
  chapters of a book in the order of that book: the order of the source, or by
  file name. `Shelf` makes the rows of the level "books" from the books, the
  `ListeningFacts` and the text of the search. The module compares texts with
  a fixed locale, and it holds no text for the user. Of the project it imports
  `SourceAPI` only, besides Foundation. Its tests use `SourceFake`. The app
  target links it. Spec E-07, "Modules" and "The library".
- The app target `Clam` (layer "Assembly"), in `App/`. `Assembly` makes the
  objects once per process, before any scene connects. They are `FakeSource`
  (the `SourceID` `fake`, the standard catalog), the `LibraryModel` over a
  `Library` of that source, and a `MinimalPlayer` for the car scene. Only the
  car's player has the now-playing part on. The entry point `ClamApp`, with
  the SwiftUI life cycle, shows the root that `Assembly` names. The root is
  `MainScreen`, the stub of stage 1 with `-ClamRoot stage1`, or board K5 of
  the kit gallery with `-ClamRoot k5`. `MainScreen`
  puts the picture of the main window over the list window of
  `FeatureLibrary`, and the confirmation of a removal over both. It takes the
  size of the screen and the insets of the system, and it gives the list
  window the height that is left. `-ClamRoot stage1` shows `AboutView` and
  under it `KitGalleryView`, in one system scroll view with the defaults of
  the system. `-ClamRoot k5` shows `KitGalleryView` with board K5 only, at
  the top and with no scroll view around it. These stay for the UI tests. A
  build from TestFlight gets no argument, so it opens on `MainScreen`.
  The argument `-ClamFake` takes a word that sets the fake source. `no-book`
  gives a library with no book. `books-wait` closes the gate of
  `collections()`, so that the books never come. `books-fail` fails
  `collections()` one time with `network`. Any other word, and no word, gives
  the standard catalog. The output volume of the car's player is the argument
  `-ClamOutputVolume` (0 to 1, and 1 without it). A value that is no number is
  0, and the player cuts a number outside 0 to 1 to that range. `UserDefaults`
  reads a negative value written as `-1`, and the form `-ClamOutputVolume=0`,
  as a missing key, which gives 1. The argument matters only for the UI tests,
  which pass 0, and a Release build on a phone gets none. `Assembly` also makes
  the skin once: the retro skin, or the plain skin for `-ClamSkin plain`, which
  the UI tests use. `ClamApp` hands `Bundle.main.infoDictionary` to
  `AboutModel`. The root sets the skin in the environment and applies the look
  of iOS that the skin names, which is dark for the retro skin.
  `CarSceneDelegate` is the delegate of the car scene: the system makes it, and
  it conforms to `CPTemplateApplicationSceneDelegate`. On connect it hands the
  interface controller, the source and the car's player to `CarPlayUI`. On
  disconnect it lets them go. The target links the products `Localization`, `FeatureAbout`,
  `SourceAPI`, `SourceFake`, `PlayerCore`, `LibraryCore`, `FeatureLibrary`,
  `CarPlayUI`, `DesignSystem`, `SkinRetro` and `FeatureKitGallery` of
  `Packages/ClamKit`. It is the only target besides test targets that links
  `SourceFake` (ADR-0002, rule 1). It holds no text for the user and no logic
  beyond making these objects (ADR-0002, rule 5). It uses none of the
  controls of the fake source. Its `Info.plist` holds the key `UILaunchScreen`
  (the color `launch-back` and the picture `launch-mark` of the catalog),
  `ITSAppUsesNonExemptEncryption` = `NO`, portrait as the only orientation and
  no usage description. It also declares the car scene:
  `UIApplicationSupportsMultipleScenes` is `true`, and one configuration is for
  the role `CPTemplateApplicationSceneSessionRoleApplication`, with
  `CarSceneDelegate`. `UIBackgroundModes` holds `audio`, so that the car's
  player plays on with the phone locked (spec E-09, "The now-playing part of
  `PlayerCore`" and "The car scene").
  `App/Clam.entitlements` holds the one key `com.apple.developer.carplay-audio`.
  `Config/Base.xcconfig` sets `CODE_SIGN_ENTITLEMENTS` to that file when the
  bundle id is `com.kyukhin.clam`, and to nothing for any other bundle id. Spec
  E-09, "The car scene" and "The entitlement and the signing".

The twelve modules compile in Swift language mode 6 with warnings as errors.
Spec E-01, "Layout" and "Project settings". Spec E-02, "Modules". Spec E-09,
"Modules".

| Modules | Made real by |
|---|---|
| `SourceTelegram`, in its own package `Packages/SourceTelegram` | Stage 3 of `v0.1.0`, "Telegram reads" |
| The rest of `PlayerCore`, `PositionStore`, `ListeningCore`, further `Feature…` | The epic that fills each. Its spec says so |

The invariant behind the layers (CLAUDE.md, invariant 1): nothing except the
app target depends on a concrete source. CLAUDE.md and the skills use general
names; in this project `source-api`, `source-fake` and `source-telegram` are
`SourceAPI`, `SourceFake` and `SourceTelegram`, `core-*` is the Core layer,
`feature-*` is `Feature…`, and `app` is the app target `Clam`.

## Screens and data

**Exists:** the main screen. The app opens on it. It is `library.html` as
built, for the level "books". The picture of the main window stands at the top
of the screen, under the status bar. It has no content and no control yet. Under
it stands the list window of `FeatureLibrary`, which ends at the bottom of the
screen, or at the keyboard. The title bar says "Books". The list has a row for
each book of the fake source, with its title, its count of chapters and its
percent. Under the list the window has REM and the search field. ADD and the
other buttons are in the picture and do nothing. A text in the search field
leaves the books that have it in their title. REM, a tap on a book and
"Remove" take the book out of the list. "Cancel" changes nothing. The
confirmation stands 138 pixels over the end of the rows. The row of the
book keeps the bar of a row under the finger behind it. The keyboard goes
away when it comes. While the
library reads or fails, or has no book, the list shows a message. After a
failure the message has the action "Try again". The main window and the
confirmation are drawn as the pages of E-07 draw them. A tap on a book without
REM, and the levels of the chapters, come with #181.

The stub of stage 1 is behind `-ClamRoot stage1`. It shows `AboutView`, which
has three lines of text in the plain system look and no control. On a simulator
it shows `Clam`, `Version 0.1.0` and `Build 1`. Under it the app target shows
the kit gallery of `FeatureKitGallery` in the retro skin, in the dark look of
iOS. It is `kit.html` as built. It has the boards K1 to K15 and K17. Each board
fills the width of the screen, and a pixel of the look is that width divided by
275.
**Decided,** spec E-05, "Decisions" of 2026-12-19: each window fills the width
of the screen. A pixel of the look is then that width divided by 275. kyukhin
approved the spec on 2026-12-19. The kit has this rule (#166), and the gallery
builds each board by it (#167).
Since #180 the gallery shows only with `-ClamRoot stage1`, and since #196
board K5 also shows alone with `-ClamRoot k5`. So a build from TestFlight
does not show them (spec E-07, "Decisions", 1). Its code is still in
each build. E-15 checks that no build for App Review has it (spec E-05, "The
gallery and the assembly").

On a CarPlay screen the app shows the car scene of `CarPlayUI`, a stub of
stage 1 in the templates that CarPlay draws. Clam is on the home screen of the
car. A tap on it opens the list "Books". The car scene gives the list a row
for each book of the fake source. These are 14 books: "Sound check", "Twelve
hours" and the 12 test books of spec E-07. CarPlay shows at most
`CPListTemplate.maximumItemCount` rows and drops the rows after them. The
system gives that number. A tap on a row plays the first chapter of that book
and opens the system's Now Playing screen. Spec E-09, "On the car screen".
Nobody tried the scene in a car yet. That needs a build in TestFlight (spec
E-09, T2).

There is no stored data (spec E-01, "On the phone", and spec E-02). The
declarations of the source contract, the track key among them, are in
`SourceAPI`. `SourceFake` implements them, and the app uses them for the books. The position store is decided and not built: ADR-0004 and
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
holds no value. The profile of the project is `Clam App Store CarPlay` (spec E-09,
CP2). kyukhin copies the example to `Config/Local.xcconfig`, which git ignores
and `Config/Base.xcconfig` includes when it is there (step K5). The delivery
reads its values as plain lines and passes them to `xcodebuild` as build
settings. The file does not enter the clean copy. It names the App Store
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
| The workflow `.github/workflows/ci.yml` with the job `check` | **Gone.** #37 added it, and it ran from 2026-11-29. The job `compat` (#55) went with #98 (spec E-09, "Decisions", 2026-12-08). kyukhin decided on 2026-12-10 to remove the job `check` and the workflow, and #135 did so (spec E-03, "Decisions") | spec E-03, "Decisions" |
| The review of every pull request by CodeRabbit | **Exists** since 2026-11-29 (#43), with the settings of `.coderabbit.yaml`. The bot starts by itself, 11 to 13 seconds after a pull request is opened, and a review takes 6 to 8 minutes. One review an hour is included: the push to #50, 4 minutes after its review, got "Review rate limited" | ADR-0005; spec E-03, "On a pull request" and C10; the steps are in CLAUDE.md, "Review of a pull request" |

No job runs on GitHub. The review is the only check on a pull request, and no
merge requires it. The checks on kyukhin's Mac decide whether a task is done,
and kyukhin's "yes" merges.

## Keeping this file current

The architect updates this file when an epic becomes `implemented`. A task
that first creates a command, a module or a path named here has this file in
its change scope and updates that part in the same commit. Move a part from
"decided" to "exists", keep the pointer to its owner and do not copy the
owner's text.

A ticket that adds a module, or changes what a target depends on, updates
"Modules" and its diagram.
