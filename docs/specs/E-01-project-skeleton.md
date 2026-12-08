# E-01: Stack and project skeleton

> Status: implemented (approved by kyukhin 2026-11-27) · Milestone: v0.1.0 · Epic: #6 · Tickets: #52 (T1), #53 (T2), #54 (T3), #73 (T10), #55 (T4), #56 (T5), #75 (T6), #57 (T7), #58 (T8), #84 (T11), #59 (T9) · Updated: 2026-12-08

Read first: `docs/architecture/OVERVIEW.md`; ADR-0001 (stack), ADR-0002
(modules) and ADR-0005 (the review of every pull request), all accepted on
2026-11-27; `docs/specs/E-03-automated-code-review.md`, the epic that goes
first in stage 1 of `v0.1.0`, "Skeleton". E-03 creates the `Makefile`, the
check tool, `.gitignore` and the workflow, and this epic adds to them. The
split is in the E-03 spec, "What moves from E-01 to E-03". Where this spec
says "from E-03", that spec owns the text.

## Why

After E-03 the repository has its first checks, and still nothing of the app
can be built, tested or installed. Every later epic needs a project that
builds, a place for each module, checks that hold the boundaries, and a way
onto kyukhin's phone. E-01 covers no MVP item. It prepares:

- PRD §9: Clam is installed through TestFlight from the start.
- PRD §3: a public repository; no third-party code that sends data anywhere.
- Invariant 4 in CLAUDE.md: secrets never get into git.
- PRD §11: Clam builds from a clean clone.
- Stage 1 of `v0.1.0`, "Skeleton", in the description of the milestone on
  GitHub, "Done when": kyukhin installs a build from TestFlight, every check
  passes on a clean clone on kyukhin's Mac, and a PR gets the free checks on
  GitHub.

## Behavior

### On the phone

kyukhin installs Clam from the TestFlight app. The icon is a placeholder. The
app has one screen in the plain system look, three lines of text and no
controls:

```
Clam
Version 0.1.0
Build 202612011530
```

The build number equals the one TestFlight shows for the installed build.

The screen has one state. The app loads nothing, stores nothing and opens no
network connection, so there is no empty, loading, error or offline state. It
asks for no permission. On a phone set to Russian or Greek the texts are
English until E-06.

### On the Mac and on GitHub

"Was" is the repository after E-03.

| | Was | Now |
|---|---|---|
| Checking a change | `make check` runs the four checks of E-03 and the tests of the check tool | On kyukhin's Mac `make check` runs every check: those of E-03, the formatting, the boundaries, the dependencies, the build, the tests and the Release archive. `make clean-check` runs the same on a clean copy of the repository. These two decide whether a task is done |
| A pull request into `master` | One job, `check`, with the checks of E-03. Also the review of ADR-0005 | GitHub starts one job by itself: `check` (Xcode 27). It runs the grown `make check`. It is a second, independent line, as the review is. kyukhin sees its result on the pull request page and in the line "GitHub check" of the report after a task. It does not block the merge. The job `compat` (Xcode 26.6) is gone (spec E-09, "Decisions", 2026-12-08) |
| A build on the phone | Not possible | `make testflight`, run on the Mac on kyukhin's word, puts a build of the tree it is run in into TestFlight |
| The repository | Documents, the kit and, from E-03, a Makefile, a check tool, one workflow and the settings of the review bot | Also an Xcode project, one Swift package, `Config/` and the scripts behind `make` |

If the GitHub job is unavailable, slow or removed, no work stops: the checks
on the Mac decide.

### Getting a build into TestFlight

A build is made from the tree the command is run in: the newest `master` for
everyday use, or the tree of a task that waits for kyukhin's check on the phone
before its commit.

1. kyukhin tells the dispatcher to ship a build, and of what.
2. The dispatcher runs `make testflight` in that tree. This uploads nothing. It
   prints what would be shipped (the branch, the commit, the files changed on
   top of it), a snapshot id of these files, and whether the Mac is ready for
   a delivery.
3. The dispatcher runs `make testflight CONFIRM=<the id>`. The agent session
   asks kyukhin for permission before this command, every time (K8). kyukhin
   allows the one run.
4. The command makes a clean copy of the tree, runs every check on it, then
   archives, signs and uploads. It prints the build number.
5. When Apple has processed the upload, the build appears in the TestFlight app
   on the phone.

Nothing is uploaded by a merge, on a schedule or from GitHub. Only the
dispatcher runs the command with `CONFIRM`: the developer, QA, the committer
and the architect never do. kyukhin can run both commands in Terminal.

If a step fails, the command stops and names the step. The upload is the last
step, so a failure before it sends nothing to Apple. If a file changed after
step 2, step 3 refuses.

If macOS asks whether `codesign` may use the distribution key, kyukhin allows
it.

### What kyukhin does by hand, once

Nobody else can do K1 to K5, K7 and K8. K6 is done, and so is the first part
of K1. Whether the others are done is the state of their issues on GitHub,
assigned to kyukhin: #40 (K1; open for its second part), #41 (K2 to K5 and
K7) and #42 (K8).

