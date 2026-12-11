# ADR-0007: The car screen works with Apple's grant on Xcode 27, and the code no longer has to build with Xcode 26.6

Status: accepted (2026-12-11)
Needs the kyukhin gate: yes (ends a rule of the row "Toolchain" of ADR-0001, which chooses the stack)

## Context

- The row "Toolchain" of ADR-0001 says: "Until the ADR of E-09 says
  otherwise, the code also builds with Xcode 26.6".
- That rule kept the CarPlay window of the Simulator of Xcode 26, for a car
  screen without Apple's grant (A4). ADR-0001 also left A5 and A6 to E-09.
- Apple assigned the entitlement on 2026-12-01 (#39). So the probe of E-09
  used the real entitlement, from an internal TestFlight build. It ran in the
  CarPlay Simulator of Xcode 27 and in kyukhin's car.
- The results outlive the epic, so they are an ADR (spec E-09, "Decisions").
  E-19, the car screen of the product, and the toolchain rest on them.
- The repository is public. So this ADR names the car only as wired or
  wireless CarPlay.

### What the probe found

R1 to R8, B1 to B6, C9, C10, CP1 and CP2 are names of the spec of E-09. The
source of each observation is `docs/qa/0096.md`: its section "Check by kyukhin
on device" and its last line, "For R3 of ADR-0007". Its part "Device check"
has what each step expects. kyukhin did C9 on 2026-12-09. The answers about
C10, in the car, are of 2026-12-10 and 2026-12-11. kyukhin's words are in
English translation. "Not observed" marks what the report does not record.

- **R1 (C9, B1): CarPlay Simulator shows Clam from a TestFlight build.**
  - The build was 202612091417, with the profile `Clam App Store CarPlay`.
  - Clam showed at the first try, with no reinstall. The list "Books" had
    "Sound check" and "Twelve hours". The window showed the phone and the
    mode `Standard`.
  - kyukhin answered "yes" to steps 5 to 9 and 11. These are the sound with
    Now Playing, pause and play, the locked phone, another app in the window,
    "Twelve hours" and the pulled cable.
  - Play after a pause started the scale from zero, as the spec expects.
  - Device Hub did not ask for Developer Mode. kyukhin thinks that the mode
    is on already in the phone.
  - Not observed: the icon. The report says that Clam showed, and it does not
    name the icon.
  - Not observed: B2. The report does not say which of the two ways of step 3
    opened the window. It does not say whether the iPhone ever ran a build
    from Xcode.
  - Not observed: a permission prompt or a text "did not load" or "did not
    play". kyukhin did not say. Steps 5 to 9 and 11 got "yes". Steps 3, 4 and
    10 have notes.
- **R2 (C10): the car shows the same, with the phone locked.**
  - "In the real car, everything is the same" as in CarPlay Simulator.
  - CarPlay is wireless, and the phone has iOS 27.2.1.
  - On the steering wheel, play and pause worked. Next and previous did
    nothing. kyukhin first wrote that they switched, and then corrected that.
    kyukhin's reason is that each book has one track. The probe also disables
    both commands (spec E-09, C7).
  - With the map of the car open, the sound went on. At the disconnect, the
    sound stopped.
  - Not observed: a car with wired CarPlay.
  - Not observed: a prompt or a failure text, as in R1.
- **R3 (CP1, CP2, B3): the entitlement.**
  - The App ID page names the capability "CarPlay Audio App (CarPlay
    framework)".
  - The profile `Clam App Store CarPlay` held the key
    `com.apple.developer.carplay-audio` at the first try. So the case of B3
    did not occur.
  - The archive of the delivery holds the key in the app and in its profile
    (C9, step 1).
  - Apple's documentation, read on 2026-12-11 ("Sources"), allows an audio
    app these templates: Now Playing, search, tab bar, list, grid, voice
    control, action sheet and alert.
  - It allows a root template and four pushed templates: an audio app "can
    push four additional templates onto the stack".
  - "CarPlay audio apps also run on Apple HomeView without any
    modifications". The probe did not try HomeView.
  - "In iOS 26.3 and later, you can't combine this entitlement with other
    CarPlay entitlements".
- **R4: the assumptions of ADR-0001.**
  - A4: closed without a test. The grant came, and Xcode 26 is not kept
    (question 4 of the spec).
  - A5: stands, without a direct test. No XCUITest drove the car screen:
    `UITests/` did not change (`docs/qa/0095.md`, `docs/qa/0096.md`). The UI
    tests run on a simulator, and the iOS Simulator of Xcode 27 has no
    CarPlay (V4). The probe tested the car screen with unit tests of
    `CarPlayUI` and by hand.
  - A6: true (C9, C10). This answers B4. The app has the SwiftUI life cycle
    and declares the car scene in its Info.plist. CarPlay Simulator and the
    car show that scene.
- **R5 (C9, C10, B5): the sound goes on.**
  - With the phone locked: in CarPlay Simulator, where pause and play still
    worked (C9, step 7), and in the car, for all steps.
  - When another app fills the screen: in CarPlay Simulator (C9, step 8), and
    with the map of the car open (C10, step 4).
  - Not observed: whether Clam was open on the phone before the checks. The
    report has no line for step 2 of C9 or for the app switcher of C10. So
    the case "phone scene never opened" of B5 has no proof of its own.
  - Not observed: what the car's own Now Playing shows while another app
    fills the screen.
