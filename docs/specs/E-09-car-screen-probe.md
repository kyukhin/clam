# E-09: Car screen probe

> Status: approved by kyukhin 2026-12-02 · Milestone: v0.1.0 · Epic: #14 · Tickets: #98 (T4), #94 (kyukhin's step), #95 (T1), #96 (T2), #97 (T3), #127 (T5) · Updated: 2026-12-09

Read first: `docs/architecture/OVERVIEW.md`; ADR-0001 (facts V1 to V4 and
V10, assumptions A4 to A6, the rows "Toolchain" and "Car screen"); ADR-0002
(the graph, the row "Car screen", rules 1, 3, 5 and 6);
`docs/specs/E-01-project-skeleton.md` ("Project settings", "TestFlight
delivery", "Secrets and signing material", "Checks", K4 and K5);
`docs/specs/E-02-source-contract.md`, approved by kyukhin on 2026-12-02:
this spec builds on its fake source and its minimal player, and its tickets
are cut only after the spec of E-02 is approved, a condition met since that
day;
`docs/specs/E-04-open-source-basics.md`, "What later epics owe the README".

## Why

Apple granted the entitlement. The comment of 2026-12-01 on #39 records
Apple's e-mail: "the entitlement for a CarPlay Audio App (CarPlay framework)
is assigned to the developer account". The first scope of this epic was
written before that, for a world without the grant: whether the Simulator of
Xcode 26 shows the car scene anyway, and what a real car shows without the
entitlement. Both questions are gone. The probe now runs on the real
entitlement, in the CarPlay Simulator of Xcode 27 with kyukhin's iPhone and in
kyukhin's car.

kyukhin asked on 2026-12-02 whether a test CarPlay app can be made right away
and said "let's go" to moving this epic to stage 1 of `v0.1.0`, after E-02,
with a new short spec. The epic issue names stage 1 since then; the
description of the milestone follows when kyukhin approves its new text.

E-09 covers no MVP item. It serves:

- PRD §12, the risk "Apple does not grant the CarPlay entitlement or delays
  it", and PRD §11, the readiness criterion about S7: the grant is there; the
  probe finds out what stands between it and S7.
- PRD Q1: what the car screen shows for Clam.
- ADR-0001: answer A4 to A6 and decide whether the Xcode 26 build is kept.
- ADR-0002: create `CarPlayUI`.

M10, the car screen of the product, is E-19 in `v0.5.0`. This epic builds the
smallest car scene that shows whether Apple's grant, the profile, the scene
declaration and the player work together on a car screen.

## Behavior

### On the car screen

The car scene is a stub of stage 1 (question 5). CarPlay draws every
template in Apple's look (ADR-0001, V1); the probe sets no image, no color
and no icon of its own. The icon on the home screen of the car is the
placeholder icon of E-01, from the same asset. This spec says what the scene
holds and does. The scene is in internal TestFlight builds only, and in no
build that goes to App Review or to the App Store.

1. Clam is on the home screen of the car, with its icon and the name "Clam".
2. A tap on it opens the list "Books": one row for each book of the source,
   in the order of the source, with the title the source gives. With the
   fake source of E-02 the rows are "Sound check" and "Twelve hours".
3. A tap on a row plays the first chapter of that book from its start. When
   the sound starts, the system's Now Playing screen opens with the title of
   the chapter, the title of the book, the elapsed time, the duration and a
   play and pause control (question 2).
4. Pause stops the sound. Play starts the same chapter again from its start:
   the minimal player of E-02 has no pause and no resume. The system's Back
   button returns to the list.

| State | What the car screen shows |
|---|---|
| Loading: from the moment the scene connects to the answer of the source | The list "Books" with no row and the text "Loading…" |
| Books listed | One row per book |
| The source lists no book | "No books" |
| The source failed | "The books did not load: `notFound`", with the name of the error in place of `notFound` |
| A row tapped, until the first sound | The row shows the system's loading mark. A tap on any row does nothing until then |
| Playing | Now Playing: the chapter, the book, the elapsed time, the duration, pause |
| Paused by the pause control | Now Playing keeps the chapter at the time where it stopped; play starts it again from 0:00 |
| The chapter ended | Silence. Clam takes its chapter off Now Playing. What the system's screen then shows is recorded (B6) |
| The play failed | An alert: "The book did not play: `notFound`", with the name of the error, and the button "OK". The list stays; nothing opens |

In other conditions:

| Condition | What happens |
|---|---|
| The phone is locked, in a pocket | The same as above (question 3) |
| Another app fills the car screen while Clam plays | The sound goes on (question 3); the car's own Now Playing shows Clam's chapter |
| Clam is not running on the phone when the car connects | The same as above: the app builds its objects before any scene connects (ADR-0002, rule 3) |
| The car or the cable is disconnected while it plays | The sound stops and does not go on from the phone's speaker, as E-02's player stops at a pause it did not ask for |
| A call, the navigator's voice, Siri: any interruption | The sound stops and does not continue, as E-02's player does. Continuing is E-08's |
| The sound check of E-02 plays on the phone at the same time | Both sound. The probe does not coordinate the two; coordination is `ListeningCore`'s (ADR-0002), after this epic |
| No network, airplane mode | The same: the fake source needs no network |
| A phone set to Russian or Greek | English texts, until E-06 (question 5) |

While Clam plays on the car, the phone's lock screen shows the same chapter
with play and pause: the system draws both from one source of information.

### On the phone

The phone screen of E-01 and E-02 does not change. The app has an
entitlements file, declares a second scene and has the audio background mode
(question 3). It asks for no permission.

### On the Mac and on GitHub

"Was" is the repository after E-02.

| | Was | Now |
|---|---|---|
| `make test` | The tests of E-01 and E-02 | Also `CarPlayUITests` and the tests of the now-playing part of `PlayerCore`, on the simulator, at volume 0 |
| `make lint` | `boundaries` holds the modules of E-02 | It also holds `CarPlayUI`. The check tool does not change |
| The repository | No entitlements file | `App/Clam.entitlements`, the module `CarPlayUI`, the car's scene delegate in `App/`, new keys in `App/Info.plist` |
| `make testflight` | Signs with the profile `Clam App Store` | Signs with `Clam App Store CarPlay` after CP3. The command does not change |
| The job `compat` on GitHub | Builds and tests with Xcode 26.6 | Removed by T4 (question 4) |

### What kyukhin does by hand

Nobody else can do CP1 to CP3. They are one step, a ticket assigned to
kyukhin, done after the first delivery of E-01 (#59, C11 there) and before
the check on the device of T2. Do CP1 to CP3 in one sitting: a delivery in
between would sign with a profile made before the change.

- **CP1. The capability.** developer.apple.com → Certificates, Identifiers &
  Profiles → Identifiers → `com.kyukhin.clam` → the tab "Capabilities" (or
  "Additional Capabilities", as the page names it) → switch on the CarPlay
  audio capability (Apple's screenshot names it "CarPlay Audio App" for the
  CarPlay framework) → Save. Switch on no other CarPlay capability: "In iOS
  26.3 and later, you can't combine this entitlement with other CarPlay
  entitlements" (Apple, `com.apple.developer.carplay-audio`). Write down the
  name of the capability as the page shows it, and tell the dispatcher: it
  goes into ADR-0007 (R3). Apple's e-mail names the type (question 1).
- **CP2. The profile.** Profiles → + → Distribution, "App Store Connect" →
  the App ID `com.kyukhin.clam` → the certificate "Apple Distribution" of
  E-01, K4 → if the page offers a choice of entitlements, the CarPlay audio
  one → the name `Clam App Store CarPlay` → Generate → Download, and open the
  file: Xcode installs it. Then in Terminal, with the path of the downloaded
  file:

  ```
  security cms -D -i <the downloaded .mobileprovision> | grep -E -A1 'carplay|playable-content'
  ```

  Expected: the line `<key>com.apple.developer.carplay-audio</key>` and
  `<true/>` under it. If it prints only
  `com.apple.developer.playable-content`, or nothing, stop and tell the
  dispatcher: the scene of the CarPlay framework does not connect without the
  key (B3), and the probe waits for Apple. The profile holds no secret; the
  output may be shown.
- **CP3. The local settings.** In `Config/Local.xcconfig`, the line
  `CLAM_RELEASE_PROFILE = Clam App Store CarPlay`. `make testflight` without
  anything after it then shows all three conditions as holding. When the
  first build with the new profile is in TestFlight (C9, step 1), remove the
  profile `Clam App Store` on developer.apple.com. Its file on the Mac can
  stay: no setting names it.

The check on the device, C9 and C10, is kyukhin's too: in CarPlay Simulator
and in the car, with the steps under the test plan.

### Decisions

- 2026-12-01 (kyukhin, comment on #39): Apple answered the request by e-mail:
  "the entitlement for a CarPlay Audio App (CarPlay framework) is assigned to
  the developer account", and the capability can be configured for eligible
  apps.
- 2026-12-02 (kyukhin): "Can we make a test CarPlay app right away?", then
  "let's go" to moving E-09 to stage 1, after E-02, with a new short spec for
  the probe (comment on #14). The scope changes with it: the probe runs on
  the real entitlement.
- 2026-12-02 (kyukhin): "I am OK with the doc", read by the dispatcher as the
  approval of this spec, after kyukhin answered its five questions. The
  answers, translated; each question with the options that were not taken is
  under "Open questions":
  1. The entitlement type is confirmed from Apple's e-mail: "The entitlement
     for CarPlay Audio App (CarPlay framework) has been assigned to your
     account, and you can now configure this capability for eligible apps."
     The key is `com.apple.developer.carplay-audio`.
  2. The car's Now Playing: option (a), the chapter, the book, the time, and
     play and pause that work.
  3. The audio background mode for the probe: yes.
  4. Xcode 26: "not needed", option (a). #40 is closed, ADR-0007 ends the rule
     that the code also builds with Xcode 26.6, and T4 removes the job
     `compat`.
  5. The car scene is a stub of stage 1: yes.
- 2026-12-08 (kyukhin): "The whole compat." The job `compat` goes now and
  does not wait for ADR-0007. T4 removes it first, before the probe.
- 2026-12-08 (architect): T4 is cut in two. T4 keeps the workflow and the
  sentences that describe it. T5 takes the documents that depend on the end
  of the Xcode 26.6 rule, and it comes after ADR-0007. Answer 4 of
  2026-12-02 stands: ADR-0007 ends that rule. From T4 to that ADR, no
  command builds the code with Xcode 26.6. The probe needs no Xcode 26: it
  runs in the CarPlay Simulator of Xcode 27 and in the car. The Mac stays on
  macOS 26 until T5 (E-01, K1).
- 2026-12-08 (architect): the removal does not end the runs that GitHub
  cancels. On 2026-12-07 GitHub found no runner for the job `compat` in three
  attempts on pull request #126. Each attempt ended after 15 minutes, and no
  step ran. The job `check` ended the same way once that day, on a push to
  `master`.
- 2026-12-02 (kyukhin), on the look, with the answer to question 2: "I want
  something like Winamp skins, both on the phone and on CarPlay. There is an
  ordinary player, and to the left of it a playlist with the books and the
  chapters in them, or something like that." This is a wish for the designer
  and for the spec of E-05; #10 holds the words. It is no requirement of this
  probe, which stays a stub. What the car can take of a skin: with the CarPlay
  audio entitlement the car shows only Apple's templates, which CarPlay lays
  out and draws itself, in light or dark as the car sets; only a navigation
  app gets a window of its own (`CPWindow`). So a skin reaches the car only
  as images that the templates take: the artwork on Now Playing, the images
  of list rows, grid buttons and tabs, and the icons of the app's own Now
  Playing buttons, which the system tints in one color. Colors, fonts and the
  layout stay Apple's, and a playlist beside the player is not one of them
  (Apple, "Building your app's initial CarPlay interface", `CPListItem`,
  `CPNowPlayingImageButton`, read on 2026-12-02).
- 2026-12-02 (architect): this spec builds on the fake source and the
  minimal player of E-02, so the epic is cut into tickets only after the
  spec of E-02 is approved. kyukhin approved it on 2026-12-02, and its
  approval changed neither of the two (spec E-02, "History"): the condition
  is met.
- 2026-11-30 (kyukhin): "in general all design changes go only through me
  and the designer", and "yes" to keeping the stub screens of E-01 and E-02
  without the designer (CLAUDE.md, "Design"). The car scene joins those
  stubs (question 5, below).
- 2026-11-30 (kyukhin, spec E-04, question 3): a build reaches a phone
  through TestFlight; the project sets up no development signing.
- 2026-11-27 (ADR-0001 and ADR-0002, accepted): the CarPlay framework,
  templates only, the key `com.apple.developer.carplay-audio`, Release signed
  manually with a profile made by hand; `CarPlayUI` is the car screen, and
  only it and the app target import CarPlay.
- 2026-12-02 (architect): the probe runs in two places, from internal
  TestFlight builds: the CarPlay Simulator of Xcode 27 with the iPhone on a
  cable (ADR-0001, V4; Apple: "In iOS 27 and later, CarPlay development
  requires an iPhone connected to your Mac and the CarPlay Simulator app"),
  and kyukhin's car. No build goes over a cable from Xcode (E-04, question
  3).
- 2026-12-02 (architect): the probe plays the test sound of E-02 from the
  fake source. The spec of E-02 allows it: the fake source lists its books,
  the minimal player plays a track of any source from a given time, and
  `CarPlayUI` may import `PlayerCore` and `SourceAPI` (ADR-0002, the row "Car
  screen"). A change of E-02 to the fake source or to the minimal player that
  this spec relies on sends this spec back to `draft`, also when it comes
  with the approval of E-02.
- 2026-12-02 (architect): the car screen has its own minimal player, made by
  the app target, apart from the one of the sound check. E-02's screen stops
  its player when the phone's scene goes to the background, and the car has
  to go on playing with the phone locked.
- 2026-12-02 (architect): the class that the Info.plist names as the delegate
  of the car scene is in the app target. The system creates it, and the
  objects it needs are built by the app target (ADR-0002, rule 3). It hands
  them to `CarPlayUI` and holds no logic and no text.
- 2026-12-02 (architect): the entitlement follows the bundle id. A build with
  the bundle id `com.kyukhin.clam` carries the entitlements file; a build
  with any other bundle id carries none. So a build with one's own keys does
  not need Apple's grant (E-04, "What later epics owe the README"), without a
  new key in `Config/Local.xcconfig`: the delivery passes only the four
  values of the file and `CLAM_BUNDLE_ID` (E-01, T9), and it and the release
  guard stay as they are.
- 2026-12-02 (architect): a new profile with a new name, not an edit of
  `Clam App Store`. An edited profile is a new file with the old name, and two
  installed profiles of one name leave it to Xcode which one
  `PROVISIONING_PROFILE_SPECIFIER` takes. With a new name one line of
  `Config/Local.xcconfig` changes, and a delivery that still names the old
  profile fails at the archive step with Xcode's message, before anything is
  uploaded.
- 2026-12-02 (architect): the results are an ADR, ADR-0007, and not a section
  of this spec: they outlive the epic. E-19 and the toolchain of ADR-0001
  rest on them. The ADR names nothing of kyukhin's car beyond wired or
  wireless CarPlay: the repository is public.
- 2026-12-02 (architect): the probe stays in the internal builds until an
  epic replaces it or removes it. The first build for App Review has no car
  screen (M10 is `v0.5.0`): E-15 removes the probe from it, the entitlement
  included, or checks that it is gone, as for every stub of stage 1.

## Design

### Modules

All in `Packages/ClamKit` but the app target. The layers and what a layer may
import are ADR-0002; nothing of it is repeated here.

| Module | Layer | Imports from the project | Frameworks | Holds |
|---|---|---|---|---|
| `CarPlayUI`, new | Car screen | `PlayerCore`, `SourceAPI`, `Localization` | CarPlay, UIKit, Foundation | The list and its states, the tap, the push of Now Playing, the alert. What it asks of the interface controller is a protocol of its own, so that tests run without a car |
| `PlayerCore`, of E-02 | Core | `SourceAPI` | AVFoundation, MediaPlayer | The now-playing part (below) |
| `Localization`, of E-01 | UI resources | nothing | Foundation | Six keys more, with an accessor type next to `AboutStrings` |
| The app target `Clam` | Assembly | `CarPlayUI` more | CarPlay more | The car's scene delegate, the car's player, the entitlements file, the keys of the Info.plist |

`CarPlayUI` is a library product of `Packages/ClamKit` with the test target
`CarPlayUITests`, in language mode 6 with warnings as errors, as the other
modules. The test target uses `SourceFake`, which ADR-0002, rule 1, allows.

### The car scene

- **The Info.plist.** `UIApplicationSupportsMultipleScenes` is `true`; it is
  `false` since E-01. Apple: "Your app supports multiple scenes and provides
  a CarPlay main scene." `UISceneConfigurations` gets one entry, under
  `CPTemplateApplicationSceneSessionRoleApplication`: `UISceneClassName` is
  `CPTemplateApplicationScene`, `UISceneDelegateClassName` is
  `$(PRODUCT_MODULE_NAME).` and the name of the delegate class,
  `UISceneConfigurationName` is `CarPlay`. The phone keeps the `WindowGroup`
  of the app target, and no entry for the phone's scene is added. That the
  SwiftUI life cycle shows a car scene declared next to it is assumption A6;
  C9 answers it. `UIBackgroundModes` holds `audio` (question 3).
- **The delegate.** A class in `App/` that conforms to
  `CPTemplateApplicationSceneDelegate` and implements
  `templateApplicationScene(_:didConnect:)` and its disconnect counterpart
  only; the variant with a window is for navigation apps. On connect it hands
  the interface controller, the source and the car's player to `CarPlayUI`;
  on disconnect it lets them go.
- **The objects.** The app target builds the source, both players and what
  `CarPlayUI` needs when the process starts, before any scene connects
  (ADR-0002, rule 3). Where it keeps them so that the delegate reaches them is
  the developer's choice; `CarPlayUI` holds no global.
- **The list.** At connect `CarPlayUI` sets the root template at once, a list
  in the loading state, and fills it when `collections()` of the source
  answers (CONTRACTS.md). Apple: "Perform any startup tasks as quickly as
  possible". A source whose `listsCollections` is false throws
  `invalidRequest` (MS-14), and the list shows that as its failure.
- **The tap.** The handler of the row takes the first track of the book from
  `tracks(in:)` and asks the car's player to play it from 0, with the titles
  of the track and of the book for Now Playing. The completion of the handler
  is called when the player plays or fails; CarPlay shows its loading mark
  until then. When it plays, `CarPlayUI` pushes `CPNowPlayingTemplate.shared`;
  when it fails, it presents an alert template. Root and Now Playing are two
  templates of the five an audio app may stack.
- **Now Playing.** The shared template with its defaults: no Up Next button,
  no Album Artist button, no buttons of the app.
- **The texts.** Six keys of the String Catalog of `Localization`, English
  only (question 5); every ticket that adds a text states this
  exception to the translation rule of the developer's skill, as E-02's do.

| What | English |
|---|---|
| The title of the list | Books |
| Loading | Loading… |
| No book | No books |
| The source failed | The books did not load: %@ |
| A play failed | The book did not play: %@ |
| The action of the alert | OK |

`%@` is the name of the `SourceError`, or "unplayable", as E-02's screen
shows it.

### The now-playing part of `PlayerCore`

Question 2, option (a). The part belongs to `PlayerCore` because
the lock screen and the remote commands are its job (ADR-0002). E-08
replaces it with the real player.

- The app target switches it on when it creates a player; it is off by
  default. Only the car's player has it on, so the sound check of E-02
  behaves as its spec says.
- While the player plays, the system's Now Playing holds the title of the
  chapter, the title of the book as the album title, the duration, the
  elapsed time and the rate.
- The commands play, pause and toggle play and pause are enabled. Pause
  stops the player and keeps the chapter on Now Playing with the elapsed
  time where it stopped and the rate 0. Play plays the last chapter again
  from its start. Every other command is disabled: skips, the next and the
  previous track, seeking.
- At the end of the chapter, at a failure and at any pause the app did not
  ask for (E-02), the chapter goes off Now Playing.
- No artwork: an image is a matter for the designer and kyukhin. The audio
  session stays as E-02 sets it.
- A new play while a chapter plays keeps that chapter on Now Playing. It
  stays at the time where it was, with the rate 0, until the new chapter
  plays, fails or ends. `stop()` takes the chapter off, as the end does. The
  car scene does not call it.

### The entitlement and the signing

- `App/Clam.entitlements` holds one key, `com.apple.developer.carplay-audio`,
  with the value `true`, and nothing else. It is written by hand in the
  format that `whitespace` passes, so it needs no exception.
- `Config/Base.xcconfig` sets `CODE_SIGN_ENTITLEMENTS` to that file when the
  bundle id is `com.kyukhin.clam` and leaves it empty for any other bundle
  id. No key is added to `Config/Local.xcconfig` or to its example.
- Release stays signed manually, with "Apple Distribution" and the profile of
  `CLAM_RELEASE_PROFILE` (E-01). Apple: "If your project uses automatic
  signing, instead of a custom provisioning profile, iOS doesn't install the
  app in CarPlay."
- `make archive` signs nothing (`CODE_SIGNING_ALLOWED=NO`, E-01), and a Debug
  build for the simulator needs no profile, so no check needs CP1 to CP3.
  Only a delivery does.
- A delivery of a tree with the entitlement, with a profile that lacks it,
  stops at the archive step. Apple: "If your app's entitlements file and
  provisioning profile don't refer to the same CarPlay app type, Xcode
  reports a signing error at build time." The upload is the last step, so
  nothing reaches Apple (E-01).

### Checks

- **`boundaries`** (E-01): no change to the tool or to its table. `CarPlayUI`
  is held to its row: Core, `SourceAPI` and `Localization`, no `Feature…`.
  CarPlay stays allowed only in `CarPlayUI` and in the app target. A
  concrete source is outside the closure of `CarPlayUI`, so an import of it
  does not compile (ADR-0002, L1) and the check reports it.
- **`dependencies`** (E-01): `Config/allowed-dependencies.txt` stays empty.
  CarPlay and MediaPlayer are frameworks of the system, not packages.
- **`release-guard` and the delivery** (E-01): unchanged.
- **The checks of E-03:** the new files pass them as they are. The
  Info.plist keeps its exception from W2.
- **`compat`:** T4 removes the job before T1 builds the probe (kyukhin,
  2026-12-08). So no command builds the probe with Xcode 26.6. The probe
  uses no API that the iOS 26 SDK lacks.

### Documents that follow

In the change scope of the tickets:

- `README.md`, "Your own keys" (spec E-04, "What later epics owe the
  README"): one item more: a build with another bundle id carries no CarPlay
  entitlement, needs no grant of Apple's, and Clam does not appear in a car
  with it. The spec of E-04 gets a line in "History". T1.
- `Config/Local.xcconfig.example`: the comment on `CLAM_RELEASE_PROFILE`
  names `Clam App Store CarPlay` as the project's profile. T1.
- The spec of E-01: K4 says that since E-09 the project's profile is
  `Clam App Store CarPlay` (CP2), and so does "Secrets and signing
  material"; a line in "History". T1.
- `docs/architecture/OVERVIEW.md`: the module `CarPlayUI`, the app target
  (the entitlements file, the scenes, the background mode), "Secrets" (the
  name of the profile). T1 and T2.
- ADR-0001 and ADR-0002: a line in "History" each, pointing to ADR-0007.
  T3.
- The workflow and what describes it (kyukhin, 2026-12-08). That is "Checks
  on GitHub" and C9 in the spec of E-01, and the two rows of the workflow in
  the OVERVIEW. T4.
- What depends on the end of the Xcode 26.6 rule (question 4). That is the
  row "Toolchain" of ADR-0001 and K1 of the spec of E-01, with its sentence
  about macOS 27. It is also the paragraph of kyukhin's Mac in the OVERVIEW.
  T5.

Outside the tickets, for the dispatcher: PRD §11 (S7), §12 (the CarPlay
risk) and Q1 speak of the time before the grant and of the Simulator of
Xcode 26, and the CPO corrects them after ADR-0007. CLAUDE.md ("Design")
and `docs/design/README.md` name the car scene of E-09 among the stubs of
stage 1 (question 5). kyukhin's wish for skins on the phone and on the car
goes to the designer and to the spec of E-05 (#10).

### What the probe records: ADR-0007

The architect writes ADR-0007 from the section "Check by kyukhin on device"
of the QA report of T2 (T3). It is a kyukhin gate: it changes the row
"Toolchain" of ADR-0001 (question 4). It holds:

| No. | Result | From |
|---|---|---|
| R1 | Whether CarPlay Simulator shows Clam from a TestFlight build: the icon, the list, the sound, Now Playing; whether Device Hub asked for Developer Mode | C9 |
| R2 | Whether kyukhin's car shows the same with the phone locked; wired or wireless CarPlay; the iOS version; what the steering wheel's buttons did | C10 |
| R3 | The entitlement: the name of the capability on the App ID page, the key in the profile, whether the profile had it at the first try, and what it allows by Apple's documentation: list, grid, tab bar, Now Playing, search, voice control, action sheet and alert templates, a root and four pushed templates, Apple HomeView, no second CarPlay entitlement | CP1, CP2, B3 |
| R4 | A4, A5 and A6 of ADR-0001, each answered or closed with its reason | C9, V4 |
| R5 | Whether the sound goes on with the phone locked and when another app fills the car screen | C9, C10, B5 |
| R6 | What the system's Now Playing shows after Clam takes its chapter off | B6 |
| R7 | The code no longer has to build with Xcode 26.6, and the Mac may move to macOS 27 | question 4 |
| R8 | What E-19 takes from the probe and how it tries a change on a car screen: each try is a TestFlight build until a spec adds signing for a build over a cable | all |

### Not verified yet

- **B1.** That a TestFlight build appears in CarPlay Simulator. Apple's pages
  describe a build run from Xcode: "If you don't run your iOS app on a
  connected iPhone, iOS doesn't install the app in CarPlay." C9 answers it.
  If it does not appear, the car, C10, still answers the main question.
- **B2.** That Device Hub opens CarPlay Simulator for an iPhone that never
  ran a build from Xcode. C9 records what it asks. Apple's fallback is the
  CarPlay Simulator app of "Additional Tools for Xcode".
- **B3.** That the new profile carries `com.apple.developer.carplay-audio`.
  A thread of October 2026 on Apple's developer forums (850675) reports an
  audiobook app with the same grant whose profiles held only
  `com.apple.developer.playable-content`, so that its CarPlay scene never
  connected; it has no answer. CP2 checks the profile.
- **B4.** A6: that the SwiftUI life cycle shows a car scene declared in the
  Info.plist. C9 answers it.
- **B5.** That the app plays with the phone locked and its phone scene in the
  background or never opened. A thread of April 2025 on Apple's forums
  (782759) reports an audio app, with the audio background mode on, whose
  audio session sometimes fails to start (`cannotInterruptOthers`) "when a
  user opens the app from CarPlay while the main app scene is either not
  connected or is currently in the background"; it has no answer. C9 starts
  Clam from the car without opening it on the phone for that reason, and C9
  and C10 record what happens.
- **B6.** What the system's Now Playing shows after Clam takes its chapter
  off. C9 records it.

### Not in E-09

"Continue", the chapters of a book, ±30 s, the steering wheel's next and
previous as ±30 s (PRD M5), the position, search and the real library on the
car screen: E-19. Continuing after an interruption and the audio session for
a book: E-08. Artwork, and any skin on the car screen: the designer and the
spec of E-05 (kyukhin's wish of 2026-12-02, "Decisions"). Signing for a
build over a cable. Apple HomeView, where audio apps run as well: not
checked. Russian and Greek: E-06.

## Test plan

The tickets, in the order of work. This is the architect's planned cut; the
names become final when the epic is cut, as the rules of the specs say. The
epic is cut only after the spec of E-02 is approved, which it is since
2026-12-02 ("Decisions").

- T4 removes the job `compat` (question 4). Since kyukhin's decision of
  2026-12-08 it comes first. It waits for no other ticket and not for
  ADR-0007. Complexity normal.
- The step of kyukhin, CP1 to CP3, a ticket assigned to kyukhin. It comes
  after the first delivery of E-01 and before the check on the device of T2.
- T1, the car scene: `CarPlayUI`, the delegate, the Info.plist, the
  entitlement, the car's player, the six texts and the documents of T1.
  Complexity normal.
- T2, the now-playing part and the background mode, and the check on the
  device. Complexity high: background playback. QA returns
  `PASS-PENDING-DEVICE` with C9 and C10.
- T3, ADR-0007, written by the architect from the QA report of T2.
- T5, cut after kyukhin's decision of 2026-12-08. The documents that depend
  on the end of the Xcode 26.6 rule follow ADR-0007 (question 4). It comes
  after kyukhin accepts ADR-0007. Complexity normal.

Rows with more than one ticket. C2: T1 proves the scene keys, T2 the
background mode. C8: T1 proves the README, the example file and the spec of
E-01, T1 and T2 each the OVERVIEW for what they add. C12: T4 proves the
workflow and what the spec of E-01 and the OVERVIEW say of the workflow. T5
proves ADR-0001, with K1 of the spec of E-01 and the paragraph of kyukhin's
Mac in the OVERVIEW.

| No. | Acceptance criterion | Ticket | Proved by |
|---|---|---|---|
| C1 | `App/Clam.entitlements` holds `com.apple.developer.carplay-audio` = `true` and nothing else. `CODE_SIGN_ENTITLEMENTS` is that file for Debug and Release with the default bundle id. It is empty with `CLAM_BUNDLE_ID=org.example.Clam`, and it is empty for `ClamUITests`. `make build` passes in both cases without `Config/Local.xcconfig`. No key goes into the local settings. The delivery and the release guard do not change. | T1 | by hand by QA. QA runs `plutil -p` on the file, `xcodebuild -showBuildSettings` for both configurations with and without the bundle id on the command line, and `make build` both ways. `git diff` shows nothing under `scripts/` and `Tools/`. (T1: in a clean copy without `Config/Local.xcconfig`, `plutil -p` printed the one key with `true`. `-showBuildSettings` printed `CODE_SIGN_ENTITLEMENTS = App/Clam.entitlements` for `Clam` in Debug and in Release. It printed no such line for `Clam` with `CLAM_BUNDLE_ID=org.example.Clam`, nor for `ClamUITests` in any of the four cases. `make build` exited 0, and so did the Debug build with `CLAM_BUNDLE_ID=org.example.Clam`. The simulated entitlements of the two builds held the key only for the first. `Config/Local.xcconfig.example` changed in a comment only. Nothing under `scripts/` and `Tools/` changed.) |
| C2 | The Info.plist of the built app has `UIApplicationSupportsMultipleScenes` = `true`. It has one configuration for `CPTemplateApplicationSceneSessionRoleApplication` as "The car scene" says, and its delegate class is in the app target. `UIBackgroundModes` = `audio`. The phone screen still starts and shows what E-01 and E-02 show. | T1, T2 | by hand by QA: `plutil -p` on the Info.plist of the built app. UI test: the tests of E-01 and E-02 pass with `make ui-test`. (T1: the Info.plist of the built app had `UIApplicationSupportsMultipleScenes` = `true`, and the one configuration with `CPTemplateApplicationScene`, `CarPlay` and `Clam.CarSceneDelegate`. It had no `UIBackgroundModes`: that is T2's. The built `Clam.app` holds no `Clam.entitlements`. `CarSceneDelegate` is in `App/`.) (T2: `UIBackgroundModes` holds the one value `audio`, and the scene keys of T1 did not change. `make ui-test` passes, and the UI tests of E-01 and E-02 did not change.) |
| C3 | The list has the title "Books". It has one row per book, in the order of the source, with the title of the book. It shows "Loading…" while the source has not answered, and "No books" for a source without a book. For a failure it shows "The books did not load: " and the name of the error. The name is `invalidRequest` for a source that does not list its books. | T1 | unit (`CarPlayUITests`, `CarListTests`): a stand-in for the interface controller, the fake source with its gate, its failures and a catalog without a book. The tests are `theRootIsSetOnceAtTheConnectBeforeTheSourceAnswers`, `theListHoldsOneRowPerBookInTheOrderOfTheSource`, `theRowsFollowTheOrderOfTheSourceNotTheOrderOfTheTitles`, `aSourceWithoutABookSaysNoBooks`, `aFailureOfTheSourceShowsTheNameOfTheError`, `aSourceThatDoesNotListItsBooksShowsInvalidRequest` and `aSceneThatDisconnectedWhileLoadingStaysAsItWas`. |
| C4 | A tap on a row plays the first chapter of that book from 0 with the car's player. It pushes Now Playing once, when the sound starts. A failure presents the alert "The book did not play: " with the name of the error and the action "OK". It pushes nothing. The completion of the row is called in both cases. A tap while a row is loading does nothing. | T1 | unit (`CarPlayUITests`, `CarTapTests`) on the simulator, at volume 0, with the stand-in and the log, the gate and the failures of the fake source. The tests are `aTapPlaysTheFirstTrackAndPushesNowPlayingOnceWhenItPlays`, `theStandardCatalogPlaysTheSoundCheckAndThenTheTwelveHours`, `theCompletionAndTheNowPlayingWaitForTheSound`, `aTapWhileARowLoadsCallsItsCompletionAndDoesNothing`, `aSecondTapOnTheSameRowWhileItLoadsPlaysOnce`, `aFailureOfTheSourceShowsTheAlertWithTheNameOfTheError`, `aTrackTheSystemDoesNotKnowShowsTheAlertWithUnplayable`, `aBookWithoutATrackShowsTheAlertWithNotFoundAndPlaysNothing`, `theActionOfTheAlertSaysOKAndDismissesIt`, `aTapAfterAFailureIsServedAgain` and `aDisconnectWhileARowLoadsEndsItWithoutNowPlayingOrAlert`. |
| C5 | `CarPlayUI` is in `Packages/ClamKit` with the imports of "Modules". `make lint` passes, and `Tools/ClamChecks` does not change. `import CarPlay` in a file of `PlayerCore` fails `make lint`. So does `import FeatureSoundCheck` in a file of `CarPlayUI`. `import SourceFake` there fails the build and `make lint`. | T1 | `make lint`. By hand by QA: the three imports added one at a time and removed. (T1: in a clean copy, `make lint` printed `boundaries: rule 3 of ADR-0002: target PlayerCore imports the framework CarPlay` and `rule 3 ... target CarPlayUI imports FeatureSoundCheck`. For `import SourceFake` it printed `rule 1 of ADR-0002: target CarPlayUI imports the concrete source SourceFake`, and the build of `CarPlayUI` stopped with `Unable to resolve module dependency: 'SourceFake'`. Each file was put back and compared with `cmp`.) |
| C6 | The six texts are keys of the String Catalog of `Localization` with an English text each and no other language. | T1 | unit (`LocalizationTests`, `CarStringsTests`), as E-02's C14. The tests are `theListIsTitledBooks`, `theLoadingTextUsesTheEllipsisCharacter`, `theEmptyListSaysNoBooks`, `theListFailurePutsTheWordAfterTheColon`, `thePlayFailurePutsTheWordAfterTheColon`, `theFailureTextsKeepTheWordAsItIs`, `theAlertActionSaysOK` and `theCatalogStillOffersEnglishOnly`. |
| C7 | The now-playing part. While the car's player plays, the system's Now Playing holds the chapter, the book, the duration, the elapsed time and the rate 1. Pause stops the player and keeps the chapter with the rate 0. Play plays it again from 0. At the end, at a failure and at a pause the app did not ask for, the chapter goes off. Play, pause and toggle are enabled and every other command is disabled. A player with the part off publishes nothing and enables no command. | T2 | unit (`PlayerCoreTests`) on the simulator, at volume 0. The tests read the information back from the system and read the state of each command. They drive the commands through the entry points that their handlers call. The tests are in the suite `MinimalPlayerTests`, which runs one test at a time. They are `withThePartOnPlayPauseAndToggleAreEnabledAndEveryOtherCommandIsDisabled`, `aPlayerWithThePartOffPublishesNothingAndChangesNoCommand`, `whenThePlayerIsGoneTheInfoIsOffAndTheCommandsAreAsBefore` and `whileItPlaysTheInfoHoldsTheChapterTheBookTheDurationTheTimeAndTheRate1`. They are also `pauseStopsThePlayerAndKeepsTheChapterAtItsTimeWithTheRate0`, `playAfterAPausePlaysTheChapterAgainFromZero`, `toggleWhileItPlaysPausesAndOtherwisePlaysAgain` and `beforeAnyChapterPlayAndToggleDoNothing`. They are also `theEndOfTheChapterTakesItOffAndPlayPlaysItAgain`, `aFailureWhileItPlaysTakesTheChapterOff`, `aFailureOfThePlayCommandTakesThePausedChapterOffAndPlayTriesAgain`, `aPauseThePlayerDidNotAskForTakesTheChapterOffAndPlayPlaysItAgain`, `stopTakesTheChapterOff` and `aNewPlayKeepsTheChapterThatPlayedAtTheRate0UntilTheNewOnePlays`. The 20 commands that the SDK declares on `MPRemoteCommandCenter` are checked. Each test makes its player with the part on and lets it go at the end. Then it checks that the information is empty and that each command has its state from before the test. In `CarPlayUITests`, `aTapHandsTheTitlesOfTheChapterAndOfTheBookToNowPlaying` taps "Sound check" with the part on. The information then holds "Rising scale" and "Sound check" |
| C8 | The documents follow. "Your own keys" of the README has the item about another bundle id. The example file and the spec of E-01 name `Clam App Store CarPlay`. The specs of E-01 and E-04 have their lines in "History". The OVERVIEW shows `CarPlayUI` and the app target as they are. | T1, T2 | QA reads them against "Documents that follow" and runs `make lint`. (T1: the README item is the last item of "Your own keys", and `wc -l README.md` printed 150. The example file, K4 and the table of "Secrets and signing material" of the spec of E-01 name `Clam App Store CarPlay`. The specs of E-01 and E-04 have a line in "History", and the spec of E-04 has the sixth item of R5. The OVERVIEW has the module `CarPlayUI`, the car scene, the entitlements file and the name of the profile. `CHANGELOG.md` has one line. T2 adds what it changes.) (T2: the OVERVIEW has the audio background mode of the app target, the now-playing part of `PlayerCore`, and the car's player with the part on. `CHANGELOG.md` has one line for #96. This spec has the paragraph after the steps of C10 and its line in "History".) |
| C9 | In CarPlay Simulator, with a TestFlight build, Clam shows the list and plays. It opens Now Playing and answers play and pause, also with the phone locked. | T2 | by hand on the device, kyukhin and the dispatcher, steps below. The steps have the additions of #96. The record is the section "Check by kyukhin on device" of `docs/qa/0096.md` |
| C10 | In kyukhin's car, with the phone locked, the same. | T2 | by hand in the car, kyukhin, steps below. The steps have the additions of #96. The record is the section "Check by kyukhin on device" of `docs/qa/0096.md` |
| C11 | ADR-0007 holds R1 to R8 as the QA report of T2 records them, and names nothing of the car beyond wired or wireless CarPlay | T3 | QA reads the ADR against the QA report; kyukhin accepts it |
| C12 | `.github/workflows/ci.yml` has the job `check` only. The spec of E-01 and the OVERVIEW say so. ADR-0001 says that the code no longer has to build with Xcode 26.6 | T4, T5 | QA reads the files. The workflow is valid against GitHub's schema, as in E-01's C9. The job `check` runs on the pull request. T4 proved its part on 2026-12-08 (#98). `check-jsonschema` printed `ok -- validation done`. The YAML has the one job `check`. The diff of the workflow removes the job `compat` and its comment and replaces the header comment |

C9, by hand, after CP1 to CP3, in a build of the working tree of T2 that the
dispatcher delivers on kyukhin's word (E-01, "Getting a build into
TestFlight"):

1. The dispatcher, after the delivery, reads the archive the delivery left
   in `~/Library/Developer/Xcode/Archives/`: `codesign -d --entitlements -`
   on the app in it shows `com.apple.developer.carplay-audio`, and
   `security cms -D -i` on its `embedded.mobileprovision` shows the same key
   and the name `Clam App Store CarPlay`.
2. On the iPhone: install the build from TestFlight. Do not open Clam on the
   phone.
3. Connect the iPhone to the Mac with a cable; allow the Mac if the phone
   asks. Xcode → Device Hub → the iPhone → Device → CarPlay Simulator. If the
   item is not there, open CarPlay Simulator from "Additional Tools for
   Xcode 27". Expected: Clam on the home screen of the window.
4. Tap Clam. Expected: the list "Books" with "Sound check" and "Twelve
   hours".
5. Tap "Sound check". Expected: within 2 seconds the rising scale of E-02
   sounds, from the Mac or from the phone, as CarPlay Simulator sends it;
   Now Playing opens with "Rising scale", "Sound check", the duration 0:30 and
   a running time.
6. Pause. Expected: silence, and the time stops. Play. Expected: the scale
   again from 0:00.
7. Lock the iPhone while it sounds. Expected: the sound goes on, and pause
   and play still work.
8. Open another app on the home screen of the window while it sounds, then
   come back to Clam. Expected: the sound goes on.
9. Back to the list; tap "Twelve hours". Expected: Now Playing shows "Twelve
   hours in one file" and the duration 12:00:00.
10. Back to the list; tap "Sound check" and let it play to its end.
    Expected: silence after 30 seconds. Tell the dispatcher what Now Playing
    shows then (B6).
11. Tap "Sound check" and pull the cable out while it sounds. Expected: the
    sound stops and does not go on from the phone's speaker.

C10, by hand, in the car, parked, with the same build and the phone locked
in a pocket the whole time:

1. Connect the phone to the car as usual, by cable or wirelessly. Expected:
   Clam on the car's home screen.
2. Steps 4 to 6 of C9 on the car's screen. Expected: as there, through the
   car's speakers.
3. While it sounds, press the play and pause button of the steering wheel,
   if the car has one, then its next and previous buttons. Tell the
   dispatcher what each did; the next and previous buttons are expected to
   do nothing.
4. While it sounds, open the car's map. Expected: the sound goes on.
5. Disconnect the phone while it sounds. Expected: the sound stops and does
   not go on from the phone's speaker.

Expected in both: no permission prompt on the phone and no text "did not
load" or "did not play". If one appears, kyukhin tells the dispatcher the
word after the colon. kyukhin also tells: wired or wireless CarPlay, the iOS
version of the phone (Settings → General → About), whether Device Hub asked
for Developer Mode, and the name of the capability of CP1. Nothing else
about the car goes into the repository.

A failed step 3 of C9, as kyukhin decided on 2026-12-09. Step 3 can fail in
two ways. Clam is not on the home screen of CarPlay Simulator. It is not
there also after a reinstall: deleted on the iPhone and installed again from
TestFlight, with the window of CarPlay Simulator open. Or CarPlay Simulator
does not open for the iPhone. Either of the two is a result for R1 (B1, B2)
and not a defect of T2. Steps 4 to 11 of C9 are then not done. In that case,
C10 covers them. Clam is closed in the app switcher before the phone
connects to the car. Steps 9 and 10 of C9 are done on the car's screen after
step 2 of C10. If C10 then shows what it expects, T2 is committed and
ADR-0007 records under R1 that CarPlay Simulator did not show Clam. If the
car does not show Clam either, T2 fails. Any other step that does not show
what it expects fails T2.

## Open questions

None open. The five questions of the draft are closed by kyukhin's answers
of 2026-12-02 ("Decisions"), each with the option the spec was written for.
They keep their numbers, which the text above cites.

1. **Which CarPlay entitlement did Apple grant?** "CarPlay Audio App" for the
   CarPlay framework, the key `com.apple.developer.carplay-audio`, confirmed
   from Apple's e-mail: "The entitlement for CarPlay Audio App (CarPlay
   framework) has been assigned to your account, and you can now configure
   this capability for eligible apps." Not the case: another CarPlay type,
   or the older audio entitlement of the MediaPlayer framework
   (`com.apple.developer.playable-content`), with which the scene of the
   CarPlay framework does not connect (B3). CP1 and CP2 still read the name
   of the capability and the key in the profile for ADR-0007.
2. **What does the car's Now Playing show?** (a): the chapter, the book, the
   time, and play and pause that work, from a small now-playing part in
   `PlayerCore` that is on for the car's player only and that E-08 replaces.
   Not taken: (b) the sound with nothing published, the screen recorded as
   the system shows it; (c) no sound, the list and an empty Now Playing as a
   stand-in. kyukhin's wish for skins on the phone and on the car, said with
   this answer, is in "Decisions" and is no part of this probe.
3. **Does the probe get the audio background mode?** Yes, from T2. E-02's
   screen still stops its own sound when the phone leaves it, so its
   behavior does not change; the sentence of the draft of E-02, "The app gets
   no background mode before E-08", had to name E-09 instead, and the
   approved spec of E-02 does ("Decisions"). Not taken: no background mode,
   as the draft of E-02 said, with the probe recording
   whether the sound plays with the phone locked.
4. **Is Xcode 26 still needed (#40), and is the Xcode 26.6 build kept?** "Not
   needed": #40 is closed, ADR-0007 ends the rule of ADR-0001, "Toolchain",
   that the code also builds with Xcode 26.6, T4 removes the job `compat`,
   and the Mac may move to macOS 27, which E-01, K1, forbids until E-09 is
   done. Not taken: (b) #40 closed and `compat` kept as a free second line;
   (c) Xcode 26 installed from the `.xip`, and the probe also trying the
   CarPlay window of its iOS Simulator.
5. **Is the car scene a stub of stage 1, like the screens of E-01 and E-02?**
   Yes: no page of the designer, English texts until E-06, in no build for
   App Review or the App Store. Not taken: (b) a stub for the look with the
   six texts in Russian and Greek now, which pulls a part of E-06 forward;
   (c) no stub, with the designer drawing the two car screens first.

## History
- 2026-12-02: first draft, for the scope of kyukhin's words of 2026-12-02
  ("Can we make a test CarPlay app right away?", "let's go"). It replaces the
  scope of the epic written before Apple's grant: the Simulator of Xcode 26
  without the grant, a real car without the entitlement.
- 2026-12-02: approved by kyukhin: "I am OK with the doc", read by the
  dispatcher as the approval of this spec, after kyukhin answered its five
  open questions. The answers, translated: (1) the type is confirmed from
  Apple's e-mail, "The entitlement for CarPlay Audio App (CarPlay framework)
  has been assigned to your account, and you can now configure this
  capability for eligible apps."; (2) the car's Now Playing, option (a), the
  chapter, the book, the time, and play and pause that work; (3) the audio
  background mode for the probe: yes; (4) Xcode 26: "not needed", option
  (a); (5) the car scene is a stub of stage 1: yes. With answer 2 kyukhin
  said: "I want something like Winamp skins, both on the phone and on
  CarPlay. There is an ordinary player, and to the left of it a playlist
  with the books and the chapters in them, or something like that." It is
  recorded in "Decisions" as a wish for the designer and the spec of E-05
  (#10), with what the car can take of a skin, checked against Apple's
  documentation on 2026-12-02; it is no requirement of this probe, which
  stays a stub. The spec of E-02 is still a draft: the epic is cut into
  tickets only when it is approved too. "Open questions" holds the five as
  closed, the places that cited them name them as decided, and the
  conditions on questions 2 to 5 are gone from "Design" and the test plan.
- 2026-12-02: the spec of E-02 is approved by kyukhin, with ADR-0003 and
  ADR-0004, so the condition for cutting this epic into tickets is met.
  "Read first", "Decisions" and the test plan say so; the decision about
  the test sound says "the spec of E-02" where it said "the draft of E-02",
  and question 3 says that the approved spec of E-02 names E-09 for the
  audio background mode. The approval of E-02 changed neither its fake
  source nor its minimal player (spec E-02, "History"), so this spec stays
  `approved`.
- 2026-12-08: kyukhin decided: "The whole compat." T4 removes the job
  `compat` first and does not wait for ADR-0007. T5 is new. It takes from T4
  the documents that depend on the end of the Xcode 26.6 rule, and it comes
  after ADR-0007. "Decisions", the item `compat` of "Checks", "Documents
  that follow" and the test plan say so. In the test plan the list of the
  tickets, the rows with more than one ticket and C12 changed. ADR-0007
  still ends the rule of ADR-0001. Nothing changes on the phone or on the
  car screen, and the status stays `approved`. kyukhin approved this change
  on 2026-12-08, translated: "1 yes" to removing the whole job `compat` now
  (comment on #14). The header names the issues of the tickets.
- 2026-12-08: T4 (#98) implemented. The job `compat` is removed from
  `.github/workflows/ci.yml`. The sentences of the spec of E-01 and of the
  OVERVIEW that said the job exists or counted two jobs now say one job. The
  cell "Proved by" of C12 names the proof of T4. T5 (#127) still has the
  documents that depend on the end of the Xcode 26.6 rule. The status stays
  `approved`.
- 2026-12-08: T1 (#95) implemented. The module `CarPlayUI`, the delegate of the
  car scene, the car's player, the entitlements file and the six texts exist.
  The cells "Proved by" of C1 to C6 name the tests and the checks, and C8 has
  the part of T1. The text of those rows changed in form: long sentences are
  split and the semicolons are gone. C1 also says that `CODE_SIGN_ENTITLEMENTS`
  is empty for `ClamUITests`, as the ticket does. The status stays `approved`.
- 2026-12-09: a decision after the cut into tickets (#92). What a failed
  step 3 of C9 means for T2 and T3, as kyukhin decided on 2026-12-09. The
  paragraph after the steps of C10 says it. Its sentences are shorter than in
  #96, with the same meaning. The status stays `approved`.
- 2026-12-09: T2 (#96), in the working tree. The now-playing part of
  `PlayerCore` and the audio background mode exist. The cells "Proved by" of
  C7, C9 and C10, and the parts of T2 in C2 and C8, name the tests and the
  checks. The criteria of C7, C9 and C10 changed in form only: their
  sentences are shorter. "The now-playing part of `PlayerCore`" has one item
  more, a small detail. A new play keeps the chapter that played at the rate
  0 until the new chapter plays. `stop()` takes the chapter off. The status
  stays `approved`.