- **K1. The Mac.** Two parts.
  1. macOS 26.6 or a later 26.x, and Xcode 27.x as the Xcode that
     `xcode-select` points to, before the first task of this epic. Done: on
     2026-11-29 the Mac runs macOS 26.7.3, and Xcode 27.2 is
     `/Applications/Xcode.app` and is selected.
  2. An Xcode 26.x next to it, as `/Applications/Xcode-26.app`, before E-09
     (#14), whose probe needs its Simulator. No task of this epic needs it.
     Not done: since 2026-11-29 the Mac has no Xcode 26. The copy has to be
     the `.xip` from developer.apple.com: it carries no App Store receipt, so
     the App Store does not update it. Renaming a copy that the App Store
     installed does not protect it: on 2026-11-29 the App Store updated the
     renamed copy in place, from 26.4 to 27.2 (#40).

  Do not move to macOS 27 before E-09 is done: Xcode 26, the only Xcode with
  the CarPlay window in its Simulator, is not supported there (ADR-0001).
- **K2. The App ID.** developer.apple.com → Certificates, Identifiers &
  Profiles → Identifiers → new App ID, explicit, bundle id `com.kyukhin.clam`,
  no capabilities.
- **K3. The app record.** App Store Connect → Apps → New App: iOS, name
  `Clam`, primary language English (U.S.), the bundle id of K2, SKU `clam-ios`.
  If the name is taken, use `Clam Audiobook Player`; the store name is decided
  in E-15.
- **K4. The certificate and the profile.** Xcode → Settings → Accounts →
  Manage Certificates: if the list has no "Apple Distribution" certificate,
  create one. It stays in the login keychain and is not exported to a file. On
  developer.apple.com → Profiles create a profile of the type "App Store
  Connect" for the App ID, named `Clam App Store`, download it and open it:
  Xcode installs it. The first delivery keeps this name. Since E-09 the profile
  of the project is `Clam App Store CarPlay` (CP2 of the spec of E-09). The
  certificate and the profile expire after one year. To renew the certificate,
  do this step again. To renew the profile, make the profile
  `Clam App Store CarPlay` with the CarPlay audio entitlement, as CP2 says.
  CP3 then names it.
- **K5. The API key and the local settings.** App Store Connect → Users and
  Access → Integrations → App Store Connect API → a team key with the access
  Developer. Download the `.p8` file (possible only once) and move it to
  `~/.appstoreconnect/private_keys/AuthKey_<key id>.p8`; make the file readable
  by kyukhin only (`chmod 600`, the folder `chmod 700`). If that folder already
  holds a team key with the access Developer or higher, made for another app,
  it serves as well: a team key is not bound to one app. Then copy
  `Config/Local.xcconfig.example` to `Config/Local.xcconfig` and fill in the
  team id, the profile name of K4, the key id and the issuer id.
- **K6. GitHub.** Done on 2026-11-27; nothing is left to do. On kyukhin's
  "yes. everything as in LibreDict" the dispatcher copied the settings of
  `kyukhin/dict-app` to `kyukhin/clam`. In force:
  - a ruleset `master`: no deletion, no force-push, a pull request required,
    merges by rebase only, no required check;
  - secret scanning and push protection on; Dependabot alerts and security
    updates on;
  - Actions: all actions allowed; the default workflow token is read-only;
    the first run of a first-time contributor waits for kyukhin's approval;
  - there are no Actions secrets, variables or environments, and none is
    created. This rule is this spec's.

  The table of the settings as they are is in the E-03 spec, "GitHub
  settings", and E-03 reads them back (C8 there). This epic changes none.
- **K7. TestFlight.** App Store Connect → the app → TestFlight → an internal
  group with kyukhin in it and automatic distribution on. Install the
  TestFlight app on the iPhone.
- **K8. The agent session.** kyukhin adds the rule `Bash(*CONFIRM=*)` to
  `permissions.ask` in `.claude/settings.local.json` in the repository folder;
  git ignores that file (`.gitignore`, from E-03). From then on the session
  asks before every command that carries a confirmation, whatever else is
  allowed, an "always allow" for `make` included. An agent does not edit its
  own permissions: this edit is kyukhin's.

After K4 and K5 the private key of the certificate is only in the login
keychain, and the `.p8` is only in `~/.appstoreconnect/private_keys/`. Both
are on kyukhin's Mac and outside the repository folder. GitHub holds none of
them.

### Decisions

- 2026-11-27 (kyukhin): the phone is an iPhone. The MVP is built for iOS only.
  There is a paid Apple Developer account (PRD §2).
- 2026-11-27 (kyukhin): Clam is installed through TestFlight from the start
  (PRD §9).
- 2026-11-27 (kyukhin): the license is MIT (PRD Q8). PRD §3 on top of that:
  the whole app lives in the public repository, and anyone can build it with
  their own keys.
- 2026-11-27 (ADR-0001, accepted): native Swift, Xcode 27, minimum iOS 26.0,
  SwiftPM only, `swift format`, checks on kyukhin's Mac with a free GitHub
  runner as a second line, delivery from the Mac, manual signing of release
  builds.
- 2026-11-27 (ADR-0002, accepted): the layout of modules and the boundary
  check.
- 2026-11-30 (ADR-0006, accepted; kyukhin: "Option A fits"): only the test
  target of a skin may use that skin. `boundaries` holds this exception of
  rule 2 and the one of rule 1 as data of one kind. The details of the cut of
  T6 on that day are the architect's and stand in "Checks", "What
  `boundaries` holds": where the layer table lies, what a test target and the
  UI tests may import, which entries of the column "Frameworks" are held, and
  the mark for a module made for tests.
- 2026-11-27 (architect): the one screen and its three lines; version `0.1.0`
  until a later spec changes it; the build number is the UTC time of the build,
  `yyyyMMddHHmm`.
- 2026-11-27 (architect): iPhone only, portrait only; E-05 can change the
  orientation.
- 2026-11-27 (architect): the placeholder icon is our own drawing, not derived
  from Winamp or from anybody's artwork; E-05 replaces it.
- 2026-11-27 (architect): builds are made and uploaded with Apple's tools only
  (`xcodebuild`); no fastlane.
- 2026-11-27 (architect): `ITSAppUsesNonExemptEncryption` is `NO`. This is true
  for the skeleton, which contains no encryption. The answer is decided again
  when TDLib arrives (the ADR before E-10).
- 2026-11-27 (kyukhin), open question 1: "do it as in my LibreDict". LibreDict
  uses `com.kyukhin.DictApp`, so the bundle id is `com.kyukhin.Clam`. Replaced
  on 2026-11-30 as to the capital letter: see the last entry of this list.
- 2026-11-27 (kyukhin), open question 2: "locally; we do not spend money on
  Actions, and for free they would become a common place". The dispatcher
  read this as: builds and checks run on kyukhin's Mac, and nothing runs on
  GitHub Actions. That reading is replaced by kyukhin's next answer.
- 2026-11-27 (kyukhin), open question 2: "ok, let's add these checks. But the
  main testing will apparently have to be run locally." Said in answer to the
  dispatcher's recommendation: keep the free pull-request checks that need no
  secrets on GitHub's runners, make them not required for merging, and keep
  every TestFlight build and all signing material on kyukhin's Mac. "Not
  required for merging" comes from that recommendation, which kyukhin
  answered "ok" to; it is not in kyukhin's own words.
- 2026-11-27, open question 3: not answered; accepted by default: a build goes
  to TestFlight only on request.
- 2026-11-27 (kyukhin), open question 4: the phone is "a 16, it seems, with a
  fresh OS". The minimum iOS 26.0 of ADR-0001 stands.
- 2026-11-27 (architect): the checks on the Mac are the main line. `make check`
  is the developer's command; `make clean-check` is the command of QA and of
  the committer's final check. What a clean copy is, see "Design".
- 2026-11-27 (architect): GitHub Actions runs checks only. It never signs,
  uploads or publishes, and no workflow gets a secret or a write permission.
  Changing that is a decision of a later spec and a kyukhin gate.
- 2026-11-27 (architect): a red job on GitHub blocks nothing and is not
  ignored. The dispatcher names it to kyukhin when it sees one, in the report
  after a task or before a merge, and kyukhin decides. The dispatcher does not
  wait for a run to finish.
- 2026-11-27 (architect): the `compat` build on Xcode 26.6 is a job of the
  GitHub workflow only. It costs nothing there, and no check on the Mac needs
  a second Xcode. There is no local `compat` command: any `make` target runs
  under another Xcode through `DEVELOPER_DIR`. If the workflow is lost,
  `compat` is lost with it until E-09, whose probe builds with Xcode 26 on the
  Mac anyway. The ADR of E-09 keeps or drops it.
- 2026-11-27 (architect): a delivery ships the tree it is run in, from a clean
  copy, after every check has passed on that copy. It is not limited to
  `master`: a task that needs kyukhin's check on the phone gets it before its
  commit (CLAUDE.md, "When to stop and wait for kyukhin", item 7), so its build
  has to reach TestFlight before the merge. The first draft shipped only
  `master`. See open question 5.
- 2026-11-27 (architect): which tree is shipped and when is kyukhin's word for
  each build. Only the dispatcher runs the confirmed command. Three things
  stand between an agent and an upload: this rule, `CONFIRM` with the snapshot
  id, and the permission question of the agent session, which K8 makes
  unconditional. None of them is a wall: see "What the Mac does not prove".
- 2026-11-27 (architect): the upload signs in with an App Store Connect API
  key kept in `~/.appstoreconnect/private_keys/`, the folder Apple's own
  `altool` searches. The alternative was the Apple ID that Xcode keeps: it
  needs no key file, but its session expires and is renewed only in Xcode's
  settings window, and Apple's forums report command-line uploads failing
  with it.
- 2026-11-27 (architect): builds made in E-01 are marked for internal
  TestFlight testing only, so none of them can reach external testers or the
  App Store. E-15 lifts the mark.
- 2026-11-27 (kyukhin), open question 5: "yes" to the recommended option (a).
  A delivery may ship any tree that passed every check in a clean copy, a task
  that is not committed yet included, each time on kyukhin's word.
- 2026-11-27 (kyukhin), the GitHub settings of K6: "yes. everything as in
  LibreDict". The dispatcher reads "everything as in LibreDict" as the GitHub
  settings of kyukhin's repository `kyukhin/dict-app` and copied them to
  `kyukhin/clam` the same day: a ruleset `master` that forbids deleting the
  branch and force-pushing to it, requires a pull request and allows merges by
  rebase only, with no required check; Dependabot alerts and security updates
  on. The Actions settings were already the same in both repositories and stay
  so: all actions allowed, a read-only workflow token, runs of first-time
  contributors wait for approval. This replaced the "Require linear history"
  rule and the stricter Actions settings that K6 and C9 named; their text is
  aligned (see "History"). The workflow itself still uses only GitHub's own
  actions pinned to a commit.
- 2026-11-27 (kyukhin): "CodeRabbit should be added right away, and the other
  small checks too." (roadmap, E-03). The order of M0 is E-03, E-01, E-04,
  E-02, and this spec was approved with the caveat that a part of the checks
  moves to E-03 (see "History").
- 2026-11-27 (architect): the split follows the E-03 spec, "What moves from
  E-01 to E-03". E-03 creates the `Makefile` with `lint`, `test-tools` and
  `check`, the check tool with `language`, `whitespace`, `tracked-files` and
  `secrets`, `.gitignore`, and the workflow with the job `check`. This epic
  adds the build, the tests, `swift format`, three commands of the tool
  (`boundaries`, `dependencies`, `release-guard`), the clean copy, the
  delivery and the job `compat`. It rewrites nothing that E-03 made.
- 2026-11-27 (ADR-0005, accepted; CLAUDE.md, "Review of a pull request"):
  every pull request is reviewed before the report after a task, and the
  report gives the state of the GitHub jobs in its line "GitHub check", as it
  is when the report is written. This is where the dispatcher names a red
  job.
- 2026-11-27 (architect), details of the seam; none changes what kyukhin sees
  on the phone, runs on the Mac or reads on GitHub:
  - `make lint` keeps the rule of E-03: every step runs even when another
    failed;
  - `swift format` covers every Swift file of the repository, the sources of
    the check tool included;
  - the `whitespace` check of E-03 gets an exception only for a file that
    Xcode writes in its own format (see "Checks");
  - fixtures are stored only for `boundaries` and `dependencies`;
  - the time limits of the two jobs (see "Checks on GitHub");
  - `.coderabbit.yaml` gets no path filter in this epic.
- 2026-11-29 (architect): K1 follows what happened on the Mac. The App Store
  updated the one Xcode of the Mac in place, to 27.2, although the copy had
  been renamed as K1 advised (#40). Nothing that was decided changes: the
  checks and the builds use Xcode 27.x (ADR-0001), the build with Xcode 26.6
  is the job `compat` on GitHub, and no check on the Mac needs a second
  Xcode. The Xcode 26.x on the Mac is for the Simulator of E-09 only; K1
  says where the copy has to come from, and that E-01 does not wait for it.
- 2026-11-29 (architect): details fixed while the epic was cut into tickets,
  each in its place under "Design"; none changes what kyukhin sees on the
  phone, runs on the Mac or reads on GitHub:
  - the commands write their build output under `DerivedData/` of the tree
    they run in and print the version of their Xcode;
  - `swift format` reads the Swift files of the checked set;
  - the snapshot id is the id of the git tree of the clean copy;
    `make clean-check` prints it, and a delivery stops if its copy does not
    have the confirmed id;
  - the version and the build number of a build that is no delivery are set
    in `Config/Base.xcconfig`;
  - what `dependencies` counts as a dependency, a binary target included,
    and how a line of `Config/allowed-dependencies.txt` names one;
  - `release-guard` reads `Config/Local.xcconfig`, which is outside the
    checked set; the four values there are plain `KEY = value` lines;
  - each task adds the exceptions of `whitespace` for the files it creates;
  - the test plan gets the rows C13 and C14 for what "Project settings" and
    "Checks" say and no row proved.
- 2026-11-30 (kyukhin): "I like the lowercase one better." Said about the
  bundle id, while registering the App ID (K2): kyukhin had typed
  `com.kyukhin.clam`, and the dispatcher had answered that the spec and the
  project said `com.kyukhin.Clam` and that the two have to be equal letter
  for letter. The bundle id is `com.kyukhin.clam`. Only the id changes: the
  name of the app, `Clam`, the target, the scheme, the modules and the name
  of the setting `CLAM_BUNDLE_ID` stay. No App ID, profile or build existed
  with the capital letter. Apple's documentation of `CFBundleIdentifier`,
  read on 2026-11-30: bundle ids are case-insensitive, the id in the
  Info.plist must match the one in App Store Connect, and after the first
  upload of a build the id cannot be changed. So the two forms are one id
  for Apple, and the project has the form of the App ID before T9 delivers.
- 2026-12-01 (kyukhin): "37 yes, 38 ok", to two questions; the words are in a
  comment on #6. 38: a ticket of its own, T11, closes the two gaps of the
  `dependencies` check that QA of T5 and the review of its pull request
  found (`docs/qa/0056.md`, N2 and N3; pull request #82), before T8. 37 is
  about a merge and not about this spec.
- 2026-12-01 (architect): how T11 closes them; see "Which manifests
  `dependencies` reads". The check follows every path to a package of the
  repository and reads that manifest too. It refuses every version-specific
  manifest and reads none: which file SwiftPM takes depends on the toolchain
  and on the tools versions inside the files (read with Swift 6.4.2 on
  2026-12-01), so a check that read the chosen one would judge another file
  under another Xcode, and no package of the repository needs such a file.
  It refuses a manifest or a project file that is a symbolic link, and a
  package named by a path whose manifest git would not commit. None of this
  changes what kyukhin sees on the phone, runs on the Mac or reads on
  GitHub.

## Design

### Layout

Created by this epic:

```
Clam.xcodeproj/        the app target Clam and the UI test target
App/                   the app target: entry point, assembly, Info.plist, icon
UITests/               XCUITest
Packages/ClamKit/      Package.swift, Sources/<Module>/, Tests/<Module>Tests/
Config/                Base.xcconfig, Debug.xcconfig, Release.xcconfig,
                       Local.xcconfig.example, allowed-dependencies.txt
scripts/               shell entry points used by make
.swift-format
```

From E-03, and what this epic does to each:

```
Makefile                   gets new targets and steps (see "Commands")
Tools/ClamChecks/          gets three commands (see "Checks")
.github/workflows/ci.yml   has one job, check (see "Checks on GitHub")
.gitignore                 unchanged
.coderabbit.yaml           unchanged
```

- The Xcode project is checked in and kept by hand; no generator is needed to
  build. It stays in the format Xcode 26 reads. Source folders are synchronized
  with the file system: a new source file needs no project edit.
- Of the modules of ADR-0002, E-01 creates two in `Packages/ClamKit`:
  `Localization` (the String Catalog at the path fixed by ADR-0001, English
  only) and `FeatureAbout` (the version model and the one screen; E-14 grows
  it into the About screen). Every other module arrives with its epic.
- `Packages/ClamKit/Package.swift` declares no package dependencies.
- `FeatureAbout` makes its three lines from the info dictionary that the app
  hands in: it reads `CFBundleShortVersionString` and `CFBundleVersion`. A
  built app always has both. When a key is missing, its value is not a string
  or the string is empty, the model does not crash: the line says `unknown` in
  place of the value (`Version unknown`, `Build unknown`), and the word is a
  string of `Localization`. The screen takes the system default for every part
  of its look that this spec does not name: a vertical stack of three `Text`
  views with the default font, color, spacing and alignment.
- `.gitignore` is E-03's and holds every pattern this epic needs: the output
  of Xcode and SwiftPM, archives, signing material, `Config/Local.xcconfig`
  and `.claude/settings.local.json`. A new kind of output gets its pattern in
  the table of E-03 ("The four checks", `tracked-files`), in the tool and in
  `.gitignore`, in one commit.
- `.coderabbit.yaml` is E-03's, which leaves the filter for generated and
  binary files to the epic that adds them. This epic adds none: the project
  file is kept by hand and is reviewed like any other file.

### Commands

The `Makefile` comes from E-03 with `lint`, `test-tools` and `check`. The table
shows every command as it is when this epic is implemented.

| Command | From | What it does |
|---|---|---|
| `make build` | E-01 | Builds the app, Debug, for the iOS Simulator |
| `make test` | E-01 | Runs the unit tests of `Packages/ClamKit` on a simulator |
| `make ui-test` | E-01 | Runs the UI tests on a simulator |
| `make lint` | E-03, grows | `swift format lint --strict`, then every command of the check tool but the release guard: six (see "Checks"). As in E-03, every step runs even when another failed, and the exit is an error if any failed |
| `make format` | E-01 | Rewrites the sources with `swift format` |
| `make test-tools` | E-03 | Runs the tests of the check tool, on macOS, without a simulator |
| `make archive` | E-01 | Makes a Release archive without signing |
| `make check` | E-03, grows | lint, test-tools, build, test, ui-test, archive: every check, in the tree it is run in |
| `make clean-check` | E-01 | Makes a clean copy (below) and runs `make check` in it |
| `make testflight` | E-01 | Prints what a delivery would ship and its snapshot id. Builds and uploads nothing |
| `make testflight CONFIRM=<id>` | E-01 | The delivery (below): guards, clean copy, checks, archive, manual signing, upload |

The simulator is picked by a script from the ones installed: an iPhone on the
newest iOS runtime. No device name is written into the Makefile or the
workflow. The script, `scripts/pick-simulator.sh`, takes an iPhone by the
product family of the device type and not by the name, prefers a simulator
with the stock name of its device type to a renamed one, and then the first by
name; it creates no simulator and downloads no runtime, and with none it fails.
`make test` runs `scripts/test.sh`: `xcodebuild test` in `Packages/ClamKit`
with the scheme `ClamKit-Package`, which SwiftPM makes for the whole package. The Xcode is the one `xcode-select` points to, or `DEVELOPER_DIR`:
on the Mac that is Xcode 27.2 since 2026-11-29 (K1).

`make build`, `make test`, `make ui-test` and `make archive` first print the
version of the Xcode they run with, as `make check` prints the version of
Swift (E-03): the log of a job names its Xcode. They write their build
output, the test results and the unsigned archive included, under
`DerivedData/` in the root of the tree they run in; the tool builds under
`Tools/ClamChecks/.build/`. git ignores both, so the output of a clean copy
is inside the copy.

Read on the Mac on 2026-11-29, with Xcode 27.2 and a throwaway package whose
deployment target is iOS 26.0: the installed runtimes are iOS 26.4 and iOS
17.5, and none of iOS 27; `xcodebuild` builds the package for the iOS
Simulator and lists the iPhones of the iOS 26.4 runtime among the
destinations it accepts. No test was run on a simulator. `.iOS(.v26)` in a
package manifest needs `swift-tools-version: 6.2` or later.

Read again the same day, while the epic was cut into tickets, with a second
throwaway package (two targets, a String Catalog, one Swift Testing test):
`xcodebuild test` runs the test on the iPhone 17 simulator of the iOS 26.4
runtime and passes, also with the reduced environment of the clean copy, and
leaves no simulator booted; `xcodebuild build` for `generic/platform=iOS`
passes with the iOS 27.2 SDK and no iOS 27 runtime; a compiler warning fails
the build of a package target both with the build setting
`SWIFT_TREAT_WARNINGS_AS_ERRORS=YES` on the command line and with
`.treatAllWarnings(as: .error)` in the manifest. `make check` of E-03 passes
with the reduced environment.

`swift format` covers every Swift file of the checked set (E-03, "The check
tool"): the app, the UI tests, `Packages/` and `Tools/ClamChecks`, and no
build output. E-03 writes the tool before `.swift-format` exists, so the task
that adds the formatter runs `make format` on the tool's sources once. With
the defaults of the `swift format` of Xcode 27.2 (6.4.4)
`swift format lint --strict` reports nothing on those sources (2026-11-29).

### The clean copy

`make clean-check`:

1. creates a new directory under `$TMPDIR`;
2. puts into it a new git repository with one commit that holds exactly what
   git would commit from the working tree now: every tracked file with its
   current content and every new file that `.gitignore` does not exclude.
   Ignored files, `Config/Local.xcconfig` and build output among them, are
   not there. The working tree and its index are not touched. These are the
   files the check tool reads in the working tree (E-03, "The check tool",
   the checked set). The copy is a git repository because the tool asks git
   for that set;
3. runs `make check` there, with the build output inside that directory and an
   environment reduced to `HOME`, `USER`, `TMPDIR`, `DEVELOPER_DIR` and
   `PATH=/usr/bin:/bin:/usr/sbin:/sbin`;
4. exits as `make check` did. After a success the directory is removed. After
   a failure it stays and its path is printed.

For a working tree without changes the copy holds the same files as a fresh
`git clone` of `HEAD`: this is the "clean clone" of stage 1 of `v0.1.0` and of
PRD §11.
For a task that is not committed yet it holds what the commit of the task will
contain, so QA checks it before the commit.

The snapshot id of a tree is the git hash of the files in its clean copy: the
id of the git tree of the copy's one commit. The same files give the same id.
`make clean-check` prints it before it runs the checks.

### Project settings

- Bundle id `$(CLAM_BUNDLE_ID)`, default `com.kyukhin.clam` in
  `Config/Base.xcconfig`. Display name `Clam`. Deployment target iOS 26.0.
  iPhone only. The version, `0.1.0`, and the build number of a build that is
  no delivery, `1`, are the build settings `MARKETING_VERSION` and
  `CURRENT_PROJECT_VERSION` in `Config/Base.xcconfig`; a delivery sets the
  second on the command line (see "TestFlight delivery").
- Swift language mode 6 in the app target and in every module. Warnings are
  errors.
- `Config/Base.xcconfig` ends with an optional include of
  `Config/Local.xcconfig`, which is not in git. It holds `CLAM_TEAM_ID`,
  `CLAM_RELEASE_PROFILE`, `CLAM_ASC_KEY_ID` and `CLAM_ASC_ISSUER_ID` (the last
  two are read only by the delivery) and, for people who build with their own
  account, their own `CLAM_BUNDLE_ID`. `Config/Local.xcconfig.example` explains
  the five keys; the README text about it is E-04.
- Debug builds for the simulator need no signing and no local file. Release
  builds are signed manually: identity "Apple Distribution", the profile named
  by `CLAM_RELEASE_PROFILE`.
- The Info.plist has a launch screen key and
  `ITSAppUsesNonExemptEncryption = NO`. There are no background modes, no
  entitlements file and no usage descriptions in E-01.
- Unit tests use Swift Testing; UI tests use XCUITest.

### Checks

`Tools/ClamChecks` comes from E-03: the package, the executable `clam-checks`
with no dependencies, the checked set, the output format, the exit statuses
and four commands, `language`, `whitespace`, `tracked-files` and `secrets`
(E-03, "The check tool" and "The four checks"). This epic adds three commands,
each with tests; the tool then has seven. The new commands use the same
output format and exit statuses. `boundaries` and `dependencies` read only
files of the checked set; `dependencies` also looks at the names in the
folder of a manifest it reads, whatever git says about them (see "Which
manifests `dependencies` reads"). `release-guard` also reads
`Config/Local.xcconfig`, which git ignores, and looks at the key file without
opening it; a refusal that is about no file of the repository is a line
`release-guard: message`. `make lint` runs all but `release-guard`.

1. **`boundaries`:** the rules of ADR-0002, "How violations are caught", with
   the exceptions for tests of its rules 1 and 2; see "What `boundaries`
   holds" below.
2. **`dependencies`:** every dependency declared by the Xcode project or by
   the `Package.swift` of a package that the build reads is listed in
   `Config/allowed-dependencies.txt`; see "What `dependencies` counts" and
   "Which manifests `dependencies` reads" below. The file is empty in E-01.
   GitHub's own actions in the workflow run only on GitHub's runner and get
   no line (E-03).
3. **`release-guard`:** the conditions of a delivery; see "TestFlight delivery".

On the repository `dependencies` reads the Xcode project, the packages under
`Packages/`, the manifest of the tool and every package of the repository
that one of these names by a path; `boundaries` reads the packages under
`Packages/`, `App/` and `UITests/`. Neither reads the fixtures under the
tests of the tool: nothing that is read names one.

**What `boundaries` holds.** The layer table of ADR-0002 is data: one file of
the tool, `Tools/ClamChecks/Sources/ClamChecksCore/LayerTable.swift`, which
holds the rows of that table, the layers whose modules only the app target
may use (rules 1 and 2), the exceptions for tests of those rules and the rule
behind a ban on a framework (rule 3), and no logic, as the tool already holds
the table of `tracked-files`. The tool tests compare the file with the table
of ADR-0002, so the two change together, and both hold ten rows. ADR-0003 and
ADR-0004, which kyukhin accepted on 2026-12-02, change that table; each
change reaches ADR-0002 and the file in one change, with the data of the
check. Ticket #100 of E-02 made both changes of ADR-0003. ADR-0002 and the
file hold the row of `ContractSuite` (below, "A module made for tests"), and
ADR-0002 holds rule 7 as ADR-0003 changed it. The changes of ADR-0004 are in
neither. The rule that keeps `Feature…` and `CarPlayUI`
from importing `PositionStore` comes when E-13 creates `PositionStore`
(ADR-0004, "What this changes in ADR-0002"). The SQLite wrapper has no name
yet, so it has no row until its epic names it, and one Core row still holds
`LibraryCore`, `PlayerCore` and `PositionStore`, which ADR-0004 tells apart
only in that the first and the last may import the wrapper. A row names its
modules by name or by the start
of a name (`Feature…`, `Source…`, `Skin…`), the modules and layers of the
project it may import, and the frameworks it may never import. A target of a
package under `Packages/` whose name fits no row fails: a new module gets its
row first.

- **Frameworks.** The column "Frameworks" of ADR-0002 is held where it says
  "never", and for CarPlay, which only `CarPlayUI` and the app target import
  (rule 3). Its other entries name what a layer uses; they are no closed
  list, and the check does not hold them. So the check does not hold
  "Contract: Foundation" and "Sources: Foundation and the source's own
  libraries": `SourceAPI` or a `Source…` module that imports SwiftUI or UIKit
  passes it, and only QA's reading and the review catch that.
- **Test targets.** The test target of a module, `<Module>Tests`, is held to
  the row of that module: it may import the module and what the module may
  import. On top of that any test target may use `SourceFake`; only
  `SourceTelegramTests` may use `SourceTelegram`; only the test target of a
  `Skin…` module may use that module (rules 1 and 2, the second with the
  exception of ADR-0006).
- **A module made for tests.** The table can mark a module so. The mark says
  two things. No target that is not a test target may depend on the module
  or import it. And every test target may, whatever the row of its own
  module says, as every test target may use `SourceFake`. The marked module
  itself is held to its own row. It is there for modules of test support.
  The first is `ContractSuite`, which ADR-0003 asks for, accepted by kyukhin
  on 2026-12-02: only test targets depend on it. Its row, in the Contract
  layer, is the one row of ADR-0002 and of `LayerTable.swift` with the
  mark; ticket #100 of E-02 added it to both in one change (spec E-02,
  "Checks" and C15).
- **The app and the UI tests.** `App/` is the app target. It may import
  every module except a module made for tests (the bullet above).
  `UITests/` has no row: it is held to rules 1, 2 and 6 as a test
  target, and to nothing else. So an `import CarPlay` in `UITests/` is not
  reported, although rule 3 lets only `CarPlayUI` and the app target import
  CarPlay.
- **The Xcode project.** The check does not read what the targets of the
  project link. A target of the project that links a `Source…` or a `Skin…`
  product, or a module made for tests, without an import is not reported.
  Only QA's reading of the project file catches that. An import in `App/` or
  in `UITests/` is read.
- **Rule 7.** The manifest of `ClamKit` names no other package of
  `Packages/`.
- **Rule 4** has no check yet (ADR-0002, "How violations are caught",
  item 3).

**What `dependencies` counts.** A dependency is a package that a manifest or
the Xcode project names by a URL or by a registry identity, and a binary
target of a manifest. A line of `Config/allowed-dependencies.txt` is that URL
or identity, or the name of a binary target that a manifest names by a path,
written exactly as it is declared. An empty line and a line that starts with
`#` are no entries: "empty" means no entry. A package named by a path that
leads outside the repository fails and cannot be listed: a clean clone does
not have it. A package of the repository named by a path inside it is no
dependency, and its own manifest is read like any other; the project names
`Packages/ClamKit` so. The check does not see a library that is put into the
repository as files: QA's reading of the diff and the size limit of
`tracked-files` do.

**Which manifests `dependencies` reads.** The `Package.swift` of the tool, of
every folder `Packages/<name>/` and of every package of the repository that
the project file or a manifest already read names by a path, and so on along
every such path. Each manifest is read once, so packages that name each
other end the walk. A path that leaves the repository is not followed: it
fails as said above. A `Package.swift` that nothing names is not read. The
name of a manifest is compared without case for the letters A to Z, as the
volume of the Mac does: SwiftPM reads `package.swift` there. Three things
fail, each as a violation with exit status 1, because the check would
otherwise judge something else than what SwiftPM and Xcode build:

- **A package without a manifest in the checked set.** A package named by a
  path inside the repository whose folder holds no `Package.swift` that git
  would commit: the folder or the file is missing, git ignores the file, or
  the way to it passes a symbolic link. The violation is on the file that
  names the package. A clean clone could not build it.
- **A version-specific manifest.** A file named `Package@swift-….swift` in
  the folder of a manifest that is read, whether git tracks it, would commit
  it or ignores it, and whatever version it names. The violation is on that
  file, and the folder is not evaluated. SwiftPM takes such a file in place
  of `Package.swift` when its version fits the toolchain, so the same commit
  could have other dependencies under another Xcode. No package of the
  repository needs one.
- **A link.** A `Package.swift` that the check has to read, the project
  file, or one of the folders `Clam.xcodeproj` and `Tools/ClamChecks`, that
  is a symbolic link. The violation is on the link. The tool opens no link
  (E-03), and SwiftPM and Xcode follow it.

The second case is the one place where `dependencies` looks outside the
checked set: at the names in a folder, never at the content of a file that
git ignores.

**Fixtures.** The rule of E-03 stands: a fixture that breaks one of its four
checks is built by the test at run time. The fixture packages of `boundaries`
(ADR-0002) and the fixtures of `dependencies` break none of the four and are
stored under the tests of the tool. The tests of `release-guard` build
temporary git repositories.

**What this epic changes in the checks of E-03.** `language` and `secrets`:
nothing. `tracked-files`: nothing, unless a new kind of output appears (see
"Layout"). `whitespace` gets exceptions, which E-03 leaves to this epic: only
for a file that Xcode writes in its own format, by a path pattern, and only
for the rule that the file breaks. A file written by hand gets none. Known on
2026-11-27: the project file, `*.pbxproj`, is indented with tabs (W2). Known
on 2026-11-29: a String Catalog, `*.xcstrings`, ends without a line feed (W5)
when Xcode's own tool writes it (`xcrun xcstringstool sync`, Xcode 27.2).
Each task that creates such a file (the project and its scheme, the
Info.plist, the String Catalog, the asset catalog) runs `whitespace` on it as
Xcode 27 writes it and adds what else it needs. Each exception has a tool
test and a line in "History". Added: `*.xcstrings` is exempt from W5 (T2,
2026-11-30; the catalog of `Localization` as `xcstringstool` writes it breaks
no other rule); `*.pbxproj` is exempt from W2 (T3, 2026-11-30; the project
file breaks no other rule); `Info.plist`, a file of exactly that name at any
depth, is exempt from W2 (T3, 2026-11-30; Xcode's plist editor and `plutil`
indent it with tabs, and it breaks no other rule). The scheme,
`contents.xcworkspacedata`, the `Contents.json` files of the asset catalog and
the xcconfig files of T3 break no rule as Xcode writes them, so none of them
gets an exception.

### Checks on GitHub: the second line

`.github/workflows/ci.yml` comes from E-03 with these parts: the triggers
(every pull request into `master`, every push to `master`), the job `check`
and the read-only permissions. It also has `actions/checkout` pinned to a
commit and the cancelling of an older run (E-03, "Checks on GitHub: the second
line"). Every constraint written there still holds. This epic changes two
things:

- `check`, on the runner `xcode-27`, still runs the single command
  `make check`, which now holds every check. Its time limit grows from 15 to
  30 minutes.
- `check` keeps the test results of a failed run with
  `actions/upload-artifact`, GitHub's own action, pinned to a full commit
  hash.

This epic also added a second job, `compat`, on the runner `macos-26` with
Xcode 26.6. kyukhin decided on 2026-12-08 to remove it (spec E-09,
"Decisions"). The workflow now has one job, `check`. No check builds the code
with Xcode 26.6.

The time limit is a first number. The task that sees the first runs corrects
it, with a line in "History".

The workflow calls the same `make` targets as the Mac and holds no logic of
its own. It reads no secrets: the repository has none. The runner is free for
a public repository (ADR-0001, V11).

A pull request from a fork can rewrite the workflow it runs. With no secret
and a read-only token such a run can take nothing; it can only use the runner.
GitHub asks kyukhin to approve only the first run of a first-time contributor
(E-03, "GitHub settings").

The job `check` is not required for a merge, and no task waits for a run. The
report after a task gives the state of the job as it is. The report names a
red job to kyukhin, who decides (see "Decisions").

### What the Mac does not prove

In the first draft a fresh GitHub runner decided whether a pull request may
merge and made every TestFlight build, after kyukhin's approval on GitHub. Now
the Mac decides and builds.

| Lost | What stands in its place |
|---|---|
| A red check on a clean machine blocks the merge | The GitHub job `check` still runs on a clean machine, but it only informs. What decides is `make clean-check`, run by QA and by the committer before the commit, and kyukhin's word for the merge. `make clean-check` proves that nothing outside git, no tool outside macOS and Xcode and no old build output is needed. It does not prove independence of this Mac: Xcode, the simulators, `~/Library` and macOS are the same in every run |
| TestFlight builds come from a machine that holds nothing of kyukhin's, and their log is public | The delivery builds from a clean copy after every check has passed on it. The log stays on the Mac |
| GitHub asks kyukhin to approve every delivery and hands out the signing material only then | The key of the certificate and the API key can be used by any process that runs as kyukhin on the Mac, an agent session included. The rule, `CONFIRM` and the permission question of K8 guard against a mistake, not against such a process. A wrong upload reaches the internal TestFlight group, which is kyukhin, and nothing further: the builds of E-01 are marked internal-only |
| Every pull request, a fork's included, is checked without touching kyukhin's Mac | The GitHub job `check`, as long as it exists. A pull request from a fork is not built or run on the Mac before kyukhin has read its diff. `make check` runs the Makefile, the scripts and the tests of the tree with kyukhin's rights, next to the signing key |

If the workflow is removed, no clean machine sees a change and nothing checks a
fork automatically. No task waits for that.

### TestFlight delivery

`make testflight` is a script in `scripts/`.

Without `CONFIRM` it prints the plan: the branch, the commit of `HEAD`, the
files that differ from it, the snapshot id of the tree, and for each of the
last three conditions of step 1 whether it holds. It builds nothing and
uploads nothing.

With `CONFIRM` it works in this order and stops at the first failure:

1. **Guards,** before anything is built: the release guard of the check tool.
   It refuses and names the reason unless all of these hold:
   - `CONFIRM` is the snapshot id of the tree as it is now;
   - the selected Xcode is 27.x;
   - `Config/Local.xcconfig` gives the four values of "Project settings", each
     on one line of the form `KEY = value` with a value that is not empty: the
     guard and the script read that file themselves;
   - the key file `~/.appstoreconnect/private_keys/AuthKey_<CLAM_ASC_KEY_ID>.p8`
     exists and only its owner can read it.
2. **Checks.** It makes the clean copy, stops if the snapshot id of the copy
   is not `CONFIRM`, and runs `make check` in it.
3. **Archive.** It archives the Release configuration in the copy, signed
   manually, with the build number set to the UTC time. The values of
   `Config/Local.xcconfig` are passed to `xcodebuild` as build settings; the
   file does not enter the copy, so the archive is built from the files of the
   snapshot and from nothing else. The archive is written to
   `~/Library/Developer/Xcode/Archives/`, where Xcode's Organizer lists it
   with its symbols.
4. **Upload.** `xcodebuild` exports the archive with manual signing straight
   to App Store Connect. It gets the path of the key file, the key id and the
   issuer id. The build number stays as set, and the build is marked for
   internal TestFlight testing only.
5. It prints the build number, the commit and the snapshot id and removes the
   copy. After a failure the copy stays and its path is printed.

The release guard is the command `clam-checks release-guard` (T8), in two
forms. Without an argument it reports: the line `Snapshot id: <id>`, then one
line for each of the last three conditions, which ends in `yes`, in
`no: <the reasons>` or, when `xcodebuild` cannot be run, in `unknown`; its exit
status is 0 when every result is determinate, and 2, after the same lines, when
`xcodebuild` cannot be run. With the confirmed id as its one argument it guards: no output and
exit status 0 when all four conditions hold; otherwise one line for each
condition that does not hold, `Config/Local.xcconfig: release-guard: <the
reasons>` for the settings file and `release-guard: <the reasons>` for the
others, and exit status 1. Exit status 2: git fails, `xcodebuild` cannot be
run, or the tree holds a submodule or a nested git repository, which has no
clean copy. The id is made as `scripts/clean-copy.sh` makes it; when `git add`
meets an object that `.git` already holds, git refreshes the modification time
of that file and changes nothing else there. A line of the settings file is
about a key when, after blanks, it starts with the key and then a blank, `=`
or `[`; a line that starts with `//` is a comment. Besides a key that is
missing, empty, written twice or with a condition, or that refers to a setting
with `$(…)`, these fail, because Xcode and a shell script read them
differently: a reference `${…}`, a `//` comment after the value and a control
character in the line. A key id with a slash names no key file and fails too. The settings file is
opened without following a symbolic link, and a symbolic link fails, so that a
settings path that points at the key file never reaches it.
A message names the key that is wrong and never repeats a value, and it names
the key file as `~/.appstoreconnect/private_keys/AuthKey_<CLAM_ASC_KEY_ID>.p8`,
without the key id.

The script is `scripts/testflight.sh` (T9). The recipe of `make testflight`
hands it the value of `CONFIRM` as its one argument through the environment
of the recipe, so no shell reads the value, and no argument without
`CONFIRM`. The plan exits with 0 also when a condition does not hold, and
with 2 when the report of the guard exits with 2. The script builds the check
tool with a temporary folder of its own and removes it, so that the folders
SwiftPM leaves there do not stay in `$TMPDIR`. The delivery takes only
exit status 0 with no output of the guard as a pass. The script unsets
`GIT_DIR`, `GIT_WORK_TREE`, `GIT_INDEX_FILE`, `GIT_OBJECT_DIRECTORY`,
`GIT_ALTERNATE_OBJECT_DIRECTORIES` and `GIT_COMMON_DIR` before the guard and
the clean copy, so that both see the same repository. After the guard it
reads `Config/Local.xcconfig` itself, by the rule of the guard, and never
sources or evaluates it: a file that changed after the guard is judged
again. `CLAM_BUNDLE_ID` is read by the same rule when the file has a line
about it; without one the default of `Config/Base.xcconfig` holds. A NUL
byte anywhere in the file fails, since a shell cannot read it. The archive
and the upload run with the reduced environment of the clean copy, so that
no variable of the caller becomes a build setting. `xcodebuild` expands
`$NAME`, `$(…)` and `${…}` in a build setting of its command line, and a
doubled `$` stands for one (read with Xcode 27.2 on 2026-12-02), so the
script doubles every `$` of a value it passes as a build setting, and the
build reads the value the guard read. The archive is
`~/Library/Developer/Xcode/Archives/<yyyy-MM-dd>/Clam <build number>.xcarchive`;
an existing one with that name stops the run. The bundle id for the export
options and the build number are read back from the archive, and the upload
does not start if the build number is not the one set. The export options
are written with `plutil`, one value per argument; `method` is
`app-store-connect` and `destination` is `upload`, from `xcodebuild -help`
of Xcode 27.2.

`CONFIRM` stops an accidental run, for example by an agent that tries the
targets of the Makefile, and a run on files that changed after the plan was
printed. It does not stop a deliberate run.

The upload goes to TestFlight only. Nothing is submitted to App Review in E-01.

Checked on 2026-11-27 on kyukhin's Mac with Xcode 26.4, and again on
2026-11-29 with Xcode 27.2: `xcodebuild -help` lists the options for the key
(`-authenticationKeyPath`, `-authenticationKeyID`,
`-authenticationKeyIssuerID`) and the export option
`testFlightInternalTestingOnly`; `altool --help` names
`~/.appstoreconnect/private_keys/` among the folders it searches. Apple's help
page "Upload builds" asks for the role Account Holder, Admin, App Manager or
Developer.

Not verified before the first delivery: that `xcodebuild` uploads with the key
from the command line. The release notes of Xcode 15 state it, as quoted in
thread 731625 of Apple's developer forums; other threads there report
failures. If the upload step fails for this reason, the script exports the
signed `.ipa` into the copy and uploads it with `xcrun altool` and the same
key. That change is a line in "History".

### Secrets and signing material

| What | Where it lives | How the delivery finds it | In git |
|---|---|---|---|
| "Apple Distribution" certificate and its private key | The login keychain of kyukhin's Mac. Xcode creates it there; it is never exported to a file | `xcodebuild` picks the identity "Apple Distribution" of the team `CLAM_TEAM_ID` | Never |
| Provisioning profile `Clam App Store CarPlay` (since E-09) | `~/Library/Developer/Xcode/UserData/Provisioning Profiles/`, where Xcode installs profiles | By the name in `CLAM_RELEASE_PROFILE` | Never |
| App Store Connect API key `.p8` | `~/.appstoreconnect/private_keys/`, mode 600 | By the path built from `CLAM_ASC_KEY_ID`. Only `xcodebuild` opens the file: our scripts never read, copy or print it, and it does not enter the clean copy | Never |
| Team id, profile name, key id, issuer id | `Config/Local.xcconfig` in the working tree, ignored by git. None of them is a secret by itself | The delivery reads the file and passes the values on | Never |
| Bundle id `com.kyukhin.clam` | `Config/Base.xcconfig` | | Yes: it is public in the store anyway |
| The example file | `Config/Local.xcconfig.example` | | Yes |

GitHub holds nothing of this: the repository has no Actions secrets, variables
or environments.

The delivery command takes one argument, a snapshot id. No password, key or
token is typed or passed in the environment, so none lands in the shell
history.

Three things keep signing files out of git: `.gitignore`; the `tracked-files`
check, which runs in `make check` before every commit; and GitHub's secret
scanning with push protection as the last line, for tokens in formats GitHub
recognizes. Key and certificate files are guarded by the first two. Both come
from E-03; its section "What GitHub's scanner does not see" lists every line,
the `secrets` check and the review among them.

### Not in E-01

The `MediaSource` contract and the fake source (E-02); the review and the
first checks (E-03); the license and the README (E-04); the retro look and
the real icon (E-05); Russian and Greek (E-06); background audio (E-08); the
CarPlay scene and entitlement (E-09); TDLib (stage 3 of `v0.1.0`, "Telegram
reads"); the privacy manifest, which arrives with the first API that requires
one; the store listing and App Review (E-15).

## Test plan

C6 and C8 moved to E-03 whole, and so did a part of C9. Their rows keep their
numbers and name the criteria of E-03 that replaced them.

The tickets, in the order of work: T1, the formatter; T2, `Packages/ClamKit`
with its two modules and `make test`; T3, the Xcode project, the app and the
commands that build it; T4, the job `compat`; T5, `dependencies`; T6,
`boundaries`; T7, the clean copy; T8, `release-guard` and the snapshot id;
T9, `make testflight`. T6 was cut on 2026-11-30, after kyukhin accepted
ADR-0006, which decides what the test target of a skin may import; it uses
what T5 builds to read a manifest, so it is worked after T5. T10, the bundle
id in lower case, was cut on 2026-11-30, after kyukhin's decision of that
day, and is worked between T3 and T4. T11, the manifests that `dependencies`
reads, was cut on 2026-12-01, after kyukhin's word of that day, and was
worked after T6. It was merged after T8, not before it as planned. Pull
request #86 of T8 was merged on 2026-12-01, and pull request #87 of T11 on
2026-12-02. QA of #84 noted it in a comment on #60.

Rows with more than one ticket. C1: T3 proves that `make check` holds every
step that exists when T3 is worked (`lint`, `test-tools`, `build`, `test`,
`ui-test` and `archive`) and passes in the working tree without
`Config/Local.xcconfig`; T5 and T6 each add a command to `lint` after T3 and
prove that step under their own rows, the rows C7 and C5 of this table; T7
proves the clean copy. C9: T3 grows `make check` and raises the time limit of
`check`; T4 adds `compat` and the artifacts and corrects the limits after the
first runs. C10: T8 proves the refusals and the snapshot id by the tests of
the tool; T9 proves the plan by hand and the order of the delivery by QA's
reading of the scripts. C13: T2 proves the settings of the package and of its
modules, T3 those of the project and of the app, and T10 the bundle id that
kyukhin chose on 2026-11-30. C14: T2 and T3 each prove the exceptions for
the files they create. C7: T5 proves the check and its list; T11 proves
which manifests the check reads and its three refusals.

| No. | Acceptance criterion | Ticket | Proved by |
|---|---|---|---|
| C1 | `make clean-check` passes on the repository: in a clean copy, without `Config/Local.xcconfig` and with Xcode 27 as the only tool outside macOS, every step of `make check` passes | T3, T7 | by hand by QA: the command and its output. T3: `make check` holds `lint`, `test-tools`, `build`, `test`, `ui-test` and `archive` and passes in the working tree without `Config/Local.xcconfig`. T7: `make clean-check` (`scripts/clean-check.sh` runs `make check` in the copy that `scripts/clean-copy.sh` makes) prints the path of the copy and the snapshot id, passes, and the folder is gone; in a kept copy used as a sandbox, `@env | sort` first in the recipe of `check` prints `HOME`, `USER`, `TMPDIR`, `PATH` with the value above, `DEVELOPER_DIR` only if it was set, what `make` adds itself, and no variable exported before the run. Second line: the `check` job on a fresh GitHub runner |
| C2 | `make test` runs the unit tests of every module of `Packages/ClamKit` on a simulator and exits with an error when a test fails | T2 | unit: `AboutModelTests` (the version model: `aBuiltAppGivesTheThreeLinesOfTheScreen`, `withoutTheVersionTheLineSaysUnknownAndTheBuildStays`, `withoutTheBuildTheLineSaysUnknownAndTheVersionStays`, `withoutBothKeysBothLinesSayUnknown`, `aValueThatIsNoStringCountsAsMissing`, `oneValueThatIsNoStringDoesNotSpoilTheOther`, `anEmptyStringCountsAsMissing`, `otherKeysOfTheDictionaryDoNotMatter`, `theLinesFollowTheValuesOfTheDictionary`) and `AboutStringsTests` (the English text of every string of `Localization`: `titleIsTheNameOfTheApp`, `versionPutsTheValueAfterTheWordVersion`, `versionKeepsTheValueAsItIs`, `buildPutsTheValueAfterTheWordBuild`, `unknownIsAWord`, `theCatalogOffersEnglishOnly`); by hand by QA: break one assertion and see the error exit. #118, the boot before the run: by hand by QA, `make test` with the simulator shut down (it is booted and waited for before `xcodebuild test` and shut down after, also after a failing test and an interrupt), with it booted (it stays booted), and with a `simctl` that fails (a warning, and the tests run) |
| C3 | `make ui-test` starts the app in a simulator and finds the three lines of the screen | T3 | UI test: `AboutScreenUITests` (`testScreenShowsTheNameTheVersionAndTheBuild`: `Clam`, `Version 0.1.0`, `Build 1`, found by their accessibility identifiers; `testScreenHasTheOneButtonOfTheSoundCheckAndNoOtherControl`, which since #109 of E-02 says one button, the sound check's, and no other control; every launch passes `-ClamOutputVolume 0`); by hand by QA: change one expected text and see the error exit |
| C4 | `make lint` runs `swift format lint --strict` before the commands of the check tool, exits with an error on a formatting violation and passes on the repository. As in E-03, every step runs even when another failed. `make check` includes it | T1 | by hand by QA: add a formatting violation and a violation of one check of E-03, see both reported by one run of `make lint`, and the error exit of `make lint` and of `make check`; then `make format` and see the file pass; an unformatted Swift file in a folder that git ignores is neither reported nor rewritten (T1: `scripts/swift-format.sh`) |
| C5 | The boundary check fails on each of: a library target with a `Source…` or `Skin…` module in its dependency closure; a test target that uses `SourceTelegram` or a skin and is not the test target of that module; `ClamKit` depending on the Telegram package; an import the layer table forbids; SwiftUI, UIKit or CarPlay imported by a core module; `@_exported import`; a target that fits no row of the layer table; a target that is no test target and uses a module marked as made for tests. It passes for a test target that uses `SourceFake`, for `SourceTelegramTests` with `SourceTelegram`, for the test target of a skin with its skin, and for any test target that uses a module marked as made for tests, whatever the row of its own module says. It passes on the repository, and `make lint` runs it | T6 | tool tests: a test for every case of this row, and a clean fixture. The cases about targets run on stored fixture packages, one of which may hold several cases; the cases about imports run on source text that the test gives. `make lint` on the repository. `BoundariesCheckTests` (the stored fixtures are under `Tools/ClamChecks/Tests/ClamChecksCoreTests/Fixtures/Boundaries`: `clean`, `targets`, `rule7`, `marked`, and `contract-suite` for C2 of the spec of E-02): `aLibraryTargetThatDependsOnAConcreteSourceFails`, `aLibraryTargetThatDependsOnAConcreteSourceThroughAnotherModuleFails`, `aLibraryTargetWithASkinInItsClosureFails`, `aTestTargetThatUsesSourceTelegramAndIsNotItsTestTargetFails`, `aTestTargetThatUsesASkinAndIsNotItsTestTargetFails`, `aManifestOfClamKitThatNamesAnotherPackageOfPackagesFails`, `aTargetThatFitsNoRowFails`, `aTestTargetOfAModuleThatFitsNoRowFails`, `theMessageOfATargetNamesTheManifestTheRuleTheTargetAndTheModule`, `theCasesThatFailAreTheOnlyOnesReported` (AC1); `aTestTargetThatUsesSourceFakePasses`, `sourceTelegramTestsWithSourceTelegramPasses`, `aTestTargetThatImportsItsModuleAndWhatItsRowAllowsPasses`, `aCleanFixtureWithAModuleInEveryRowPasses`, `theCleanFixtureHasAModuleInEveryRowOfTheTable`, `theTelegramPackageMayNameClamKit`, and the controls `theTestTargetOfASkinFailsWithAnotherName`, `theTestTargetOfSourceTelegramFailsWithAnotherName`, `aLibraryTargetThatDependsOnSourceFakeFails` (AC2); `anImportOfAModuleThatIsInTheClosureButNotInTheRowFails`, `aLibraryFileIsJudgedByTheRowOfItsTarget`, `aTestFileIsJudgedAsAFileOfATestTarget`, `theAppIsHeldToRule6AndNothingElse`, `theUITestsAreHeldToRules1And2And6`, `theLineOfAnImportNamesTheFileTheLineAndTheModule` (AC3, the output); `aLibraryTargetThatDependsOnAModuleMadeForTestsFails`, `aTestTargetThatDependsOnAModuleMadeForTestsPasses`, `supportKitFitsNoRowOfTheTableOfTheRepositoryAndIsNotMarked` (AC5, with a table of the test); `aFileOutsideEveryTargetIsNotRead`, `aFileThatGitIgnoresIsNotJudged`, `aPackageNamedByAPathWhoseManifestGitIgnoresIsNotRead`, `aPackageNamedByAPathWhoseManifestIsInTheCheckedSetIsRead`, `theFixturesUnderTheTestsOfTheToolAreNotRead`, `aRepositoryWithoutPackagesHasNothingToReport`, `theAppAndTheUITestsAreReadAlsoWithoutPackages`, `aManifestThatCannotBeEvaluatedGivesStatus2AndTheOtherFilesAreStillChecked`, `theCheckWritesNothingIntoTheTree`, `theScratchFolderIsMadeUnderTheTemporaryFolderOfTheCallerAndRemoved`, `theRepositoryPasses`, `theRepositoryHoldsThePackagesTheAppAndTheUITestsTheCheckReads` (AC6). `BoundaryRulesTests`, on source text and a subject that the test names: `aModuleThatTheRowDoesNotAllowFailsAlthoughItIsInTheClosure`, `aFeatureThatImportsAnotherFeatureFails`, `aFeatureThatImportsTheCarScreenFails`, `theCarScreenThatImportsAFeatureFails`, `aCoreModuleThatImportsLocalizationFails`, `aSourceModuleThatImportsLocalizationFails`, `aCoreModuleThatImportsAFrameworkTheRowBansFails`, `aSubmoduleOrAKindOfImportCountsByItsFirstComponent`, `carPlayInAPhoneScreenFails`, `carPlayFailsInEveryRowButTheCarScreenAndTheApp`, `anExportedImportFailsInAModule`, `anExportedImportFailsInTheApp`, `anExportedImportFailsInTheUITests`, `anExportedImportFailsInATestTarget`, `anExportedImportOfAModuleThatBreaksAnotherRuleFailsTwice`, `aSkinImportedInTheUITestsFails`, `sourceTelegramImportedInTheUITestsFails`, `aLibraryModuleThatImportsAConcreteSourceOrSkinFails` (AC3); `theModulesAReadyRowAllowsPass`, `aFeatureAndTheCarScreenMayImportWhatTheirRowsAllow`, `aTestTargetThatImportsSourceFakePasses`, `sourceTelegramTestsImportsSourceTelegram`, `noOtherTestTargetImportsSourceTelegram`, `theTestTargetOfASkinImportsItsSkin`, `noOtherTestTargetImportsASkin`, `aTestTargetImportsItsModuleAndWhatTheRowOfTheModuleAllows`, `aTestTargetIsHeldToTheRowOfItsModule`, `aTestTargetIsHeldToTheFrameworkBansOfItsRow`, `theFrameworksTheTableDoesNotBanPass`, `theAppImportsEverything`, `carPlayInTheUITestsIsNotReported` (AC2); `aLibraryTargetThatImportsAModuleMadeForTestsFails`, `aTestTargetImportsAModuleMadeForTestsWhateverItsRowSays`, `theModuleMadeForTestsIsHeldToItsOwnRow`, `theTestTargetOfTheModuleMadeForTestsMayImportItsModule`, `theTableOfTheRepositoryMarksExactlyTheRowOfContractSuite`, `theTableHoldsTheTenRowsOfAdr0002InItsOrder`, `theTableHoldsTheMayImportColumnOfAdr0002ForEveryRow`, `theTableHoldsTheExceptionsForTestsOfRules1And2`, `theTableHoldsNothingOfAdr0004Yet`, `theFrameworkBansAreTheNeverEntriesAndCarPlay`, `theTableFileHoldsNoLogic` (AC5); `anExactNameWinsOverTheStartOfAName`, `theStartOfANameFitsFeatureSourceAndSkinModules`, `aNameThatFitsNoRowHasNone`, `aLongerStartWinsOverAShorterOne`, `aTestTargetStandsForItsModule` (the lookup of a row). `ImportScannerTests` (AC4): `form1APlainImportIsRead`, `form2APathCountsAsItsFirstComponent`, `form3AKindBeforeThePathIsSkipped` (each of the eight kinds), `form4AnAccessModifierBeforeImportIsSkipped` (each of the five modifiers), `form5AnAttributeWithoutArgumentsIsSkipped` (each of the four attributes, on the line of `import` and on lines above it), `form5AnAttributeWithArgumentsInParenthesesIsSkipped`, `form5AnExportedAttributeNextToAnAttributeWithArgumentsIsStillRead`, `form5SeveralAttributesAndModifiersAreSkipped`, `form6SeveralDeclarationsOnOneLineAreAllRead`, `form6AnAttributeBelongsToTheDeclarationItStandsBefore`, `form7ADeclarationInsideIfIsReadInEveryBranch`, `form7ABranchWhoseConditionIsNeverTrueIsStillRead`, `form7ADeclarationInsideABlockIsRead`, `form8ACommentAfterADeclarationDoesNotMatter`, `indentationDoesNotMatter`, `theColumnCountsBytes`, `aModuleNameInBackticksIsRead`, `onlyTheDeclarationAfterTheAttributeIsExported`, `theAttributeIsNotCarriedOverAnotherStatement`, `anExportedAttributeInACommentOrAStringIsNotRead`; what is no declaration: `textInALineCommentIsNotRead`, `textInABlockCommentIsNotRead`, `textInANestedBlockCommentIsNotRead`, `textInABlockCommentOverSeveralLinesIsNotRead`, `aLineCommentSignInsideABlockCommentDoesNotEndIt`, `textInAStringLiteralIsNotRead`, `textInAStringWithInterpolationIsNotRead`, `textInAMultiLineStringLiteralIsNotRead`, `textInARawStringLiteralIsNotRead`, `aRawStringIsNotEndedByAQuoteWithTooFewHashes`, `aCommentSignInAStringDoesNotStartAComment`, `aStringSignInACommentDoesNotStartAString`, `anUnterminatedStringEndsAtTheEndOfItsLine`, `theWordImportAfterADotIsAName`, `theWordImportBeforeAColonIsAName`, `theWordImportInBackticksIsAName`, `aNameThatContainsTheWordImportIsNoDeclaration`, `aDeclarationAfterANameIsStillRead`, `aDeclarationWithoutAModuleIsNotRead`, `aFileWithoutImportsHasNone`. `LintCommandTests` for the registration (the list of commands holds `boundaries` before `release-guard`, its last, and `CHECKS` holds `boundaries` last; `aCheckOnlyReportsItsOwnViolations` has a case for it). By hand (AC6): `import FeatureAbout` added to `Packages/ClamKit/Sources/Localization/AboutStrings.swift` makes `make lint` print the line of `boundaries` with that file, line 2 and column 8, and exit with an error; `@_exported import Foundation` added to `App/ClamApp.swift` makes it print the line that names rule 6; both files put back |
| C6 | Moved to E-03 whole: the `language` check is C1 there. Nothing is checked under this number in E-01 | — | E-03, C1 |
| C7 | The dependency check fails on a dependency that is not in `Config/allowed-dependencies.txt`, also when a package of the repository that is named by a path declares it. It fails on a package named by a path inside the repository that has no `Package.swift` in the checked set, on a version-specific manifest next to a manifest it reads, and on a manifest or a project file that is a symbolic link. The file is empty and the app links no third-party code | T5, T11 | tool tests on fixtures; the check on the repository. `DependenciesCheckTests`: `everyKindOfDependencyOfAManifestFailsWhenNoListExists`, `theMessageNamesTheDependencyAsItIsDeclared`, `aPackageByAURLInTheProjectFileFails`, `aMissingListIsAListWithoutAnEntry` (AC1); `aDependencyPassesWhenTheListHoldsItsLine`, `theWholeListPassesAndTheOrderAndTheCommentsDoNotMatter`, `anEmptyLineAndACommentAreNoEntries`, `aLineThatDiffersFromTheDeclarationDoesNotAllowIt`, `aListedPackageByAURLInTheProjectFilePasses`, `aBinaryTargetWhoseNameStartsWithAHashIsNotAllowedByACommentLine` (AC2); `aPackageNamedByAPathThatLeadsOutsideFailsAndCannotBeListed`, `theLocalPackageOfTheProjectThatLeadsOutsideFailsEvenWhenListed`, `aDependencyNamedByARelativeURLThatLeadsOutsideFails`, `aPackageNamedByAnAbsolutePathIsShownAsDeclared`, `aPackageNamedByAPathInsideTheRepositoryIsNoDependency` (AC3); `theManifestOfTheToolAndEveryPackageUnderPackagesAreRead`, `theFixturesUnderTheTestsOfTheToolAndOtherFilesAreNotRead`, `aRepositoryWithoutAProjectFileAndWithoutPackagesHasNothingToReport`, `theListOfTheRepositoryHasNoEntry`, `theRepositoryPasses` (AC4); `aManifestThatCannotBeEvaluatedGivesStatus2AndTheOtherFilesAreStillChecked`, `aProjectFileThatIsNoPropertyListGivesStatus2`, `theCheckWritesNothingIntoTheTree`, `theScratchFolderIsMadeUnderTheTemporaryFolderOfTheCallerAndRemoved` (AC5); `LexicalPathTests` for the path rules; `LintCommandTests` for the registration. The fixtures are stored under `Tools/ClamChecks/Tests/ClamChecksCoreTests/Fixtures/Dependencies`. By hand (AC4): a package by a URL added to `Packages/ClamKit/Package.swift` makes `make lint` print its line and fail, with no `Package.resolved` and no checkout; with its URL in the list `make lint` passes. T11's part, `DependenciesCheckTests`: `aPackageOfTheRepositoryThatAManifestNamesByAPathIsReadToo`, `aChainOfThreePackagesIsFollowedToItsEnd`, `aPackageThatOnlyTheProjectFileNamesByAPathIsRead`, `aPackageThatTheProjectAndAFolderOfPackagesBothNameIsReadOnce`, `aPackageAtTheRootOfTheRepositoryThatTheProjectNamesIsRead`, `aNamedPackageThatCannotBeEvaluatedGivesStatus2AndTheOthersAreStillRead` (AC1); `packagesThatNameEachOtherAndAPackageThatNamesItselfAreEachReadOnce`, `aWalkThatPassesTheCapOnEvaluationsStopsWithAProblem`, `aPathThatLeavesTheRepositoryFailsAsBeforeAndIsNotFollowed`, `aManifestThatNothingNamesIsNotRead`, and `theFixturesUnderTheTestsOfTheToolAndOtherFilesAreNotRead` of T5 (AC2); `aPackageNamedByAManifestThatHasNoManifestInTheCheckedSetFailsOnTheManifest`, `aPackageNamedByTheProjectFileThatHasNoManifestInTheCheckedSetFailsOnTheProjectFile`, `aPackageNamedTwiceThatHasNoManifestIsOneViolationOnEachFileThatNamesIt` (AC3); `aVersionSpecificManifestFailsInEveryPlacement`, `aVersionSpecificManifestFailsInEveryFolderThatIsRead`, `aNameThatIsNoVersionSpecificManifestNextToAReadManifestPasses`, `aVersionSpecificManifestInAFolderThatIsNotReadPasses`, `everyVersionSpecificManifestOfAFolderIsReported`, `aVersionSpecificManifestIsAllThatIsSaidAboutAFolderWhoseManifestIsALink` (AC4); `aLinkInsteadOfAManifestOrAProjectFileFailsOnTheLink`, `aLinkThatPointsToNothingFailsToo` (AC5); `aManifestWhoseNameDiffersOnlyByCaseIsReadAsTheManifest`, `aNameWithAnotherLetterThatFoldsToTheSameLowerCaseIsNoManifest`, `theRepositoryReadsClamKitOnceAndTheRunLeavesNothingBehind` (AC6); `ManifestNameTests` for the names (AC4, AC6). By hand: the probes of `docs/qa/0056.md`, N2 and N3, fail; a `Package@swift-6.swift` put next to `Packages/ClamKit/Package.swift` makes `make lint` print its line and fail |
| C8 | Moved to E-03 whole: the `tracked-files` check and `.gitignore` are C3 there, with a wider list of patterns and a size limit. Nothing is checked under this number in E-01 | — | E-03, C3 |
| C9 | When this epic is implemented, `.github/workflows/ci.yml` runs one job, `check`, on a pull request into `master` and on a push to `master`. The job runs the single command `make check`, which now holds every check, on `xcode-27`. `actions/upload-artifact` is GitHub's own action, pinned to a full commit hash. Every constraint of E-03, "Checks on GitHub", still holds for the file. The permissions, the secrets, the pinned checkout and the repository settings moved to E-03: C7 and C8 there. The job `compat` that this epic added is gone (spec E-09, "Decisions", 2026-12-08). | T3, T4 | QA reads the workflow against this spec and against E-03, "Checks on GitHub". After the pull request of the task is opened: both jobs green on it prove the row. The dispatcher reads their state when it writes the report. It does not wait for a run. The report names a job that is red or not finished in the line "GitHub check". kyukhin decides whether the task goes back to the developer. T4: the file is valid against GitHub's workflow schema (`check-jsonschema --builtin-schema vendor.github-workflows`, 0.39.0) and loads as YAML with `ruby -ryaml -rjson`. The new pin is `actions/upload-artifact` v7.0.2, the latest release on 2026-11-30. Its tag points straight at commit `cf430e030ddbb5b0abf93d22962f4752f3646cd9` (`gh api repos/actions/upload-artifact/commits/<hash> --jq .sha` prints it). The readme of the `macos-26` image (20261123.0526.1) lists Xcode 26.6 as its default, so the job selects nothing. `make check` is green on the Mac with the file in the tree. Each job uploads `DerivedData/*.xcresult` after `failure()` only, with `if-no-files-found: ignore`, so a failed run with no bundle gets no second failure. The dispatcher reads the two jobs on the pull request of T4 after it is open. They must be green, with Xcode 26.6 in the log of `compat` and an Xcode 27 in the log of `check`. On 2026-12-08 T4 of E-09 (#98) proved the state with one job. The file is valid against GitHub's workflow schema and loads as YAML with one job, `check`. `git diff master` of it removes the job `compat` and its comment and replaces the header comment, with no other change |
| C10 | `make testflight` without `CONFIRM` prints the plan and the snapshot id and builds and uploads nothing. With `CONFIRM` it refuses, before anything is built, and names the reason in each case of "TestFlight delivery", step 1. Otherwise it makes a clean copy, stops if a check fails in it, archives Release with the UTC time as the build number, signs manually, uploads and removes the copy. The scripts do not read, copy or print the key file, and `Config/Local.xcconfig` does not enter the copy | T8, T9 | tool tests on temporary git repositories: one per refusal, one clean case, the same id for the same files and another id after a change; by hand by QA: `make testflight` prints the plan and leaves no archive; QA reads the scripts. QA does not run the command with `CONFIRM`. T8, the snapshot id (`SnapshotIDTests`): `theSameFilesGiveTheSameIdInRepositoriesWithDifferentHistories`, `theIdChangesWithTheContentOfATrackedFile`, `theIdChangesWithANewFileThatGitDoesNotIgnore`, `theIdChangesWithADeletedTrackedFile`, `theIdChangesWithTheExecutableBit`, `anIgnoredFileDoesNotChangeTheId`, `whatIsStagedDoesNotChangeTheId`, `theCommandLeavesTheWorkingTreeTheIndexAndGitAsTheyWere`, `theIdIsTheIdOfTheCleanCopy` and `theIdIsTheIdOfTheCleanCopyInARepositoryWithoutACommit` (both run `scripts/clean-copy.sh` on the same tree), `aNestedRepositoryGivesStatus2InBothForms`, `outsideARepositoryTheGuardGivesStatus2`, `theScratchFolderIsMadeUnderTheTemporaryFolderOfTheCallerAndRemoved`. T8, the two forms and the refusals (`ReleaseGuardTests`): `theReportPrintsTheIdAndThreeLinesThatHold`, `theReportSaysWhyAConditionDoesNotHoldAndStillExitsWithZero`, `withAllFourConditionsTheGuardPrintsNothingAndExitsWithZero`, `onlyTheReleaseGuardTakesAnArgument`; the id: `anIdThatIsNotTheIdOfTheTreeIsRefused`, `aPrefixOfTheIdIsRefused`, `theIdWithAnythingMoreOrInCapitalLettersOrEmptyIsRefused`, `theRightIdAfterAFileChangedIsRefused`; the Xcode: `anXcodeThatIsNot27IsRefused`, `everyXcode27IsAccepted`, `anXcodebuildThatFailsOrPrintsNothingIsRefused`, `anXcodebuildThatCannotBeRunGivesStatus2`; the settings: `noSettingsFileIsRefusedAndTheKeyFileWithIt`, `aSettingsFileThatIsAFolderIsRefused`, `aSettingsFileThatIsASymbolicLinkIsRefusedAndNotOpened`, `aKeyThatIsMissingIsRefused`, `aKeyWithoutAValueIsRefused`, `aKeyWrittenTwiceIsRefused`, `aKeyWithAConditionIsRefused`, `aKeyWithAReferenceIsRefused`, `aKeyThatIsNoPlainLineIsRefused` (each for the four keys), `commentsEmptyLinesAndOtherKeysDoNotMatter`, `theValuesAreReadAsTheScriptReadsThem`, `theExampleFileIsRefusedForEachOfTheFourKeys`; the key file: `noKeyFileIsRefused`, `aKeyFileThatTheGroupCanUseIsRefused`, `aKeyFileThatOthersCanUseIsRefused`, `aKeyFileThatIsASymbolicLinkIsRefused`, `aKeyFileThatItsOwnerCannotReadIsRefused`, `aKeyFileThatIsAFolderIsRefused`, `aKeyFileThatOnlyItsOwnerCanReadPasses`, `theKeyFileIsLookedForInTheHomeOfTheCaller`, `aKeyIDWithASlashIsRefused`; `severalReasonsAreAllPrinted`; `noOutputHoldsAValueOfTheSettingsFileOrOfTheKeyFile`. `LintCommandTests`: `theToolHasTheCommandsOfTheSpec`, `theMakefileRunsEveryCommandOfTheToolButTheReleaseGuard`. A key file that belongs to another user has no test: a test cannot make one. By hand by QA: on the repository the id of the report form is the id that `make clean-check` prints, the command leaves `git status` and `git count-objects -v` as they were, and the id follows a new file and goes back when it is removed; QA reads the code: the path of the key file goes only into `lstat`, and no message is made from a value of the settings file. T9, by hand by QA: the steps of the ticket (`make testflight` prints the plan with the id of `make clean-check`, exits with 0, leaves `git status`, `~/Library/Developer/Xcode/Archives/` and `$TMPDIR` as they were, and lists a new file with another id); QA reads `scripts/testflight.sh` against the five steps, "Secrets and signing material" and the export options, and the recipe of the `Makefile`. T9, `scripts/testflight-tests.sh`, run by hand, on a stand-in repository with a fake `swift`, a fake `xcodebuild` that uploads nothing, a stand-in home and key file, and the real `clam-checks` or a fake guard: the plan, `thePlanPrintsTheBranchTheCommitTheFilesTheIdAndTheThreeConditions`, `thePlanOfACleanTreeSaysNoneAndADetachedHeadSaysSo`, `thePlanIdIsTheIdOfTheCleanCopyAndFollowsAChange`, `thePlanBuildsNothingAndLeavesTheTreeTheIndexAndTmpdirAsTheyWere`, `thePlanSaysWhenAConditionDoesNotHoldAndStillExitsWithZero`, `thePlanExitsWith2WhenTheGuardCannotTell`, `thePlanAndTheCopyIgnoreTheGitVariablesOfTheCaller`, `aSecondArgumentIsRefused`; step 1, `aWrongIdStopsAtTheGuardBeforeAnythingIsBuilt`, `anEmptyIdIsRefusedByTheGuard`, `aGuardThatPassesWithOutputStopsTheDelivery`, `aGuardThatCannotTellStopsTheDeliveryWithItsStatus`, `aToolThatDoesNotBuildStopsTheDelivery`, `theScriptRefusesAKeyThatIsMissing`, `theScriptRefusesAKeyWrittenTwice`, `theScriptRefusesAKeyWithoutAValue`, `theScriptRefusesAKeyWithACondition`, `theScriptRefusesAKeyThatIsNoPlainLine`, `theScriptRefusesAReferenceWithParentheses`, `theScriptRefusesAReferenceWithBraces`, `theScriptRefusesACommentAfterTheValue`, `theScriptRefusesAControlCharacter`, `theScriptRefusesAKeyIDWithASlash`, `theScriptRefusesABundleIDWrittenTwice`, `theScriptRefusesABundleIDWithAReference`, `theScriptRefusesASettingsFileThatIsASymbolicLink`, `theScriptRefusesASettingsFileWithANulByte`, `theScriptReadsTheLinesTheGuardAccepts`, `theKeyFileMustStillBeAFileOfItsOwn`; step 2, `aCopyWhoseIdIsNotTheConfirmedIdStopsAndIsKept`, `aSettingsFileThatGitDoesNotIgnoreStopsTheDeliveryBeforeTheChecks`, `aFailedCheckInTheCopyStopsBeforeTheArchiveAndKeepsTheCopy`, `makeCheckRunsInTheCopyWithTheReducedEnvironment`; step 3, `theArchiveIsReleaseForADeviceFromTheCopyWithTheUTCTimeAndTheValues`, `aValueWithADollarReachesTheBuildAsItIsWritten`, `aFailedArchiveStopsBeforeTheUploadAndKeepsTheCopy`, `anArchiveWithAnotherBuildNumberIsNotUploaded`; step 4, `theUploadGetsTheKeyByItsPathAndTheOptionsOfTheSpec`, `aFailedUploadKeepsTheCopyAndPrintsItsPath`; step 5 and the whole run, `aSuccessPrintsTheBuildNumberTheCommitAndTheIdAndRemovesTheCopy`, `noProcessOfTheDeliveryReadsTheKeyFile` (the plan and the delivery under `sandbox-exec`, which kills a process that reads the stand-in key file; the test finds in the output no notice of bash for a process killed by SIGKILL (`<pid> Killed: 9`) and no `(exit 137)` of a failed step, both matched whole so that no id, path or build number with the digits 137 matches, and no denial that names the key file in the kernel's sandbox lines of the unified log, where a control file denied by the same profile shows up), `theMakefilePassesConfirmAsItsOneArgumentAndNothingElse`, `nothingElseCallsTheDeliveryAndTheScriptDoesNotTrace`. Nobody runs the delivery itself before C11 |
| C11 | A delivery puts a build into TestFlight; Clam installs from there and shows its screen | T9 | by hand, kyukhin and the dispatcher, see below. T9: the four steps on the working tree of T9 before its commit; the result is the section "Check by kyukhin on device" of `docs/qa/0059.md` |
| C12 | The clean copy holds every tracked file and every new file git does not ignore, with their current content, and no ignored file. `make clean-check` leaves the working tree and its index as they were. When a check fails in the copy, it exits with an error, keeps the copy and prints its path | T7 | by hand by QA: with an ignored file and a new unformatted Swift file in the tree, run the command, look into the kept copy and compare `git status` before and after. Details: the copy is made from git's own list (a temporary index and a temporary object folder, the working tree and its index untouched), holds a tracked file that `.gitignore` also matches, no deleted file, a link as a link and an executable file as executable, and its tree is the printed snapshot id; a failed check exits with an error, keeps the copy and prints its path last (after it `make` adds its own error line). Read the scripts: each removes only the folder it made, and a failing step stops it |
| C13 | The project has the settings of "Project settings". The app target and both modules compile in Swift language mode 6, and a compiler warning fails the build. The deployment target is iOS 26.0; the app is for the iPhone only and portrait only; its bundle id is `com.kyukhin.clam` unless `Config/Local.xcconfig` sets `CLAM_BUNDLE_ID`; its version is `0.1.0`. The Info.plist of the built app has a launch screen key and `ITSAppUsesNonExemptEncryption` = `NO`, no background mode and no usage description; the app has no entitlements file. Release is signed manually, with the identity "Apple Distribution" and the profile named by `CLAM_RELEASE_PROFILE`; a Debug build for the simulator needs no signing and no `Config/Local.xcconfig`. `Config/Local.xcconfig.example` explains the five keys. A source file added under `App/` or `UITests/` needs no project edit. Unit tests use Swift Testing, UI tests XCUITest | T2, T3, T10 | by hand by QA: `Package.swift`, the xcconfig files and the project file read against "Project settings"; `xcodebuild -showBuildSettings` for Debug and for Release; `plutil -p` on the Info.plist of the built app; `sips` on the PNG of the icon (1024 by 1024, no alpha channel); an unused variable in a module fails `make test` (T2), and one in the app target fails `make build`; a Swift file added under `App/` is compiled without a project edit. T3's part is `Clam.xcodeproj`, `App/`, `UITests/` and `Config/`; the UI tests use XCUITest. T2's part: `swift package --package-path Packages/ClamKit dump-package` shows the two modules, no dependency and the platform iOS 26; the tests of both modules use Swift Testing. T10's part: `PRODUCT_BUNDLE_IDENTIFIER` of the target `Clam` is `com.kyukhin.clam` in the build settings of Debug and of Release and follows `CLAM_BUNDLE_ID` given on the command line; `CFBundleIdentifier` is `com.kyukhin.clam` in the Info.plist of the built app and of the archived app |
| C14 | `whitespace` has an exception only for a file that Xcode writes in its own format: one path pattern and one rule each. `*.pbxproj` and `Info.plist` are exempt from W2 and `*.xcstrings` from W5; any other exception is listed in "Checks". Every other rule still holds for an exempt file, and a file written by hand has no exception. `make lint` passes on the repository | T2, T3 | tool tests: for each exception, the exempt path passes its rule and still fails another rule, and a path that only resembles the pattern fails; `make lint` on the repository. T2, `*.xcstrings` and W5 (`WhitespaceRuleTests`): `w5ExemptCatalogs`, `aCatalogWithALineFeedAtTheEndPasses`, `exemptionOfW5LeavesW1InACatalog`, `exemptionOfW5LeavesW1OnTheLastLineOfACatalogWithoutLineFeed`, `exemptionOfW5LeavesTheOtherRulesInACatalog`, `w5PathsThatAreNotExempt`. T3, `*.pbxproj` and W2 (`WhitespaceRuleTests`): `w2ExemptProjectFiles`, `w2PathsThatLookLikeAProjectFile`, `exemptionOfW2LeavesW1InAProjectFile`, `exemptionOfW2LeavesTheOtherRulesInAProjectFile`; T3, `Info.plist` and W2 (`WhitespaceRuleTests`): `w2ExemptInfoPlists`, `w2PathsThatLookLikeAnInfoPlist`, `exemptionOfW2LeavesW1InAnInfoPlist`, `exemptionOfW2LeavesTheOtherRulesInAnInfoPlist`; by hand by QA: remove an exception and see its tests and `make lint` fail |

C11, by hand, after K2 to K5, K7 and K8 (K6 and the first part of K1 are
done; the second part of K1 is not needed), on the tree of the task that adds
the delivery, before its commit:

1. kyukhin tells the dispatcher to ship a build. The agent session asks for
   permission before the command with `CONFIRM`; kyukhin allows the one run.
   The command prints a build number.
2. kyukhin opens App Store Connect → the app → TestFlight and sees a build
   with that number.
3. On the iPhone: open TestFlight, install that build of Clam and open Clam.
4. Turn on airplane mode, close Clam in the app switcher and open it again.

Expected: the session asks before the upload; if it does not, K8 is not done.
No permission prompt on the phone at any moment. The screen shows `Clam`,
`Version 0.1.0` and `Build N`, where N is the number from step 1. In airplane
mode the screen is the same.

## Open questions

Questions 1 to 4 of the first draft are closed:

1. **The bundle id:** `com.kyukhin.clam`: the name by kyukhin's answer of
   2026-11-27, the lower case by kyukhin's decision of 2026-11-30.
2. **Where builds and checks are made:** on kyukhin's Mac; GitHub runs the
   checks that need no secrets as a second line that does not block a merge;
   by kyukhin's two answers of 2026-11-27.
3. **When a build goes to TestFlight:** only on request; not answered,
   accepted by default on 2026-11-27. Asked again at stage 5 of `v0.1.0`,
   "The position is never lost".
4. **kyukhin's iPhone:** an iPhone 16 with a current iOS, by kyukhin's answer
   of 2026-11-27; the minimum iOS 26.0 stands.

Question 5 is closed with option (a), by kyukhin's "yes" of 2026-11-27:

5. **Which tree a delivery may ship.** The first draft shipped only `master`.
   CLAUDE.md puts kyukhin's check on the phone before the commit of a task, so
   with that rule no task could be checked on the phone before its merge.
   Options: (a) any tree that passed every check in a clean copy, a task that
   is not committed yet included, each time on kyukhin's word; TestFlight then
   also holds builds of work that is not merged, visible to kyukhin only;
   (b) only `master`: the check on the phone moves after the merge, which
   changes the order in CLAUDE.md, and a failed check is fixed by a second
   pull request; (c) only `master` for TestFlight, and a task is checked from a
   build installed over a cable: no waiting for Apple, but it needs a
   development certificate and profile next to the distribution ones and the
   phone at the Mac. Recommendation: (a); (c) can be added by a later spec.
   By default: (a), and the spec is written for it.

## History
- 2026-11-27: first draft.
- 2026-11-27: kyukhin's answers to the four open questions recorded under
  "Decisions". The spec stays in `draft` until the architect reworks the build,
  check and delivery parts for local runs.
- 2026-11-27: reworked after kyukhin's answers. Checks and delivery moved to
  kyukhin's Mac: `make check`, `make clean-check` and `make testflight`, with
  the sections "The clean copy" and "What the Mac does not prove". GitHub
  Actions became a second line that does not block a merge and holds no
  secret; the `testflight` environment, the delivery workflow and the GitHub
  secrets are gone. The API key moved to `~/.appstoreconnect/private_keys/`
  and needs the access Developer, not App Manager; the certificate is no
  longer exported. The bundle id is `com.kyukhin.Clam`. `compat` is kept as a
  GitHub job only. A delivery ships the tree it is run in, not only `master`
  (open question 5), and is confirmed with a snapshot id. K1 now says to keep
  an Xcode 26.x; K6 lost its secrets and got the Actions settings; K8 is new.
  The check tool got the release guard. Criteria C1, C4, C9, C10 and C11 are
  rewritten, C12 is new. Open questions 1 to 4 are closed. ADR-0002 is
  accepted. The spec stays in `draft`.
- 2026-11-27: approved by kyukhin: "yes. everything as in LibreDict", in answer
  to three questions: whether the spec is approved as it is, with the caveat
  that a part of the checks moves to E-03; whether a delivery may ship any
  tree that passed every check in a clean copy; whether the dispatcher sets up
  the GitHub settings. Open question 5 is closed with (a). The GitHub settings
  follow LibreDict's and are in place (see "Decisions"). Still to be done by
  the architect, without a change of the app's behavior: the text of K6 and
  C9, and the seam with E-03.
- 2026-11-27: aligned by the architect with what was decided after the rework.
  The status stays `approved`: the edits follow kyukhin's decisions and the
  caveat of the approval. Beyond those decisions nothing changes in what
  kyukhin sees on the phone, runs on the Mac or reads on GitHub.
  - The seam with E-03 (its section "What moves from E-01 to E-03"). E-03
    creates the `Makefile`, the check tool with `language` and
    `tracked-files`, `.gitignore` and the workflow with the job `check`; this
    spec now says what it adds to them. Changed: "Read first", the first
    sentence of "Why", the "Was" column of "On the Mac and on GitHub",
    "Layout", "Commands", "Checks", "Checks on GitHub", one sentence of "The
    clean copy" and of "Secrets and signing material", "Not in E-01". Four
    entries of "Decisions" are new, and the entry about the GitHub settings
    says that K6 and C9 are aligned. C6 and C8 moved to E-03 whole (C1 and
    C3 there), and the permissions, the secrets, the pinned checkout and the
    repository settings of C9 (C7 and C8 there). The rows keep their numbers.
  - K6 is recorded as done, with the settings in force. C9 no longer names a
    linear-history rule. A fork run waits for kyukhin's approval only when it
    is the first run of a first-time contributor, not every time.
  - A red job. C9 said that a red job returns the task to the developer and
    that the dispatcher sees both jobs green before it asks to merge. It now
    follows the decision of this spec: the dispatcher names the job in the
    report, kyukhin decides, and nobody waits for a run.
  - K1 is needed before the first task of this epic, not before E-03.
  - The architect is named among those who never run the delivery with
    `CONFIRM`.
  - New details, all the architect's: the command names `boundaries`,
    `dependencies` and `release-guard`; `make lint` keeps running every step
    after a failure (C4); which paths `boundaries` and `dependencies` read
    and where their fixtures live; the exceptions of `whitespace` for files
    that Xcode writes; the formatter covers the sources of the tool; the time
    limits of the two jobs, 30 and 20 minutes; no path filter in
    `.coderabbit.yaml`.
- 2026-11-28 and 2026-11-29: the plan and the tasks moved from files of the
  repository to GitHub, on kyukhin's words of 2026-11-28: "This does not fit,
  it is all wrong. We must work by milestones, epics and tasks in them." The
  milestones are named as versions, on kyukhin's words of the same day: "The
  milestones must be named as versions, plus a wishlist with what is not
  sorted yet. We start with version 0.1." A milestone is a release to the App
  Store, on kyukhin's words of 2026-11-29: "No. Milestones are releases to
  the App Store, redo it." The first release is `v0.1.0`, and the milestones
  M0 to M5 of the roadmap are its stages 1 to 6: M0 is stage 1, "Skeleton",
  M2 is stage 3, "Telegram reads", and M4 is stage 5, "The position is never
  lost". References are updated, with no change of behavior or design; the
  status stays `approved`. The header names the epic issue, #6, and the
  milestone by its version, and says "Tickets"; the column of the test plan
  is "Ticket". "Read first", "Why" and "The clean copy" name stage 1 of
  `v0.1.0`; its text in the description of the milestone on GitHub is what
  the roadmap said about M0. "Not in E-01" names stage 3 for TDLib, and the
  closed open question 3 names stage 5. "What kyukhin does by hand, once"
  names the issues of K1 to K5, K7 and K8. The entry of "Decisions" that
  cites the roadmap keeps its wording, "M0" included; those words of kyukhin
  are now in the epic issue of E-03, #8.
- 2026-11-29: facts about the Mac corrected by the architect, from the
  follow-ups issue of E-03, #46, before this epic is cut into tickets. The
  status stays `approved`: no decision changes, and nothing changes in what
  the app shows, in the commands or in the jobs.
  - K1 has two parts. The first, macOS 26.6 or later and Xcode 27.x
    selected, is done: the Mac runs macOS 26.7.3 (K1 said 26.5.2) and Xcode
    27.2. The second, an Xcode 26.x next to it, is needed before E-09 and
    not for this epic; that it serves E-09 was said before. The advice to
    rename the old `Xcode.app` is gone: on 2026-11-29 the App Store updated
    the renamed copy in place (#40). K1 says instead that the copy is the
    `.xip` from developer.apple.com. The sentence about the tool of E-03 and
    Xcode 26.4 is gone: the Mac has no Xcode 26.
  - C11 and the list of kyukhin's steps name the parts of K1.
  - "Commands" says which Xcode is selected and what was read about the
    simulators with it. "Checks on GitHub" points to E-03 for the Xcode of
    the tool. "TestFlight delivery": the options of `xcodebuild` and the
    folder of `altool` were read again with Xcode 27.2.
  - One more entry in "Decisions", for the above.
  - Not changed here: K6. The parameter of the ruleset of `master` that #46
    names, `require_extra_approval_for_unattributed_changes`, is in the
    table that K6 points to, in the E-03 spec, "GitHub settings".
- 2026-11-29: cut into the tickets T1 to T9 by the architect; the column
  "Ticket" of the test plan holds their names, and two paragraphs above the
  table say what each ticket is and which ticket proves which part of a row
  with two. T6, the boundary check, is cut after kyukhin's answer to
  ADR-0006. The status stays `approved`: the details below are the
  architect's, and none changes what the app shows, what a command does for
  kyukhin or the architecture.
  - The test plan: new rows C13 (the project settings) and C14 (the
    exceptions of `whitespace`). "Project settings" and "Checks" said it,
    and no row proved it.
  - Corrected: "Checks" said that every new command reads only files of the
    checked set. `release-guard` reads `Config/Local.xcconfig`, which git
    ignores, and looks at the key file; the sentence now holds for
    `boundaries` and `dependencies`. A refusal of `release-guard` that is
    about no file has no path in its line.
  - "Checks": what `dependencies` counts as a dependency and how a line of
    `Config/allowed-dependencies.txt` names one. A binary target counts:
    TDLib will be one (ADR-0001). The exception of `whitespace` for a String
    Catalog, read from Xcode 27.2's own tool. Each task adds the exceptions
    for the files it creates; the text said one task.
  - "Commands": the build output goes under `DerivedData/` of the tree; the
    commands print the version of their Xcode; `swift format` reads the
    Swift files of the checked set, and its defaults already pass on the
    tool; what was read on the Mac about a test on the simulator, a build
    for a device and warnings as errors.
  - "The clean copy" and "TestFlight delivery": the snapshot id is the id of
    the git tree of the copy; `make clean-check` prints it; a delivery stops
    if its copy does not have the confirmed id; the four values of
    `Config/Local.xcconfig` are plain `KEY = value` lines.
  - "Project settings": where the version and the build number of a build
    that is no delivery are set.
  - One more entry in "Decisions", for the above.
- 2026-11-30: T1 (#52) implemented. A small detail of the implementation, none
  of it visible on the phone, on the Mac or on GitHub beyond the spec: `make lint`
  and `make format` run `swift format` through `scripts/swift-format.sh`, which
  takes the Swift files from git's list (`git ls-files -z`), skips a path that
  is deleted on disk or lies on or below a symbolic link, and passes the names
  to `swift format` with NUL separators. In `make lint` the formatter runs
  before the build of the tool, so it reports even when the tool does not
  build. `.swift-format` is the output of `swift format dump-configuration` of
  Xcode 27.2 (6.4.4), with no rule changed. `make format` on the tool's
  sources rewrites no file. The cell "Proved by" of C4 names the two cases
  that the ticket proves by hand besides the first one.
- 2026-11-30: T2 (#53) implemented: `Packages/ClamKit` with `Localization` and
  `FeatureAbout`, `make test`, and the exception of `whitespace` for
  `*.xcstrings` and W5. Small details of the implementation, none visible on the
  phone beyond the spec: the missing-value rule of the version model and the
  look of the screen (see "Layout"); the simulator script and `make test` (see
  "Commands"); the exception in "Checks". The cells "Proved by" of C2, C13 and
  C14 name the tests of T2.
- 2026-11-30: T3 (#54) implemented: `Clam.xcodeproj`, `App/`, `UITests/`,
  `Config/`, `make build`, `make ui-test` and `make archive`, the longer time
  limit of the job `check`, and the exception of `whitespace` for `*.pbxproj`
  and W2. Small details of the implementation, none visible on the phone beyond
  the spec:
  - the project file is written by hand in the format `objectVersion = 77` with
    synchronized folders; `LastUpgradeCheck` is `2700`;
  - the three commands are the scripts `scripts/build.sh`, `scripts/ui-test.sh`
    and `scripts/archive.sh`, each printing `xcodebuild -version` first; `build`
    and `ui-test` share the derived data `DerivedData/Clam`, `archive` has
    `DerivedData/Clam-archive` and the archive `DerivedData/Clam.xcarchive`;
  - `ui-test.sh` boots the simulator itself, waits for it (`simctl bootstatus`)
    and shuts it down at the end if it was shut down before the run, so the run
    leaves no simulator booted (the boot and the wait are best effort, see the
    entry about pull request #70 below);
  - the UI test writes the three accessibility identifiers as literals: it is a
    black box, and a changed identifier fails it;
  - `LM_SKIP_METADATA_EXTRACTION = YES` in `Config/Base.xcconfig`: the app has no
    App Intents, and the extraction tool printed a warning about it;
  - the cells "Proved by" of C1, C3, C13 and C14 name the proof of T3.
- 2026-11-30: T3 (#54) returned from QA (finding B1 of `docs/qa/0054.md`): the
  Info.plist as Xcode's plist editor and `plutil` write it is indented with
  tabs, so it fails W2, and the entry above that said it needs no exception was
  wrong. Added: `Info.plist` (the file name, at any depth) is exempt from W2,
  one pattern and one rule, with four tool tests; "Checks" and the row C14 say
  so. `App/Info.plist` is stored in the tab-indented form that `plutil -convert
  xml1` writes, with the same keys and values, so that the first save by Xcode
  or `plutil` changes only what was edited. The `CHANGELOG.md` line stands under
  `### Added`, as Keep a Changelog groups its lines. A small detail; nothing
  visible on the phone, on the Mac or on GitHub changed.
- 2026-11-30: T3 (#54), after its pull request (#70): the job `check` on GitHub
  failed in `scripts/ui-test.sh`, where `simctl bootstatus` crashed inside
  CoreSimulator on the runner's image (Xcode 27.1) and the script exited before
  `xcodebuild` started. The boot and the wait of `ui-test.sh` are now best
  effort: a failure of `simctl boot`, `simctl bootstatus` (three tries) or of
  the list of booted simulators is a warning on standard error and the run
  goes on, because `xcodebuild` boots a simulator by itself. The script shuts
  down the simulator on every way out (end, failure, interrupt, termination) if
  it was shut down before the run, never one that was booted before, and exits
  with the status of `xcodebuild`. The comment of the `Makefile` above `build`
  says that `archive` picks no simulator. A small detail; nothing visible on
  the phone, on the Mac or on GitHub changed.
- 2026-11-30 (kyukhin): "8 yes" to "Do you accept the edits of the spec of
  E-01 as corrections, without a new approval? Merging pull request #61 means
  'yes'." The edits are the two entries of 2026-11-29 above: the facts about
  the Mac with K1, and the cut into the tickets T1 to T9 with its details.
  The status stays `approved`. The words are in a comment on #6; the line is
  written here at the cut of T6, as #60 asks.
- 2026-11-30: kyukhin accepted ADR-0006 ("Option A fits": only the test
  target of a skin may use that skin), and the architect cut T6, the boundary
  check. The status stays `approved`: the exception is kyukhin's decision,
  and the rest are details of a check, none of which changes what the app
  shows, what a command does for kyukhin or the architecture.
  - The header names T6 with the other tickets and no longer says that it is
    not cut; the paragraph of the tickets in "Test plan" says when it was cut
    and that it is worked after T5. A note that something waits for kyukhin
    is the state of the plan, which GitHub holds, and has no place in this
    file. By the same rule the row "Specs" of OVERVIEW no longer says that
    the follow-up T5 of E-03 waits for kyukhin; the spec of E-03 keeps that
    fact. The header also names T10 (#73), the ticket for the bundle id that
    the dispatcher cut on 2026-11-30; its text comes with that ticket.
  - "Checks": the new paragraph "What `boundaries` holds". Six details in it
    are the architect's:
    - the layer table is one Swift file of the tool;
    - of the column "Frameworks" of ADR-0002 the check holds the entries
      that say "never" and CarPlay, and not "Contract: Foundation" or
      "Sources: Foundation and the source's own libraries";
    - the UI tests are held to rules 1, 2 and 6 only, so an `import CarPlay`
      there is not reported;
    - the check does not read what the targets of the Xcode project link;
    - a target whose name fits no row fails;
    - a module can be marked as made for tests: no other target may use it,
      and every test target may. No row has the mark yet; #60 asks for it,
      for the `ContractSuite` of ADR-0003, a proposal in pull request #74.

    The second, the third and the fourth make the check hold less than a
    literal reading of ADR-0002; the paragraph says so in each place.
  - The sentence about what the two checks read is split. `dependencies` no
    longer names `App/` and `UITests/`, which it does not read (#56);
    `boundaries` no longer names the Xcode project and the manifest of the
    tool.
  - The row C5 names the cases that follow: the two for test targets, the
    target without a row, the module made for tests, and what passes. Its
    cell "Proved by" says which cases run on stored fixture packages and
    which on text that the test gives.
  - "Rows with more than one ticket", C1: T3 proves the steps that exist
    when it is worked; T5 and T6 add their commands to `lint` later and prove
    them under C7 and C5 (review of pull request #61, #60).
  - One more entry in "Decisions", next to the one of ADR-0002.
  - QA read the cut the same day (`docs/qa/0006.md`); what the mark means for
    a test target, the three places where the check holds less, and the
    cell of C5 were made plain after its notes.
- 2026-11-30 (kyukhin): "24 ok, 25 ok, 26 ok", to three questions about the
  pull requests #76 and #70; the words are in a comment on #6. 24: the three
  details of the entry above that make `boundaries` hold less than a literal
  reading of ADR-0002 are accepted as corrections, without a new approval:
  of the column "Frameworks" only the entries that say "never" and CarPlay
  are held; the UI tests are held to rules 1, 2 and 6; the check does not
  read what the targets of the Xcode project link. The status stays
  `approved`. 25: the mark for a module made for tests is built now, in T6
  (#75), before ADR-0003 is accepted. 26 is about a push and not about this
  spec.
- 2026-11-30: T10 (#73) implemented: the bundle id is `com.kyukhin.clam`, in
  lower case, on kyukhin's words of 2026-11-30 about it: "I like the
  lowercase one better." It was `com.kyukhin.Clam`. The value changed in
  `Config/Base.xcconfig`, in K2, in "Project settings", in the table of
  "Secrets and signing material", in the row C13 and in the closed open
  question 1. "Decisions" has a new entry, and its entry of 2026-11-27 points
  to it. The line of 2026-11-27 in this list keeps the id of its day. The
  test plan names T10, and the cell "Proved by" of C13 its proof. Nothing
  else changed: the name `Clam`, the target, the scheme, the modules and the
  setting `CLAM_BUNDLE_ID` are as they were. No App ID, profile or build
  existed with the capital letter. The status stays `approved`: the edit is
  kyukhin's own decision, applied as given.
- 2026-11-30: T4 (#55) implemented: the job `compat` is in
  `.github/workflows/ci.yml`, on `macos-26`, whose default Xcode is 26.6 (the
  readme of the image 20261123.0526.1), with the single command
  `make build test` and a limit of 20 minutes. Both jobs upload
  `DerivedData/*.xcresult` as an artifact after a failure, with
  `actions/upload-artifact` v7.0.2 pinned to its commit. The cell "Proved by"
  of C9 names the proof of T4; the two jobs on the pull request of T4 are read
  by the dispatcher and are not in the cell yet. The two time limits stay the
  first numbers: the first runs have not been read, and the ticket takes the
  new numbers, with a line here, if a job took more than half of its limit.
  The status stays `approved`.
- 2026-12-01: T5 (#56) implemented: the command `dependencies` is in the tool
  and in `CHECKS` of the `Makefile`, `Config/allowed-dependencies.txt` exists
  with comment lines and no entry, and the cell "Proved by" of C7 names the
  tests. Small details of "Design" that the code settled, none of which
  changes what the paragraph "What `dependencies` counts" says:
  - A manifest is read with `swift package dump-package` and a scratch folder
    under the temporary folder, which is removed after the run. The path of a
    package named by a path comes out of that command absolute and folded; the
    check folds the path of a project's local package the same way, against the
    folder that holds the project.
  - A package that a manifest names by `url:` with a path or a `file:` URL
    (SwiftPM reads it as a local location) is treated like a package named by a
    path: it fails when the path leads outside the repository, and is no
    dependency when it lies inside.
  - A dependency of a kind that the tool does not know, and a manifest or a
    project file that cannot be read, give exit status 2. The violations found
    in the other files are still printed, as for a file of the set that cannot
    be read (E-03, "The check tool").
  - For a path that leads outside, the message gives the path from the folder
    of the manifest, which is what `dump-package` leaves of the declaration;
    when that path climbs at least as many folders as the manifest folder is
    deep, the message gives the absolute path instead. `dump-package` hands
    back an absolute path whether the declaration was absolute or relative, so
    such a path is almost always an absolute declaration; a relative
    declaration that climbs that far is shown absolute too.
  - `swift package` runs with its own temporary folder inside the scratch
    folder, so that the lock file and the folder it makes for each manifest are
    removed with it and nothing stays in the `TMPDIR` of the caller (QA of
    #56, N1).
  The status stays `approved`.
- 2026-12-01: T7 (#57) implemented: `make clean-check`, with the scripts
  `scripts/clean-copy.sh` (makes the copy, prints its path and the snapshot id,
  runs no check and removes nothing of the user's) and `scripts/clean-check.sh`
  (runs `make check` in the copy with the reduced environment and removes the
  folder after a success). Small details of the implementation, none visible on
  the phone beyond the spec:
  - the copy is made from a temporary index (a copy of the real one, `git add
    -A` into it) and a temporary object folder that sees the real ones; the
    files are written with `git checkout-index`, indexed again in the copy by
    their paths (`git update-index --add`, so that no ignore rule drops a file
    of the list) and committed with a fixed identity and no configuration of
    the user or of the system; the script stops if the tree of the copy is not
    the tree of the working tree;
  - a tree that holds a submodule or a nested git repository has no clean copy:
    the script stops and says so;
  - `make` prints its own error line after the script on a failed check, so the
    path of the kept copy is the last line of the script and not of `make`.
  The cells "Proved by" of C1 and C12 name the proof of T7. The status stays
  `approved`.
- 2026-12-01: T6 (#75) implemented: the command `boundaries` is in the tool and
  in `CHECKS` of the `Makefile` after `dependencies`, `LayerTable.swift` holds
  the nine rows of ADR-0002 and the three exceptions for tests, and the cell
  "Proved by" of C5 names the tests. Small details of "Design" that the code
  settled, none of which changes what the paragraph "What `boundaries` holds"
  says:
  - A row also holds, for the message only, the rule of ADR-0002 behind a refusal
    that has one (rule 5 for a Core or a source module that imports
    `Localization`; rule 3 for a `Feature…` and `CarPlayUI` that import each
    other). The layer table of ADR-0002 refuses every import its row does not
    allow, whether the row names a rule for it or not.
  - The sources of a target are found as SwiftPM finds them: its `path`, or a
    folder named like the target in `Sources`, `Source`, `src` or `srcs` (in
    `Tests` first for a test target); `sources` narrows it. `exclude` is not read.
  - A module made for tests is judged by its closure, as a concrete source is: a
    library that depends on it through another module fails too. The app target
    is no test target, so `App/` importing such a module fails.
  - `App/` and `UITests/` are read also when the repository has no `Packages/`.
  - The scan of imports reads a regex literal as code: a quote or a comment sign
    inside one is read as it would be in code. A string literal on one line that is
    not closed ends at the end of its line.
  - `PackageManifest.makeScratchFolder` takes the name of the command for the
    name of the scratch folder.
  - Only files of the checked set are read (QA of #75, B1): the manifests under
    `Packages/`, the Swift files of the targets, `App/` and `UITests/` come from
    git's list. A package that a manifest names by a path is read, to follow the
    closure into it, only when its `Package.swift` is in that list; one that git
    ignores, or that does not exist, is no package for the closure. So
    `boundaries` runs the code of no ignored file, and `make check` and `make
    clean-check` agree.
  - A message says "the UI tests import" and "re-export", not "imports" and
    "re-exports".
  The status stays `approved`.
- 2026-12-01: T8 (#58) implemented: the command `release-guard` of the check
  tool, which `make lint` does not run, and the snapshot id of a tree. Small
  details of the implementation, none visible on the phone beyond the spec, in
  a new paragraph of "TestFlight delivery": the two forms of the command and
  their lines, the cases of exit status 2, how a line of the settings file is
  read and the three kinds of line that fail besides those the spec names, and
  a key id with a slash. The id is made as the clean copy makes it, with a
  temporary index and a temporary object folder; the tests compare it with the
  id that `scripts/clean-copy.sh` prints for the same tree. The test of
  `LintCommandTests` that ties the `Makefile` to the tool is now
  `theMakefileRunsEveryCommandOfTheToolButTheReleaseGuard`. The cell "Proved
  by" of C10 names the tests of T8. The status stays `approved`.
- 2026-12-01: T8 (#58), review of pull request #86, two fixes of the paragraph
  of the release guard in "TestFlight delivery", both small details of the
  implementation. The report form exits with 2, after its lines, when
  `xcodebuild` cannot be run and a line says `unknown`; the paragraph had said
  that every report exits with 0, and the code and the test already did what it
  says now. The settings file is opened without following a symbolic link, and a
  symbolic link fails with a line that names it: a settings path that points at
  the key file must not reach it, since the spec forbids opening or reading that
  file. The cell "Proved by" of C10 names the new test. The status stays
  `approved`.
- 2026-12-01: T11 (#84) implemented: `dependencies` reads the manifest of
  every package of the repository that the project file or a read manifest
  names by a path, and fails on a package named so that has no
  `Package.swift` in the checked set, on a version-specific manifest and on
  a manifest or a project file that is a symbolic link. kyukhin, 2026-12-01,
  in a comment on #6: "37 yes, 38 ok", to two questions; 38: a ticket of its
  own closes the two gaps of the check that QA of T5 and the review of pull
  request #82 found (`docs/qa/0056.md`, N2 and N3). Changed in "Checks": the
  first paragraph, item 2, the paragraph about what is read on the
  repository, one sentence of "What `dependencies` counts", and the new
  paragraph "Which manifests `dependencies` reads". "Decisions" has two new
  entries; the row C7 and the two paragraphs above the table name T11. The
  status stays `approved`: the check became stricter, and nothing changes in
  what the app shows, in what a command does for kyukhin or in the
  architecture.
- 2026-12-02: T9 (#59) implemented: `make testflight` and
  `scripts/testflight.sh`, the plan and the delivery. Small details of the
  implementation, none visible on the phone beyond the spec, in a new
  paragraph of "TestFlight delivery": how the recipe hands `CONFIRM` to the
  script; the exit statuses of the plan; the temporary folder of the build of
  the check tool; which `GIT_*` variables the script
  unsets; that the script reads `Config/Local.xcconfig` again after the guard,
  by the rule of the guard, `CLAM_BUNDLE_ID` included, and refuses a NUL byte
  in it; the reduced environment of the archive and of the upload; the
  doubling of every `$` of a value passed as a build setting, because
  `xcodebuild` expands a bare `$NAME` that the guard lets through (QA of #58,
  N1); the name of the archive; the bundle id and the build number read back
  from the archive; the export options written with `plutil`. The tests of
  the script, `scripts/testflight-tests.sh`, run by hand with stand-ins and
  fakes; the cells "Proved by" of C10 and C11 name them and the check on the
  phone. The status stays `approved`.
- 2026-12-02: T9 (#59), fix round after QA (`docs/qa/0059.md`, N1 and N7),
  before the first delivery. `noProcessOfTheDeliveryReadsTheKeyFile` also
  fails when a reader of the key file is killed and the script ignores it:
  it looks for a `Killed` line or status 137 in the output and for a denial
  that names the key file in the unified log, with a control file that
  proves the log shows the denials of the run; the cell "Proved by" of C10
  says so. The last line of the plan says that nothing of the app was built
  or uploaded and that only the check tool was built. After Check 2 of QA
  (B1): the test matches the notice `<pid> Killed: 9` and `(exit 137)` whole,
  not any `137`, which ids, paths and build numbers hold; where `log show`
  cannot be run or shows nothing, the failure says so. The status stays
  `approved`.
- 2026-12-02: the last ticket of the epic, T9 (#59), is committed; every
  ticket of the epic is done, so the status moves from `approved` to
  `implemented`. No other change.
- 2026-12-02: a correction of text that the acceptance of ADR-0003 and
  ADR-0004 on that day made stale; no behavior, no check and no code
  changes. "Checks", "What `boundaries` holds": the tool tests compare
  `LayerTable.swift` with the table of ADR-0002, so the table and the data
  of the check change together. Both still hold the nine rows, and the
  paragraph says when each change of the two ADRs reaches both, as ADR-0003,
  ADR-0004 and the spec of E-02 say: `ContractSuite` with E-02, the rule
  about `PositionStore` with E-13, the SQLite wrapper with the epic that
  names it. "A module made for tests" no longer calls ADR-0003 a proposal of
  pull request #74 that is not accepted, and says that the ticket of E-02
  that adds the row of `ContractSuite` to the file, with the mark, adds it
  to the table of ADR-0002 in the same change. The status stays
  `implemented`.
- 2026-12-03: ticket #100 of E-02 added the row of `ContractSuite`, with the
  mark for a module made for tests, to the table of ADR-0002 and to
  `LayerTable.swift`; the logic of the check does not change. "What
  `boundaries` holds" says that both hold ten rows, that the change of
  ADR-0003 has reached them and those of ADR-0004 have not, and what
  `LayerTable.swift` holds besides the rows (it said "the rows of that table
  and nothing else"); its bullet "A module made for tests" says that the row
  of `ContractSuite` is the one row with the mark. The cell "Proved by" of
  C5 follows four renamed tests and names the new stored fixture
  `contract-suite`, and it no longer says that the list of commands of
  `LintCommandTests` holds `boundaries` last: `release-guard` is last there
  since T8 (#58), and `CHECKS` holds `boundaries` last. The status stays
  `implemented`.
- 2026-12-05: follow-up #118 (part of #60): on the `check` job of GitHub the
  first test bundle of `make test` ran while `xcodebuild` was still booting
  the simulator and was starved of CPU for minutes. `scripts/test.sh` now
  boots the simulator and waits for it before `xcodebuild test`, with the
  same lines as `scripts/ui-test.sh`: best effort, three waits, a warning on
  standard error for a failure of `simctl boot`, `simctl bootstatus` or the
  list of booted simulators, and the run goes on. It shuts down a simulator
  that was shut down before the run on every way out (end, failure,
  interrupt, termination), never one that was booted before, and exits with
  the status of `xcodebuild`, which it now waits for instead of replacing
  itself with it. The cell "Proved by" of C2 says how QA proves it. A small
  detail; nothing visible on the phone changed.
- 2026-12-06: small details that the work of E-02 left stale. They come from
  the follow-ups in #60 and #93. Nothing changes in what a check does, in the
  app or in the architecture, and the status stays `implemented`.
  - "What `boundaries` holds" names both changes of ADR-0003 (QA of #100,
    N2).
  - The bullet "The app and the UI tests" said that `App/` may import
    everything. The bullet "A module made for tests" says the opposite for a
    marked module. Since #100 marked `ContractSuite`, the check refuses an
    import of it in `App/`, and the bullet now says so (N6 of
    `docs/qa/0075.md`).
  - The bullet "The Xcode project" names a module made for tests among the
    links that the check does not see. The review of pull request #110 asked
    for this.
  - The paragraph about the order of work says that T11 was merged after T8,
    and the header lists T11 (#84) (QA of #84).
  - The header date `Updated:` is the date of the newest line of this
    "History", whoever adds the line. The lines of #100 (2026-12-03) and #118
    (2026-12-05) did not move it from 2026-12-02. It now says 2026-12-06.
- 2026-12-06: ticket #109 of E-02 (T11) gives the screen the button of the sound
  check, so the test `testScreenHasNoControl` of `AboutScreenUITests` became
  `testScreenHasTheOneButtonOfTheSoundCheckAndNoOtherControl`: the screen has
  one button and no other control. Every UI test launches the app with
  `-ClamOutputVolume 0`. The cell "Proved by" of C3 says so. A small detail;
  the status stays `implemented`.
- 2026-12-08: T4 of E-09 (#98) removed the job `compat` from
  `.github/workflows/ci.yml`, on kyukhin's decision of 2026-12-08 (spec E-09,
  "Decisions"). The job `check` is as it was. Some sentences said that
  `compat` exists, or counted two jobs, two runners or two time limits. They
  now say one job. These are the row "A pull request into `master`" and the
  sentence under that table. They are also the line of `ci.yml` in "Layout"
  and the section "Checks on GitHub: the second line". The table and the last
  paragraph of "What the Mac does not prove" changed too, and so did the
  criterion of C9. The cell "Proved by" of C9 has one new sentence. The
  records, K1 and its sentence about macOS 27 are as they were. The end of
  the Xcode 26.6 rule and what depends on it belong to T5 of E-09, after
  ADR-0007. The status stays `implemented`: no decision of this spec changes
  what the user sees.
- 2026-12-08: T1 of E-09 (#95) changed K4 and the table of "Secrets and
  signing material". Since E-09 the profile of the project is
  `Clam App Store CarPlay` (CP2 of the spec of E-09), and the example file
  names it. A renewal of the profile makes that profile. "Project settings" and C13 describe the app as E-01 left it: they
  say that the app has no entitlements file. The spec of E-09 owns the
  entitlements file and the scene keys of the app from this ticket on. The
  status stays `implemented`: nothing of what this spec decided for the user
  changes.