- **R6 (B6): not observed.**
  - kyukhin wrote: "the clip plays 30 seconds, then everything stops".
  - kyukhin wrote later: "the clip ends, and then there is nothing more. A
    new one does not start".
  - So the sound ends, and no other chapter starts. Both answers are about
    the sound. Neither says what the screen of Now Playing shows after the
    end.
- **R7 and R8** are in "Decision".

## Options

The three options of question 4 of the spec of E-09:

| Option | Pros | Cons |
|---|---|---|
| (a) The Xcode 26.6 rule ends, and the job `compat` goes | The reason of the rule is gone: the car screen shows with Xcode 27 and Apple's grant (R1, R2). One toolchain. The Mac may move to macOS 27, which does not support Xcode 26 (ADR-0001, V10) | No command shows that the code builds with an older Xcode. The project gives up the CarPlay window of the iOS Simulator. A car screen needs an iPhone on a cable, or a car |
| (b) #40 closed, and `compat` kept as a free second line | It costs no money (ADR-0001, V11). It shows on each pull request whether the code still builds with Xcode 26.6 | It holds the code to a rule that has no use after the grant. The dispatcher names each red run to kyukhin (spec E-01). On 2026-12-07 GitHub found no runner for the job on pull request #126 |
| (c) Xcode 26 installed from the `.xip`, and the probe also tries the CarPlay window of its Simulator | It answers A4 with a test. It shows a car screen without the iPhone, if that window shows the app | A4 asks about a car screen without the grant, and the grant came. The Mac stays on macOS 26. kyukhin installs a second Xcode by hand and keeps it (#40) |

## Decision

**Option (a), with R8.** kyukhin took option (a) on 2026-12-02: Xcode 26 and
the build with Xcode 26.6 are "not needed" (spec E-09, question 4, and #40).
The probe gives the reason: the car screen shows with Xcode 27 and Apple's
grant (R1, R2). kyukhin decides on this ADR as a whole.

- **R7 (question 4).** The rule of the row "Toolchain" of ADR-0001 ends: the
  code no longer has to build with Xcode 26.6. Xcode 27.x is the only
  toolchain, and the Mac may move to macOS 27.
- **The minimum iOS stays 26.0** (ADR-0001, row "Minimum iOS"). Its first two
  reasons stand. Its third reason, the CarPlay window of Xcode 26, ends with
  the rule.
- **The job `compat`** is gone already. T4 (#98) removed it on 2026-12-08,
  before the probe. That was kyukhin's decision of that day: "The whole
  compat."
- **R8, what E-19 takes from the probe:**
  - The way to a car screen works as ADR-0001 and ADR-0002 set it. On Apple's
    side, its parts are the capability and a profile made by hand. In the
    repository, they are the entitlements file, the scene of the Info.plist,
    the delegate in the app target and the audio background mode.
  - `CarPlayUI` exists, and its tests run without a car.
  - Play and pause of the car screen and of the steering wheel reach
    `PlayerCore` as remote commands (C9, step 6, and C10, step 3).
  - The now-playing part of `PlayerCore` is for the probe only. E-08 replaces
    it.
- **R8, how E-19 tries a change on a car screen.** Each try is an internal
  TestFlight build, until a spec adds signing for a build over a cable.
  CarPlay Simulator shows such a build (R1), so a try does not need the car.
  The spec of E-19 says which of its checks need the car.

## Consequences

Easier:
- One Xcode on the Mac and on GitHub, and no second build to keep green.
- E-19 starts from a car scene that works, and it sees a change at the desk.

Harder, and what we risk:
- A car screen shows only with the iPhone on a cable to the Mac, or in a car.
  No check on the Mac or on GitHub shows it (A5).
- Each try on a car screen is a TestFlight delivery, and each delivery needs
  kyukhin's word.
- No command shows that the code builds with an older Xcode. A need for that
  is a new ADR.
- Each item "Not observed" above stays open, R6 first. The first device check
  of E-08 or of E-19 that can answer an item records it.

What appears:
- **T5 (#127)** applies this ADR to the documents, after kyukhin accepts it.
  The ticket names the places of the other documents. In ADR-0001 it adds a
  line to "History" and changes only these places:
  - The row "Toolchain" says that the code no longer has to build with Xcode
    26.6.
  - The row "Minimum iOS" loses its third reason.
  - A4, A5 and A6 get their answers of R4.
  - Two items of "Consequences" say how things are now: the car screen
    without the entitlement, and kyukhin's Mac.
  - The line of "What appears" about E-09 names this ADR.
- **The PRD,** outside the tickets of E-09. The CPO corrected §11 (S7), §12
  (the CarPlay risk) and Q1 on 2026-12-11 (#132). This ADR asks for no other
  change of the PRD.
- **E-15** removes the probe and the entitlement from the first build for App
  Review, or makes sure that they are gone.
- **E-19** starts from R8.

## Sources

Apple, developer.apple.com/documentation, read on 2026-12-11:
- "CarPlay Audio App": `bundleresources/entitlements/com.apple.developer.carplay-audio`
- "Audio": `carplay/audio`
- "Building your app's initial CarPlay interface": `carplay/building-your-apps-initial-carplay-interface`

## History
- 2026-12-11: proposed.
- 2026-12-11 (kyukhin, translated): "ok", to the digest of the ADR. Status: accepted.
