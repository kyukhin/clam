# E-09: Car screen probe

> Status: implemented (approved by kyukhin 2026-12-02) · Milestone: v0.1.0 · Epic: #14 · Tickets: #98 (T4), #94 (kyukhin's step), #95 (T1), #96 (T2), #97 (T3), #127 (T5) · Updated: 2026-12-11

Read first: `docs/architecture/OVERVIEW.md`. ADR-0001: facts V1 to V4 and V10,
assumptions A4 to A6, the rows "Toolchain" and "Car screen". ADR-0002: the
graph, the row "Car screen", rules 1, 3, 5 and 6. Spec E-01: "Project
settings", "TestFlight delivery", "Secrets and signing material", "Checks", K4
and K5. Spec E-02: the fake source and the minimal player, which the probe
uses. Spec E-04: "What later epics owe the README".

## Why

Apple granted the CarPlay entitlement (#39). The probe is the smallest car
scene that shows whether Apple's grant, the profile, the scene declaration and
the player work together. It runs in the CarPlay Simulator of Xcode 27 with
kyukhin's iPhone, and in kyukhin's car.

E-09 is in stage 1 of `v0.1.0`, after E-02. The description of the milestone
follows when kyukhin approves its new text. E-09 covers no MVP item: M10, the
car screen of the product, is E-19 in `v0.5.0`. The probe serves PRD §12 (the
risk "Apple does not grant the CarPlay entitlement or delays it"), §11 (S7)
and Q1. It answers A4 to A6 of ADR-0001, decides whether the Xcode 26 build is
kept, and creates `CarPlayUI` (ADR-0002).

## Behavior

### On the car screen and on the phone

The car scene is a stub of stage 1 (question 5). CarPlay draws every template
in Apple's look (ADR-0001, V1), and the probe sets no image, no color and no
icon of its own.

| State | What the car screen shows |
|---|---|
| The home screen of the car | Clam, with the name "Clam" and the placeholder icon of E-01. A tap opens the list |
| Loading: from the moment the scene connects to the answer of the source | The list "Books" with no row and the text "Loading…" |
| Books listed | One row for each book, in the order of the source, with the title the source gives. CarPlay shows at most `CPListTemplate.maximumItemCount` rows and drops the rows after them. The system gives that number, and a car can set a number of its own. The fake source gives 14 books: "Sound check", "Twelve hours" and then the 12 test books of spec E-07 |
| The source lists no book | "No books" |
| The source failed | "The books did not load: `notFound`", with the name of the error in place of `notFound` |
| A row tapped, until the first sound | The row shows the system's loading mark. A tap on any row does nothing until then |
| Playing: the first chapter of the tapped book, from its start | The system's Now Playing opens when the sound starts (question 2). It shows the chapter, the book, the elapsed time, the duration and a play and pause control. The system's Back button returns to the list |
| Paused by the pause control | Now Playing keeps the chapter at the time where it stopped. Play starts it again from 0:00: the minimal player of E-02 has no pause and no resume |
| The chapter ended | Silence. Clam takes its chapter off Now Playing. What the system's screen then shows is recorded (B6) |
| The play failed | An alert: "The book did not play: `notFound`", with the name of the error, and the button "OK". The list stays, and nothing opens |

| Condition | What happens |
|---|---|
| The phone is locked, in a pocket | The same as above (question 3) |
| Another app fills the car screen while Clam plays | The sound goes on (question 3). The car's own Now Playing shows Clam's chapter |
| Clam is not running on the phone when the car connects | The same as above: the app builds its objects before any scene connects (ADR-0002, rule 3) |
| The car or the cable is disconnected while it plays | The sound stops and does not go on from the phone's speaker, as E-02's player stops at a pause it did not ask for |
| A call, the navigator's voice, Siri: any interruption | The sound stops and does not continue, as E-02's player does. Continuing is E-08's |
| The sound check of E-02 plays on the phone at the same time | Both sound. The probe does not coordinate the two: that is `ListeningCore`'s (ADR-0002), after this epic |
| No network, airplane mode | The same: the fake source needs no network |
| A phone set to Russian or Greek | English texts, until E-06 (question 5) |
| The phone's lock screen while Clam plays on the car | The same chapter with play and pause |

The phone screen of E-01 and E-02 does not change, and the app asks for no
permission. The app has an entitlements file, declares a second scene and has
the audio background mode (question 3).

### What kyukhin does by hand

Only kyukhin can do CP1 to CP3. Ticket #94 holds the click path and the
command that reads the profile. kyukhin does them in one sitting, after the
first delivery of E-01 (#59) and before the device check of T2. A delivery in
between signs with a profile made before the change.

| Step | Result |
|---|---|
| CP1 | On developer.apple.com the App ID `com.kyukhin.clam` has the CarPlay audio capability on, and no other CarPlay capability. kyukhin tells the dispatcher its name as the page shows it (R3) |
| CP2 | A new distribution profile `Clam App Store CarPlay`, with the certificate "Apple Distribution" of E-01, K4. It carries `com.apple.developer.carplay-audio`. If it carries only `com.apple.developer.playable-content`, or neither, kyukhin stops, and the probe waits for Apple (B3) |
| CP3 | `Config/Local.xcconfig` has the line `CLAM_RELEASE_PROFILE = Clam App Store CarPlay`. `make testflight` without anything after it shows all three conditions as holding |
| Later | When the first build with the new profile is in TestFlight, kyukhin removes the profile `Clam App Store` on developer.apple.com |

### Decisions

kyukhin answered the five questions of the draft on 2026-12-02 and then said:
"I am OK with the doc". The dispatcher read that as the approval of this spec.
The answers are translated.

| No. | Question | Answer of kyukhin |
|---|---|---|
| 1 | Which CarPlay entitlement did Apple grant? | "CarPlay Audio App (CarPlay framework)", as Apple's e-mail says. The key is `com.apple.developer.carplay-audio` |
| 2 | What does the car's Now Playing show? | Option (a): the chapter, the book, the time, and play and pause that work |
| 3 | Does the probe get the audio background mode? | Yes, from T2. E-02's screen still stops its own sound when the phone leaves it |
| 4 | Is Xcode 26 still needed (#40), and is the Xcode 26.6 build kept? | Option (a): "Not needed". #40 is closed. ADR-0007 ends the rule of ADR-0001, "Toolchain", that the code also builds with Xcode 26.6. T4 removes the job `compat`. The Mac may move to macOS 27, which E-01, K1, forbids until E-09 is done |
| 5 | Is the car scene a stub of stage 1, like the screens of E-01 and E-02? | Yes: no page of the designer, English texts until E-06, in no build for App Review or the App Store |

Other decisions of kyukhin:

- 2026-11-30: the stub screens of E-01 and E-02 stay without the designer
  (CLAUDE.md, "Design"). The car scene joins them (question 5).
- 2026-11-30: a build reaches a phone through TestFlight, and the project sets
  up no development signing (spec E-04, question 3).
- 2026-12-01: Apple's e-mail assigns the entitlement to the developer account
  (comment on #39).
- 2026-12-02: "Can we make a test CarPlay app right away?", then "let's go"
  (comment on #14). E-09 moves to stage 1, after E-02, with a new short spec.
- 2026-12-02: a wish for "something like Winamp skins, both on the phone and
  on CarPlay" (#10 holds the words). It is for the designer and the spec of
  E-05, and no requirement of this probe.
- 2026-12-08: "The whole compat." The job `compat` goes now and does not wait
  for ADR-0007: T4 removes it first.
- 2026-12-09: a failed step 3 of C9 is a result for ADR-0007 and not a defect
  of T2 (#92). The rule is under the test plan.

Decisions of the architect, approved with the spec. The date is 2026-12-02
where an item names none.

- A change of E-02 to its fake source or its minimal player sends this spec
  back to `draft`. The probe plays the test sound of E-02 with both.
- The probe runs from internal TestFlight builds only (ADR-0001, V4). No build
  goes over a cable from Xcode.
- The car screen has its own minimal player, made by the app target. E-02's
  screen stops its player when the phone's scene goes to the background, and
  the car has to play with the phone locked.
- The delegate class of the car scene is in the app target, and holds no logic
  and no text (ADR-0002, rule 3).
- The entitlement follows the bundle id: only a build with `com.kyukhin.clam`
  carries the entitlements file. So a build with one's own keys needs no grant
  of Apple's and no new local key.
- The profile is new, with a new name, and not an edit of `Clam App Store`. So
  a delivery that still names the old profile fails at the archive step,
  before any upload.
- The results are ADR-0007, not a section of this spec: they outlive the epic.
  The repository is public, so the ADR names nothing of kyukhin's car beyond
  wired or wireless CarPlay.
- The probe stays in the internal builds until an epic replaces it or removes
  it. E-15 removes it from the first build for App Review, the entitlement
  included, or checks that it is gone.
- 2026-12-08: T4 is cut in two. T4 keeps the workflow and the sentences that
  describe it, and T5 takes the documents that depend on the end of the Xcode
  26.6 rule. From T4 to ADR-0007, no command builds the code with Xcode 26.6.
  The Mac stays on macOS 26 until T5 (E-01, K1).
- 2026-12-08: the removal of `compat` does not end the runs that GitHub
  cancels (2026-12-07, pull request #126).
- A skin reaches the car only as images that Apple's templates take. These are
  the artwork on Now Playing, images of list rows, grid buttons and tabs, and
  one-color icons of the app's own buttons. Colors, fonts and the layout stay
  Apple's, and a playlist beside the player is not possible (Apple's CarPlay
  documentation, read on 2026-12-02).

## Design

### Modules

All in `Packages/ClamKit` but the app target. The layers and what a layer may
import are ADR-0002.

| Module | Layer | Imports from the project | Frameworks | Holds |
|---|---|---|---|---|
| `CarPlayUI`, new | Car screen | `PlayerCore`, `SourceAPI`, `Localization` | CarPlay, UIKit, Foundation | The list and its states, the tap, the push of Now Playing, the alert. What it asks of the interface controller is a protocol of its own, so that tests run without a car |
| `CarPlayUITests`, new | Its test target | `SourceFake`, which ADR-0002, rule 1, allows | | |
| `PlayerCore`, of E-02 | Core | `SourceAPI` | AVFoundation, MediaPlayer | The now-playing part (below) |
| `Localization`, of E-01 | UI resources | nothing | Foundation | Six keys more, with an accessor type next to `AboutStrings` |
| The app target `Clam` | Assembly | `CarPlayUI` more | CarPlay more | The car's scene delegate, the car's player, the entitlements file, the keys of the Info.plist |

### The car scene

- **The Info.plist.** `UIApplicationSupportsMultipleScenes` is `true`.
  `UISceneConfigurations` has one entry, under
  `CPTemplateApplicationSceneSessionRoleApplication`. In it `UISceneClassName`
  is `CPTemplateApplicationScene`, `UISceneConfigurationName` is `CarPlay`,
  and `UISceneDelegateClassName` is `$(PRODUCT_MODULE_NAME).` and the name of
  the delegate class. `UIBackgroundModes` is `audio` (question 3).
- **The phone's scene** keeps the `WindowGroup` of the app target and gets no
  entry. That the SwiftUI life cycle shows a car scene declared next to it is
  assumption A6, which C9 answers.
- **The delegate,** `CarSceneDelegate` in `App/`, conforms to
  `CPTemplateApplicationSceneDelegate`. It implements
  `templateApplicationScene(_:didConnect:)` and its disconnect counterpart
  only. On connect it hands the interface controller, the source and the car's
  player to `CarPlayUI`. On disconnect it lets them go.
- **The objects.** The app target builds the source, both players and what
  `CarPlayUI` needs when the process starts. Where it keeps them is the
  developer's choice. `CarPlayUI` holds no global.
- **The list.** At connect `CarPlayUI` sets the root template at once: a list
  in the loading state. It fills the list when `collections()` of the source
  answers (CONTRACTS.md). A source whose `listsCollections` is false throws
  `invalidRequest` (MS-14), and the list shows that as its failure.
- **The tap.** The handler of the row takes the first track of the book from
  `tracks(in:)`. It asks the car's player to play it from 0, with the titles
  of the track and of the book. It calls its completion when the player plays
  or fails. Then `CarPlayUI` pushes `CPNowPlayingTemplate.shared`, or presents
  an alert template. Root and Now Playing are two templates of the five an
  audio app may stack.
- **Now Playing** is the shared template with its defaults: no Up Next button,
  no Album Artist button, no buttons of the app.
- **The texts** of the table of states are six keys of the String Catalog of
  `Localization`, English only (question 5). The two failure texts end in
  `%@`: the name of the `SourceError`, or "unplayable", as E-02's screen shows
  it. Every ticket that adds a text states this exception to the translation
  rule of the developer's skill.

### The now-playing part of `PlayerCore`

The part belongs to `PlayerCore` because the lock screen and the remote
commands are its job (ADR-0002). It is off by default. The app target switches
it on for the car's player only, so the sound check of E-02 behaves as its
spec says. E-08 replaces the part with the real player.

| Case | What the part does |
|---|---|
| The player plays | Now Playing holds the title of the chapter, the title of the book as the album title, the duration, the elapsed time and the rate |
| Pause | The player stops. The chapter stays, with the elapsed time where it stopped and the rate 0 |
| Play | The last chapter plays again from its start |
| The end of the chapter, a failure, any pause the app did not ask for (E-02), `stop()` | The chapter goes off. The car scene does not call `stop()` |
| A new play while a chapter plays | That chapter stays at the time where it was, with the rate 0, until the new chapter plays, fails or ends |
| The commands | Play, pause and toggle play and pause are enabled. Every other command is disabled: skips, the next and the previous track, seeking |
| Artwork, the audio session | No artwork: an image is a matter for the designer and kyukhin. The audio session stays as E-02 sets it |

### The entitlement and the signing

- C1 states what `App/Clam.entitlements` holds and what
  `CODE_SIGN_ENTITLEMENTS` is. `Config/Base.xcconfig` sets it. The file is
  written by hand in the format that `whitespace` passes.
- Release stays signed manually, with "Apple Distribution" and the profile of
  `CLAM_RELEASE_PROFILE` (E-01). With automatic signing, iOS does not install
  the app in CarPlay (Apple).
- Only a delivery needs CP1 to CP3: `make archive` signs nothing, and a Debug
  build for the simulator needs no profile. A delivery with a profile that
  lacks the entitlement stops at the archive step, so nothing reaches Apple.

### Checks

- The check tool, the table of `boundaries`, `release-guard`, the delivery and
  `Config/allowed-dependencies.txt` do not change. `boundaries` holds
  `CarPlayUI` to its row: Core, `SourceAPI` and `Localization`, no `Feature…`.
  CarPlay stays allowed only in `CarPlayUI` and in the app target. C5 states
  what `make lint` rejects.
- The Info.plist keeps its exception from W2 (E-03). The probe uses no API
  that the iOS 26 SDK lacks.
- C8 and C12 state what the other documents say after the tickets. Each ticket
  names its places.

### What the probe records: ADR-0007

ADR-0007 holds R1 to R8. The architect wrote it from the section "Check by
kyukhin on device" of `docs/qa/0096.md` (T3). It is a kyukhin gate: it changes
the row "Toolchain" of ADR-0001 (question 4).

| No. | Result, and where it comes from |
|---|---|
| R1 | Whether CarPlay Simulator shows Clam from a TestFlight build, and whether Device Hub asked for Developer Mode (C9) |
| R2 | The same in kyukhin's car with the phone locked. Wired or wireless CarPlay, the iOS version, what the steering wheel's buttons did (C10) |
| R3 | The name of the capability, the key in the profile, and whether the profile had it at the first try. What the entitlement allows by Apple's documentation (CP1, CP2, B3) |
| R4 | A4, A5 and A6 of ADR-0001, each answered or closed with its reason (C9, V4) |
| R5 | Whether the sound goes on with the phone locked and when another app fills the car screen (C9, C10, B5) |
| R6 | What the system's Now Playing shows after Clam takes its chapter off (B6) |
| R7 | The code no longer has to build with Xcode 26.6, and the Mac may move to macOS 27 (question 4) |
| R8 | What E-19 takes from the probe. Each try on a car screen is a TestFlight build until a spec adds signing for a build over a cable |

### Not verified yet

ADR-0007 records the answers to B1 to B6. For B6, and for a part of B2 and of
B5, its answer is "not observed". B1 to B6 were not verified when kyukhin
approved the spec. The plan was that C9 answers B1, B2, B4 and B6, CP2
answers B3, and C9 and C10 answer B5.

- B1: a TestFlight build appears in CarPlay Simulator. Apple's pages describe
  only a build run from Xcode.
- B2: Device Hub opens CarPlay Simulator for an iPhone that never ran a build
  from Xcode.
- B3: the new profile carries `com.apple.developer.carplay-audio`. Thread
  850675 on Apple's developer forums reports only
  `com.apple.developer.playable-content` for the same grant.
- B4: A6.
- B5: the app plays with the phone locked and its phone scene in the
  background or never opened. Thread 782759 on Apple's forums reports an audio
  session that sometimes fails to start then.
- B6: what the system's Now Playing shows after Clam takes its chapter off.

### Not in E-09

E-19: "Continue", the chapters of a book, ±30 s, the position, search and the
real library on the car screen. E-19 also has the steering wheel's next and
previous as ±30 s (PRD M5). E-08: continuing after an interruption, and the
audio session for a book. The designer and the spec of E-05: artwork, and any
skin on the car screen. E-06: Russian and Greek. No epic: signing for a build
over a cable, and Apple HomeView, which is not checked.

## Test plan

Epic #14 lists the tickets in the order of work. The QA report of a ticket
holds the proof of its rows: `docs/qa/0098.md` (T4), `docs/qa/0095.md` (T1),
`docs/qa/0096.md` (T2), `docs/qa/0097.md` (T3).

| No. | Acceptance criterion | Ticket | Proved by |
|---|---|---|---|
| C1 | `App/Clam.entitlements` holds `com.apple.developer.carplay-audio` = `true` and nothing else. `CODE_SIGN_ENTITLEMENTS` is that file for Debug and Release with the default bundle id. It is empty with `CLAM_BUNDLE_ID=org.example.Clam`, and it is empty for `ClamUITests`. `make build` passes in both cases without `Config/Local.xcconfig`. No key goes into the local settings. The delivery and the release guard do not change. | T1 | By hand by QA: `plutil -p`, `xcodebuild -showBuildSettings`, `make build` both ways, `git diff` |
| C2 | The Info.plist of the built app has `UIApplicationSupportsMultipleScenes` = `true`. It has one configuration for `CPTemplateApplicationSceneSessionRoleApplication` as "The car scene" says, and its delegate class is in the app target. `UIBackgroundModes` = `audio`. The phone screen still starts and shows what E-01 and E-02 show. | T1: the scene keys. T2: the background mode | By hand by QA: `plutil -p` on the built Info.plist. UI test: `make ui-test` |
| C3 | The list has the title "Books". It has one row per book, in the order of the source, with the title of the book. It shows "Loading…" while the source has not answered, and "No books" for a source without a book. For a failure it shows "The books did not load: " and the name of the error. The name is `invalidRequest` for a source that does not list its books. | T1 | Unit: `CarListTests` |
| C4 | A tap on a row plays the first chapter of that book from 0 with the car's player. It pushes Now Playing once, when the sound starts. A failure presents the alert "The book did not play: " with the name of the error and the action "OK". It pushes nothing. The completion of the row is called in both cases. A tap while a row is loading does nothing. | T1 | Unit, on the simulator, at volume 0: `CarTapTests` |
| C5 | `CarPlayUI` is in `Packages/ClamKit` with the imports of "Modules". `make lint` passes, and `Tools/ClamChecks` does not change. `import CarPlay` in a file of `PlayerCore` fails `make lint`. So does `import FeatureSoundCheck` in a file of `CarPlayUI`. `import SourceFake` there fails the build and `make lint`. | T1 | `make lint`. By hand by QA: the three imports, one at a time |
| C6 | The six texts are keys of the String Catalog of `Localization` with an English text each and no other language. | T1 | Unit: `CarStringsTests` |
| C7 | The now-playing part. While the car's player plays, the system's Now Playing holds the chapter, the book, the duration, the elapsed time and the rate 1. Pause stops the player and keeps the chapter with the rate 0. Play plays it again from 0. At the end, at a failure and at a pause the app did not ask for, the chapter goes off. Play, pause and toggle are enabled and every other command is disabled. A player with the part off publishes nothing and enables no command. | T2 | Unit, on the simulator, at volume 0: `NowPlayingTests.swift` in the suite `MinimalPlayerTests`, and one test of `CarTapTests` |
| C8 | The documents follow. "Your own keys" of the README has the item about another bundle id. The example file and the spec of E-01 name `Clam App Store CarPlay`. The specs of E-01 and E-04 have their lines in "History". The OVERVIEW shows `CarPlayUI` and the app target as they are. | T1, T2 | QA reads them against the tickets and runs `make lint` |
| C9 | In CarPlay Simulator, with a TestFlight build, Clam shows the list and plays. It opens Now Playing and answers play and pause, also with the phone locked. | T2 | By hand on the device, kyukhin and the dispatcher |
| C10 | In kyukhin's car, with the phone locked, the same. | T2 | By hand in the car, kyukhin |
| C11 | ADR-0007 holds R1 to R8 as the QA report of T2 records them, and names nothing of the car beyond wired or wireless CarPlay | T3 | QA reads `docs/architecture/adr/0007-car-screen-probe-results.md` against the section "Check by kyukhin on device" of `docs/qa/0096.md`. QA also searches the ADR for a name of the car or of the account. kyukhin accepts the ADR |
| C12 | `.github/workflows/ci.yml` has the job `check` only. The spec of E-01 and the OVERVIEW say so. ADR-0001 says that the code no longer has to build with Xcode 26.6. The workflow is gone (spec E-03, "Decisions", 2026-12-10). | T4, T5 | QA reads the files. The workflow is valid against GitHub's schema. The job `check` runs on the pull request. T5 (#127): the search of "How to verify" in the ticket finds only records and sentences that say the Mac needs no Xcode 26. `make clean-check` exits with 0 |

**The device check, C9 and C10.** `docs/qa/0096.md` holds the steps, what each
step expects and kyukhin's answers. C9 has 11 steps in CarPlay Simulator, with
a TestFlight build of the working tree of T2. C10 has 5 steps in the car,
parked, with the phone locked. kyukhin tells the dispatcher whether CarPlay
is wired or wireless. Nothing else about the car goes into the repository.

**A failed step 3 of C9,** as kyukhin decided on 2026-12-09. Step 3 expects
Clam on the home screen of CarPlay Simulator. It fails when Clam is not there,
also after a reinstall with the window of CarPlay Simulator open. It fails too
when CarPlay Simulator does not open for the iPhone. Either is a result for R1
(B1, B2) and not a defect of T2. Steps 4 to 11 of C9 are then not done, and
C10 covers them. Clam is closed in the app switcher before the phone connects
to the car. Steps 9 and 10 of C9 are done on the car's screen after step 2 of
C10. If C10 then shows what it expects, T2 is committed, and ADR-0007 records
under R1 that CarPlay Simulator did not show Clam. If the car does not show
Clam either, T2 fails. Any other step that does not show what it expects fails
T2.

## Open questions

None. kyukhin closed the five questions of the draft on 2026-12-02
("Decisions").

## History

- 2026-12-02: first draft. It replaces the scope written before Apple's grant.
- 2026-12-02: approved by kyukhin: "I am OK with the doc", after the answers
  to the five questions.
- 2026-12-02: kyukhin approved the spec of E-02, on which the probe builds. So
  the condition for cutting this epic into tickets is met.
- 2026-12-08: kyukhin: "The whole compat." T4 removes the job `compat` first,
  and T5 is new. kyukhin approved the change: "1 yes" (comment on #14).
- 2026-12-08: T4 (#98) and T1 (#95) implemented. C1 also says that
  `CODE_SIGN_ENTITLEMENTS` is empty for `ClamUITests`, as the ticket does.
- 2026-12-09: kyukhin decided what a failed step 3 of C9 means for T2 and T3
  (#92).
- 2026-12-09: T2 (#96), in the working tree. The now-playing part has one row
  more, a small detail: a new play keeps the chapter at the rate 0, and
  `stop()` takes it off.
- 2026-12-11 (kyukhin, translated, as the dispatcher gave it): the half-size
  text replaces the spec of E-09, together with T3. No behavior, design or
  criterion changes, and the status stays `approved`. Git has the full text,
  at commit `8d3c439`.
- 2026-12-11: T3 (#97). ADR-0007, `proposed`, records R1 to R8. "Not verified
  yet" names it, and the cell "Proved by" of C11 names its proof.
- 2026-12-11: T5 (#127) applied ADR-0007 to ADR-0001, the spec of E-01, the
  OVERVIEW and the spec of E-04. #94 and #95 to #98 are closed, and #127 is
  the last work ticket. So the status moves to `implemented`.
- 2026-12-11: #135 removed the workflow `ci.yml` (spec E-03, "Decisions",
  2026-12-10). C12 gains one sentence at the end of its criterion. The status
  stays `implemented`.
- 2026-12-26: #177 of E-07 gave the standard catalog 12 more books. The car
  scene did not change: it gives the list a row for each of the 14 books, with
  "Sound check" and "Twelve hours" first. CarPlay shows at most
  `CPListTemplate.maximumItemCount` rows and drops the rows after them (Apple's
  documentation of `CPListTemplate`). The unit tests get 12 for that number.
  Nobody observed the number in CarPlay Simulator or in the car. The row "Books
  listed" names the limit, and #183 keeps it for the spec of E-19. The status
  stays `implemented`.
- 2026-12-29: #180 of E-07 took the sound check of E-02 off the phone, with
  its player. The app target makes one player now, the player of the car
  scene. The phone shows the main screen of E-07. So the row "The sound check
  of E-02 plays on the phone at the same time" has no case. The car scene, its
  player and the now-playing part did not change. The fake source and the
  minimal player did not change, so the status stays `implemented`.
