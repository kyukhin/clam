# E-04: Open-source basics

> Status: implemented (approved by kyukhin 2026-11-30) · Milestone: v0.1.0 · Epic: #9 · Tickets: #66 (T1), #67 (T2), #68 (T3); the step of kyukhin (H1, H2): #65 · Updated: 2026-12-11

Read first: `docs/architecture/OVERVIEW.md`; `docs/product/PRD.md` §3 (the
promises) and §9 ("The app's own keys"); `docs/specs/E-01-project-skeleton.md`
(approved 2026-11-27), which makes the build, the commands, `Config/` and the
delivery that this epic writes down for a reader, see "The line to E-01";
`docs/specs/E-03-automated-code-review.md` (implemented), whose four checks
every file of this epic passes and whose table of GitHub settings this epic
changes in one row; ADR-0001 (the toolchain and the table of third-party
code).

## Why

The repository `github.com/kyukhin/clam` is public, and its first page
describes something else. `README.md` is the text of the starter kit the
project began from: the roles, the first message to the dispatcher, the
permissions. A reader does not learn from it what Clam promises or how to
build it, and a vulnerability can be reported only in a public issue.

E-04 covers:

- PRD M12 without the About screen, which is E-14: "The repository has the
  MIT license, a README with the four promises and instructions for building
  Clam with one's own keys."
- PRD §3: the wording of the promises "stands … in the repository README",
  and "anyone can build it with their own keys".
- PRD §9, "The app's own keys": the repository never carries keys; whoever
  builds from source uses their own.
- PRD §11: "Clam builds from a clean clone of the repository by the README,
  with one's own keys in a local file." E-04 makes this true for what exists
  in stage 1; "What later epics owe the README" says who keeps it true.
- Stage 1 of `v0.1.0`, "Skeleton", "Done when": "Clam builds from a clean
  clone by the README."
- Invariant 4 of CLAUDE.md: secrets never get into git.
- Spec E-03, "Not in E-03" and "GitHub settings": they leave the security
  policy and private vulnerability reporting to this epic, and kyukhin keeps
  them here (2026-11-30, "Decisions").

E-04 is the third epic of stage 1, after E-03 and E-01. It adds no code, no
command and no check. It writes two documents, and one setting of the
repository on GitHub changes.

## Behavior

The user of this epic is a person who opens the repository: to see what Clam
is, to build it, to report a problem. The app does not change.

### What a reader of the repository sees

"Was" is the repository after E-01.

| | Was | Now |
|---|---|---|
| The first page of the repository | `README.md` describes the starter kit: the roles, the first message to the dispatcher, the permissions, the tuning. Three lines say what Clam is | `README.md` describes Clam: what it is, the four promises, how to build it, where one's own keys go, how to contribute, how to report a vulnerability, the license |
| The license | `LICENSE` in the root, MIT; GitHub names the license of the repository MIT | The same file, not a byte changed. The README says what it covers |
| Building | The commands are in the spec of E-01 and in the OVERVIEW, written for the roles of the project | "Building Clam": what a Mac needs and three commands, from an empty folder to a built app, with no account and no key |
| One's own keys | `Config/Local.xcconfig.example` with its comments (E-01). Nothing says when the file is needed | "Your own keys": what never gets into git, the one local file, when it is needed, and that the keys of Telegram come later |
| A vulnerability | No policy, and private reporting is off: a report is a public issue | `SECURITY.md` says how to report. The tab "Security and quality" of the repository has the button "Report a vulnerability", a report is private, and GitHub shows the policy above its form |
| The kit | Described in the README | Not described in the README. `CLAUDE.md` and `.claude/` are where they were and say what they say |
| The app, the commands, the checks | | Unchanged |

### The README

`README.md` has these nine parts, in this order, and no other. R9 is not this
epic's: #88 adds it (see "What later epics owe the README"). It is at most
150 lines. It has no badge, no screenshot and no image: there is nothing to
show before E-05 and nothing to link to before E-15.

| No. | Part | What it says | The facts come from |
|---|---|---|---|
| R1 | The head, under `# Clam` | The sentence "Clam is a player for audiobooks and personal music that live in the user's own storage." The line "Free forever. No tracking forever. No ads forever. Open source.", alone and in bold. One status sentence: there is no release yet, and the plan with its state is the milestones of the repository, `https://github.com/kyukhin/clam/milestones` | PRD §3, both wordings character for character; CLAUDE.md, "The plan lives on GitHub" |
| R2 | `## What Clam is` | The problem in three or four sentences: storage that was never meant for listening, and the lost position. The first source is Telegram, one channel is one book; S3, Google Drive, WebDAV and NFS follow. An iPhone app for iOS 26.0 or later. The first releases play audiobooks; music comes with release 1.0. Where the name comes from. The sentence "Clam is an independent project and is not affiliated with Telegram." A link to the PRD | PRD §1, §5, §6, §8 and §12; ADR-0001, row "Minimum iOS" |
| R3 | `## The promises` | Four items in the order of the line, each with the explanation of PRD §3 and nothing more. Then two sentences: Clam has no server, account or cloud of ours, and it ships no content | PRD §3 |
| R4 | `## Building Clam` | What the Mac needs: Xcode 27, which runs on macOS 26.6 or later, started once, with an iOS simulator runtime of iOS 26.0 or later. Nothing else: no package manager, no Git LFS, no account, no key. One block of commands: `git clone https://github.com/kyukhin/clam.git`, `cd clam`, `make build`. To see the app: open `Clam.xcodeproj` in Xcode, choose an iPhone simulator, run. To check a change: `make check`. The other commands: a link to the OVERVIEW | spec E-01, "Commands" and K1; ADR-0001, row "Toolchain" |
| R5 | `## Your own keys` | The six things of "Your own keys" below | PRD §9. Spec E-01, "Project settings" and "Secrets and signing material" |
| R6 | `## Contributing` | Development is spec-first: start with `docs/specs/README.md` and `docs/architecture/OVERVIEW.md`. The plan is the milestones and the issues. A bug or an idea is an issue. A pull request that changes the app follows an issue that kyukhin agreed to. Without one it may be closed. Everything in the repository and on GitHub is English. `make check` passes before a pull request, and `make format` formats the Swift sources. A pull request gets an automated review. kyukhin merges. No response time is promised | CLAUDE.md, "The main principle" and "Language", PRD §12 and ADR-0005 |
| R9 | `## Releasing`, between R6 and R7 | How a release is made, in short: the version and its milestone, the changelog cut, the annotated tag, the next version, the build from the tag, the GitHub Release, patch releases from a `release/X.Y` branch; which steps are pull requests and which wait for kyukhin's word. No role and no command of the kit | CLAUDE.md, "Release"; kyukhin, 2026-12-02 (#88) |
| R7 | `## Security` | One sentence: a vulnerability is reported privately, and how is in `SECURITY.md`, with a link | "SECURITY.md" below |
| R8 | `## License` | The code of Clam is under the MIT License, with a link to `LICENSE`. The repository holds no third-party code and no third-party asset | ADR-0001, the table of third-party code |

**Your own keys (R5).** The section says six things, in this order:

1. **The rule.** The repository holds no key, no certificate, no profile and
   no session, and no build takes one from it. The builds of the project
   carry the project's keys; a build from source uses the builder's own.
2. **The file.** One local file holds a builder's own values:
   `Config/Local.xcconfig`, made as a copy of `Config/Local.xcconfig.example`;
   the section gives the command for the copy. The comments of the example
   explain every key; the README does not repeat them. git ignores the file,
   and `make check` fails when it is tracked.
3. **When it is needed.** For a build in the simulator: never. For a build
   under the builder's own Apple Developer account, shipped to the builder's
   own TestFlight: yes, with the builder's own bundle id, because
   `com.kyukhin.clam` is the project's. `make testflight` prints what a
   delivery would ship and whether the Mac is ready for one. The steps on
   Apple's side and the delivery itself are in the spec of E-01, "What kyukhin
   does by hand, once" (K2 to K5 and K7) and "Getting a build into
   TestFlight", written for the project's own account. The README links to
   them and holds no confirmed delivery command.
4. **No development signing.** The project sets up no signing for a Debug
   build: from Xcode it runs in a simulator (kyukhin, 2026-11-30,
   "Decisions").
5. **Telegram.** Clam does not talk to Telegram yet and needs no key of
   Telegram. With the Telegram source a build from source needs the builder's
   own `api_id` and `api_hash` from my.telegram.org, and this section then
   says where they go.
6. **An entitlement of Apple.** A build with another bundle id carries no
   CarPlay entitlement, needs no grant from Apple, and does not show Clam in a
   car. The entitlement follows the bundle id (spec E-09, "The entitlement and
   the signing").

### What a builder sees when something is missing

| Situation | What happens | What the README says |
|---|---|---|
| No `Config/Local.xcconfig` | Nothing: the build and every check pass (E-01, C1) | R5: the file is not needed for the simulator |
| The example is copied and not filled in | The build passes. `make testflight` names what the Mac lacks and uploads nothing (E-01, "TestFlight delivery") | R5: the comments of the example are the reference |
| No iOS simulator runtime of iOS 26.0 or later | `make build` says that it finds no simulator and fails; it downloads nothing (E-01, #53) | R4 names the command that downloads one, `xcodebuild -downloadPlatform iOS` (read from `xcodebuild -help` of Xcode 27.2 on 2026-11-30) |
| Another Xcode is selected | The first line of `make build` names the Xcode it runs with (E-01, "Commands") | R4 names Xcode 27 and promises nothing for another |
| No network after the clone | The build downloads nothing: no package declares a dependency (E-01, C7; ADR-0001: none before stage 3) | R4: nothing else is installed or downloaded |

### SECURITY.md

A file in the root, with five parts. It holds no e-mail address and no
personal data.

| Part | What it says |
|---|---|
| How to report | Privately, with the button "Report a vulnerability" under the tab "Security and quality" of the repository (GitHub Docs, "Privately reporting a security vulnerability", read on 2026-11-30). Not in an issue or a pull request: they are public |
| What counts | Anything in the app, or in what builds and ships it, that exposes what the app holds on the phone (the session of a source, the library, the positions, the bookmarks, downloaded files), that makes the app talk to anything but the connected storage, or that lets a secret get into the repository or into a build. A secret found in the repository or in its history is reported the same way |
| Versions | The newest release and `master`. An older build gets no fix |
| What to expect | kyukhin reads every report. No response time is promised. The reporter is named in the advisory if the reporter wants it |
| What is no vulnerability | A bug or a question is an issue |

### What kyukhin does by hand

Nobody else can do H1 to H3. H1 and H2 are one step, a ticket assigned to
kyukhin; whether it is done is the state of its issue, which the header of
this spec names.

- **H1. Private vulnerability reporting.** Before T1, the ticket that adds
  `SECURITY.md`. On github.com: the repository → Settings → in the sidebar,
  under "Security and quality", "Advanced Security" → to the right of
  "Private vulnerability reporting", Enable (GitHub Docs, "Configuring
  private vulnerability reporting for a repository", read on 2026-11-30). Or
  kyukhin tells the dispatcher to switch it through the GitHub API. It is free
  for a public repository (spec E-03, "GitHub settings"). To take it back:
  the same switch, and `SECURITY.md` is removed.
- **H2. Notifications.** GitHub notifies an administrator of a report only
  when the administrator watches the repository for all activity or for
  "Security alerts" (the same page of the docs). kyukhin looks once at the
  "Watch" setting of `clam`.
- **H3. Reading and building,** on the pull request of each ticket of this
  epic, before the "yes" to its merge: C10. On the Mac; no phone is needed.

### Decisions

- 2026-11-27 (kyukhin): Clam is "a fully open-source, publicly available app"
  (PRD §2).
- 2026-11-27 (kyukhin): marketing must state: "free FOREVER, no tracking
  FOREVER, no ads FOREVER, open source". The wording of PRD §3 stands in the
  README.
- 2026-11-27 (kyukhin): the license is "MIT" (PRD Q8).
- 2026-11-27 (kyukhin): "All texts on GitHub are in English only." The README
  and `SECURITY.md` are English and have no translation.
- 2026-11-28 (kyukhin): the plan lives on GitHub. The README holds no plan, no
  list of what is done and no state: one status sentence and a link.
- PRD §9 and §12, CPO decisions approved with the PRD: a build from source
  uses the builder's own keys; support goes through GitHub issues with no
  promised response time; Clam is marked as unofficial and does not use
  Telegram's name or logo as its own.
- 2026-11-30 (architect): `LICENSE` stays as it is since 2026-11-27. Its
  copyright line, `Copyright (c) 2026 Kirill Yukhin`, is the one of
  LibreDict's `LICENSE` and the author name of every commit. No source file
  gets a license header: the file in the root covers the repository.
- 2026-11-30 (architect): the README is rewritten whole, with the eight parts
  above. It says what Clam is in the words of the PRD and lists no feature
  that does not exist.
- 2026-11-30 (architect): the README points and does not retell. The keys are
  explained by the comments of the example file, the steps on Apple's side
  and the delivery by the spec of E-01, the table of commands by the
  OVERVIEW. A second copy would drift.
- 2026-11-30 (architect): one example file for keys,
  `Config/Local.xcconfig.example`, which E-01 makes. This epic adds none. The
  alternative was a `.env.example` in the root, which `tracked-files` and
  `.gitignore` already allow: nothing in an Xcode build reads a `.env` file,
  so it would be a second place for the same values.
- 2026-11-30 (architect): "with one's own keys" in stage 1 means the five
  keys of `Config/Local.xcconfig`, which are needed only to ship a build
  under one's own Apple Developer account. A build in the simulator needs no
  key. The keys of Telegram get their place in the spec that brings them
  (stage 3); the README names them and says that they are not needed yet.
- 2026-11-30 (architect): the README names four commands of the `Makefile`:
  `make build`, `make check`, `make format` and `make testflight`, the last
  one only in the form that prints the plan. The first two are steps of what
  `make clean-check` and the `check` job run for every task, so the section
  "Building Clam" is proved again by every later task (see "What proves
  'from a clean clone by the README'").
- 2026-11-30 (architect): no new check and no code. The alternative was a
  command of the check tool that reads the README: that every target it names
  exists, that its links resolve, that the line of the promises is there. A
  renamed target or a moved file is seen by QA of the task that renames it,
  and the build itself is held by `make clean-check`. The same line of the
  promises comes to the About screen with E-14 and to the store listing with
  E-15; a check that compares the places belongs to the epic that makes the
  second one.
- 2026-11-30 (kyukhin): "ok" to "Do you approve the spec of E-04 as written,
  with the decisions A to D?" A to D are the four open questions of the
  draft, each with its option (a). The four entries below are these
  decisions; each keeps the options that were not taken.
- 2026-11-30 (kyukhin), question 1, the security policy: it is in this epic.
  `SECURITY.md` is added, and kyukhin switches private vulnerability
  reporting on (H1, H2); the scope of the epic on GitHub has a fourth line.
  The architect's reason: Clam will hold the session of a user's Telegram
  account, from stage 3 that code is public, and a hole in it must not arrive
  as a public issue. Not taken: the policy later, with E-15, when strangers
  first install a build; no policy, as in LibreDict, where a report is a
  public issue.
- 2026-11-30 (kyukhin), question 2, the text of the kit: it leaves the
  README. Its sections "How it works", "Getting started", "Permissions" and
  "Tuning" described the pipeline of roles and how to start a project from
  the kit, and three of their statements were no longer true: a private
  repository, a board, a push only on confirmation. "Contributing" says that
  development is spec-first and names the specs, as LibreDict's README does;
  the kit is not described, and `CLAUDE.md` and `.claude/` keep every rule.
  Lost: the three notes for the person who starts the kit. Not taken: one
  more sentence that says in the open that the code is written by a pipeline
  of Claude Code agents that kyukhin directs; the text moved, corrected, to a
  document of its own under `docs/`.
- 2026-11-30 (kyukhin), question 3, the way onto a builder's own phone:
  through the builder's own TestFlight, with the delivery of E-01, the five
  keys and a paid Apple Developer account. The project sets up no development
  signing, and the README says so. Not taken: also over a cable from Xcode,
  with a Debug build signed automatically by the team of
  `Config/Local.xcconfig`. That is the path E-01 left to a later spec (its
  open question 5, option (c)); it needs signing settings in
  `Config/Debug.xcconfig` and a check with kyukhin's iPhone on a cable, and
  it changes again when CarPlay needs a hand-made profile (ADR-0001, V3).
  Also not taken: a README that describes the simulator only.
- 2026-11-30 (kyukhin), question 4, contributions: issues are welcome; a pull
  request that changes the app follows an issue that kyukhin agreed to and
  may be closed without one; no response time is promised. The architect's
  reason: the main principle of CLAUDE.md, no product code without an
  approved spec and a ticket, holds for a change from outside too, and the
  README says so before somebody writes code. Not taken: two sentences as in
  LibreDict, with nothing about issues and pull requests; "Clam takes no pull
  requests from outside for now".
- 2026-11-30 (kyukhin): "in general all design changes go only through me and
  the designer" (#62). The README and `SECURITY.md` have no image, and nothing
  in this epic draws or styles anything. A screenshot or a picture in the
  README is a matter for the designer and kyukhin, not for a ticket of this
  epic.
- 2026-11-30 (architect): where this spec had a choice it follows LibreDict's
  repository, read through the GitHub API on 2026-11-30: an MIT `LICENSE`
  with the same copyright line; a README whose "Contributing" section names
  `docs/specs/README.md` and does not describe the kit; no `CONTRIBUTING.md`,
  no code of conduct, no issue or pull request template. It differs in one
  place: LibreDict has no security policy, and private vulnerability
  reporting is off there.
- 2026-11-30 (architect): what is not under the MIT License gets a line in
  R8, and its license text lies next to it in the repository. The first
  such things are the font of the skin (E-05) and TDLib (stage 3); ADR-0001
  names both. Until then R8 says that there is none.
- 2026-11-30 (architect): kyukhin reads the text on the pull request (C10).
  The README is the public face of the project, and the spec fixes what it
  says, not its sentences.

## Design

### Files

```
README.md      rewritten whole: the eight parts of "The README"
SECURITY.md    new: the five parts of "SECURITY.md"
LICENSE        unchanged
```

Documents that change in the same commits: `docs/architecture/OVERVIEW.md`
(the row `README.md`, a row for `SECURITY.md`, private vulnerability reporting
among the settings under "GitHub", the last paragraph of "Keeping this file
current"); `docs/specs/E-03-automated-code-review.md`, "GitHub
settings" (the row "Private vulnerability reporting", the paragraph that
lists it as off, a line in "History"; its status stays `implemented`);
ADR-0005, a line in "History": its section "Where the applied text differs
from the proposal", item 8, names the section "How it works" of the old
README, and the sentence it speaks of is in CLAUDE.md, "Git and GitHub".

The developer of each task writes its file from this spec, and QA reads it
against this spec. `CHANGELOG.md` gets no line: nothing changes for the user
of the app.

Both new texts pass the four checks of E-03 like any file. Two rules matter
for their wording: `whitespace` W1 forbids the two spaces that Markdown takes
for a line break, and `secrets` S2 fails any line that names `api_id` and
holds a run of 5 to 10 digits, whatever the digits mean.

### The line to E-01

E-01 makes everything a build needs. E-04 changes no file of it and adds none
next to it.

| Thing | Made by E-01 | What E-04 does |
|---|---|---|
| `Config/Local.xcconfig.example` and its comments on the five keys | #54, C13 | Adds nothing to the file. The README names it as the one example file and as the reference for the keys |
| `Config/Base.xcconfig`: the default bundle id, the optional include of the local file | #54 | Points: R5 says that the bundle id is the project's and that a builder sets their own |
| `make build`, `make check`, `make format` | E-03 and #52 to #54 | R4 and R6 name them. The table of every command stays in the OVERVIEW and in the spec of E-01 |
| The clean copy, `make clean-check` | #57, C1 and C12 | Uses it: it is the proof of "from a clean clone" |
| K1, the Mac | "What kyukhin does by hand, once" | R4 says the same for a reader: Xcode 27 and a simulator runtime. K1 needs no Xcode 26 (ADR-0007) |
| K2 to K5 and K7, the steps on Apple's side | The same section | R5 links to them and does not retell them. K6 and K8 are no builder's steps |
| `make testflight`, the delivery | #58, #59, C10 and C11 | R5 names the form that prints the plan and links to "Getting a build into TestFlight" |
| Where the signing material and the local values live | "Secrets and signing material" | Points |

The tickets of this epic start when what they name exists. T1, `SECURITY.md`,
follows the step of kyukhin (H1, H2). T2, the README without R4 and R5,
follows T1, to whose file R7 links, and #62, which changes a line of the old
README. T3, R4 and R5, follows T2 and the tickets of E-01 that make what the
two parts name: #54 (`make build`, the project, the example file), #57
(`make clean-check`) and #59 (`make testflight`).

### The line to E-03

`.gitignore` and the check tool are E-03's and do not change. The workflow
was E-03's and is gone (spec E-03, "Decisions", 2026-12-10).
The exception of `tracked-files` for `.env.example` stays unused. The
repository has no such file. The table "GitHub settings" of that spec is the
record of the settings of the repository. H1 changes one row of it, and the
task that follows H1 writes the new value there.

### What proves "from a clean clone by the README"

1. A clean copy of E-01 holds the files of a fresh `git clone` (E-01, "The
   clean copy").
2. The commands of R4 are `make build` and `make check`. `make check` holds
   `make build`, and `make clean-check` runs it in a clean copy, without
   `Config/Local.xcconfig` and with Xcode as the only tool outside macOS
   (E-01, C1). QA and the committer run `make clean-check` in every task.
3. So R4 stays true as long as C1 of E-01 holds, with no check of its own.
   When a later epic makes a build need something new, `make clean-check`
   fails before the README is wrong.
4. This epic changes no file that builds (C6). What builds in a clone of
   `master` before a task of this epic builds the same way after it.

Not proved by a command: first, that a Mac which never had Xcode needs
nothing but what R4 names. Second, that the app runs from the window of Xcode.
The Mac of the project has more installed than R4 asks for. The second is C10,
by hand.

### What later epics owe the README

A task that makes one of these sentences wrong changes the README in the same
commit, and its ticket has `README.md` in its change scope.

- **A new key.** The spec that brings the keys of Telegram (E-10) says where
  they go, extends the example file or names another one, and rewrites item 5
  of R5. A clean clone still builds without them: C1 of E-01 demands it.
- **A dependency that a build downloads,** or a tool a Mac has to have: R4,
  "nothing else". TDLib is the first (stage 3).
- **Something under another license:** R8 and the license text. The font of
  E-05 is the first.
- **An entitlement that Apple grants per account,** such as CarPlay (E-09,
  E-19): a build with one's own keys must not need it. R5 then says how a
  builder goes without it.
- **The sentence about Telegram** in R2 is read again by the ADR before E-10,
  against Telegram's terms as they are then.
- **The first release** (E-15) replaces the status sentence of R1 with the
  link to the App Store.
- **The release rules.** R9, "Releasing", comes from #88, on kyukhin's
  decision of 2026-12-02 that the release rules are written now. It says in
  short what CLAUDE.md, "Release", says, without the roles of the kit. A
  change of those rules that makes a sentence of R9 wrong changes R9 in the
  same commit.

### Not in E-04

The About screen with the promises (E-14); the store listing, the privacy
policy and the support text (E-15); the place of the keys of Telegram (E-10);
`CONTRIBUTING.md`, a code of conduct, issue and pull request templates;
badges and screenshots; a translation of the README; a check of the README
by the tool; development signing and running on a phone from Xcode (not
taken on 2026-11-30, "Decisions"); CodeQL (the ADR before E-10, as the spec
of E-03 says); the
description, the topics and the picture of the repository on GitHub, which
are kyukhin's and stay as they are.

## Test plan

Nothing in E-04 is checked on the phone. C10 is checked by hand by kyukhin,
on the Mac and on GitHub, on the pull request of each ticket; it is no
developer task.

The tickets, in the order of work: T1, `SECURITY.md` with its place in the
table of settings; T2, the README rewritten, with every part but "Building
Clam" and "Your own keys"; T3, these two parts. Before T1 comes the step of
kyukhin, H1 and H2, a ticket of its own.

Rows with more than one ticket. C2: T1 proves the links and the checks of
`SECURITY.md`; T2 proves the frame of the README with the six parts R1, R2,
R3, R6, R7 and R8, that nothing of the kit is left and that it holds no
plan; T3 proves that all eight parts of this epic are there, in their order
and within 150 lines. #88 adds R9 and proves C2 again; of T3 and #88, the
one that lands second proves all nine parts. C6: each ticket proves that it
changed no file that builds, checks or ships; T3 proves the one example file
and that the README names it. C8: T1
proves the file and the setting; T2 proves that R7 links to the file. C9: T1
proves the table of the spec of E-03 and the rows of the OVERVIEW for
`SECURITY.md` and for the setting; T2 proves the row of `README.md`, the line
in ADR-0005 and that no file names a section of the old README as existing;
T3 proves that the OVERVIEW no longer says that E-04 is still to come. C10:
kyukhin reads `SECURITY.md` on the pull request of T1 and the README on those
of T2 and T3, and builds Clam by the README on that of T3.

| No. | Acceptance criterion | Ticket | Proved by |
|---|---|---|---|
| C1 | `LICENSE` in the root is the MIT text with the line `Copyright (c) 2026 Kirill Yukhin`, and this epic changes no byte of it. GitHub names the license of the repository MIT. No source file carries a license header | T2 | QA: `git diff master -- LICENSE` prints nothing; `gh api repos/kyukhin/clam/license -q .license.spdx_id` prints `MIT` (read by the architect on 2026-11-30: `MIT`); a search of the Swift files and the scripts for "copyright", "SPDX" and "licensed under" finds nothing (T2: `git diff master -- LICENSE` printed nothing; `gh api repos/kyukhin/clam/license -q .license.spdx_id` printed `MIT` on 2026-11-30; the line `Copyright (c) 2026 Kirill Yukhin` is on line 3 of `LICENSE`; `git grep -n -i -E 'copyright\|SPDX\|licensed under' -- '*.swift' '*.sh'` printed nothing) |
| C2 | `README.md` has the parts R1 to R9 under their headings, in the order of "The README", and no other heading. It is at most 150 lines and has no image. It holds nothing of the kit text: no role, no dispatcher, no first message, no permissions, no tuning. It holds no plan, no list of features and no state of a ticket beyond the status sentence of R1. Every relative link of `README.md` and of `SECURITY.md` leads to a file of the repository. Both files pass the four checks of E-03 | T1, T2, T3 | QA: the list of headings (`grep -n '^#' README.md`), `wc -l`, a search for the words of the kit, a loop over the relative links, `make lint` (T1: `make lint` passed with `SECURITY.md` in the tree. The file has no relative link: its one link is absolute, `https://github.com/kyukhin/clam/security`) (T2: `grep -n '^#' README.md` listed `# Clam`, `## What Clam is`, `## The promises`, `## Contributing`, `## Security` and `## License`; `wc -l` printed 71, within the 100 lines of T2; no image, no badge, no HTML and no fenced block; a search for `claude`, `dispatcher`, `subagent`, `CPO` and `starter kit` found nothing; every relative link, `docs/product/PRD.md`, `docs/specs/README.md`, `docs/architecture/OVERVIEW.md`, `SECURITY.md` and `LICENSE`, leads to a file; `make lint` passed) (T3: `grep -n '^#' README.md` listed the nine headings `# Clam`, `## What Clam is`, `## The promises`, `## Building Clam`, `## Your own keys`, `## Contributing`, `## Releasing`, `## Security` and `## License`, in the order of "The README", and no other heading. #88 landed R9 first, so T3 lands second and proves all nine parts. `wc -l` printed 149. The file has no image. Every relative link leads to a file of the repository. `make lint` passed.) |
| C3 | R1 holds the sentence and the line of PRD §3 character for character, and the status sentence with the link to the milestones. R2 and R3 say what "The README" lists: every promise has the explanation of PRD §3, with nothing added and nothing weakened, and R2 holds the sentence about Telegram | T2 | QA: `grep -F` for the two wordings and for the sentence about Telegram; R2 and R3 read against PRD §1, §3, §5, §6, §8 and §12. By hand, kyukhin: C10 (T2: `grep -c -F` found the sentence, the sentence about Telegram and the address of the milestones once each; `grep -n -x -F` found the line of the promises alone on line 5; R2 and R3 written from PRD §1, §3, §5, §6, §8 and §12) |
| C4 | "Building Clam" is enough to build Clam from a clean clone. It names what the Mac needs. Its commands, taken from the file and run in their order in a new folder, with the environment of the clean copy and with no `Config/Local.xcconfig`, each exit with 0. Every `make` command the README names is one of `make build`, `make check`, `make format` and `make testflight`, and a target of the `Makefile`. `make clean-check` passes on the tree of the ticket | T3 | by hand by QA: the steps below; `make clean-check`. Second line: the `check` job on the pull request (T3: in a fresh clone under `$TMPDIR`, with `env -i` and `HOME`, `USER`, `TMPDIR` and `PATH=/usr/bin:/bin:/usr/sbin:/sbin`, and with no `Config/Local.xcconfig`, `make build` and then `make check` exited 0. `awk` took the five lines of the fenced blocks from the file. `grep -o -E` found four `make` commands in the README: `make build`, `make check`, `make format` and `make testflight`. Each is a target of the `Makefile`. `make clean-check` passed on the tree of the ticket. The first line of `make build` named Xcode 27.2.) |
| C5 | "Your own keys" says the six things of this spec, and following it works. In the clone of C4 git ignores the copy of the example. `make build` passes with the file as copied. With `CLAM_BUNDLE_ID` set to `org.example.Clam`, the Debug build settings show that bundle id. `make testflight` prints its plan, names what the Mac lacks and uploads nothing. `README.md` and `SECURITY.md` hold no value of a key. They name `api_id` and `api_hash` without a value, and they do not hold the confirmed form of the delivery command. | T3 | by hand by QA: the steps below, a search of both files for `CONFIRM` that finds nothing, and `make lint`. QA runs no delivery and does not touch `Config/Local.xcconfig` of the working tree, which is kyukhin's (T3: in the clone of C4, `make format` left `git status --short` empty. After the copy command, `git status --short` printed nothing and `git check-ignore -v` named line 12 of `.gitignore`. `make build` passed with the copy as copied. With the line `CLAM_BUNDLE_ID = org.example.Clam` added, it passed, and `xcodebuild -showBuildSettings` for Debug printed `PRODUCT_BUNDLE_IDENTIFIER = org.example.Clam`. Bare `make testflight` exited 0 and printed the plan. It said that the four values of the local file and the key file are missing. The list of `~/Library/Developer/Xcode/Archives` was the same before and after. `grep -n CONFIRM README.md SECURITY.md` found nothing. No line of `README.md` holds a run of 5 to 10 digits. `make lint` passed.) |
| C6 | The line to E-01 holds. The repository has one example file for keys, `Config/Local.xcconfig.example`, as E-01 made it, and the README names it by that path. The epic changes no file that builds, checks or ships: nothing under `Config/`, `scripts/`, `Tools/`, `App/`, `UITests/`, `Packages/`, `Clam.xcodeproj/` and `.github/`, and not the `Makefile`, `.gitignore`, `.swift-format` or `.coderabbit.yaml` | T1, T2, T3 | QA: `git status --short` and `git diff --stat` against the base of the branch; `git ls-files` for names that hold `example` (T1: `git status --short` listed `SECURITY.md`, `docs/architecture/OVERVIEW.md`, `docs/specs/E-03-automated-code-review.md` and `docs/specs/E-04-open-source-basics.md`; nothing under the paths of the row) (T2: `git status --short` lists `README.md`, `docs/architecture/OVERVIEW.md`, `docs/architecture/adr/0005-automated-code-review.md` and `docs/specs/E-04-open-source-basics.md`; nothing under the paths of the row) (T3: `git status --short` lists `README.md`, `docs/architecture/OVERVIEW.md` and `docs/specs/E-04-open-source-basics.md`, and nothing under the paths of the row. `git ls-files` for names with `example` lists `Config/Local.xcconfig.example` and the Swift test fixture `ExampleUITests.swift`, which is no example file for keys. The README names the example file by the path `Config/Local.xcconfig.example`.) |
| C7 | "Contributing" and "License" say what "The README" lists for R6 and R8, and R6 contradicts nothing in CLAUDE.md, "The main principle", "Language" and "Review of a pull request" | T2 | QA reads them against this spec and against CLAUDE.md. By hand, kyukhin: C10 (T2: R6 names `make check` and `make format` and no other command; it says that a pull request that changes the app follows an issue that kyukhin agreed to, that everything is English with the Russian and Greek translations of the app as the one exception, and that kyukhin merges; R8 links to `LICENSE` and says that the repository holds no third-party code and no third-party asset, which is true: neither `Packages/ClamKit/Package.swift` nor `Tools/ClamChecks/Package.swift` declares a dependency) |
| C8 | `SECURITY.md` is in the root and has the five parts of this spec, no e-mail address and no personal data. Private vulnerability reporting is on for `kyukhin/clam`. R7 links to the file. After the merge GitHub shows the file as the security policy of the repository | T1, T2 | QA reads the file; `gh api repos/kyukhin/clam/private-vulnerability-reporting` prints `{"enabled":true}` (on 2026-11-30, before H1: `{"enabled":false}`). After the merge the dispatcher reads `isSecurityPolicyEnabled` of the repository through the GraphQL API: `true` (on 2026-11-30: `false`) (T1: `gh api repos/kyukhin/clam/private-vulnerability-reporting` printed `{"enabled":true}` on 2026-11-30 after H1; `SECURITY.md` has the five parts in order and the only address in it, found by `grep -n -i -E '@\|mailto\|https?://' SECURITY.md`, is `https://github.com/kyukhin/clam/security`) (T2: R7 is one sentence with the relative link `SECURITY.md`, which exists) |
| C9 | The documents follow: the OVERVIEW has the rows of `README.md` and `SECURITY.md` as they are now, names private vulnerability reporting among the settings of the repository and has no sentence that says E-04 is still to come; the table "GitHub settings" of the spec of E-03 gives private vulnerability reporting as on, with the date, and the paragraph under it no longer lists it as off; ADR-0005 has its line in "History". No file of the repository names a section of the old README as existing | T1, T2, T3 | QA reads the three documents; a search of the repository for the old headings, "How it works", "Getting started", "Permissions" and "Tuning" (T1: the row of `SECURITY.md` and the setting in the first row of "GitHub" are in the OVERVIEW; the row of the setting in the table of the spec of E-03 reads "On, since 2026-11-30", the paragraph under it lists CodeQL only, and its "History" has the line) (T2: the row of `README.md` in the OVERVIEW says what the file is now, and the last paragraph of "Keeping this file current" names the last ticket of E-04 only; ADR-0005 has its line in "History"; `git grep -n -E 'How it works\|Getting started' -- '*.md'` finds the old headings only in ADR-0005 item 8 and the new line explaining it, in the QA report `docs/qa/0009.md`, and in this spec, which names them) (T3: the row of `README.md` in the OVERVIEW says what the file is now, with its nine parts. The last paragraph of "Keeping this file current" no longer names E-04. No sentence of the OVERVIEW says that a ticket of E-04 is still to come.) |
| C10 | kyukhin has read `README.md` and `SECURITY.md` as GitHub shows them, and has built Clam by the README and seen it in a simulator | no developer task; on the pull requests of T1, T2 and T3 | by hand, kyukhin, on the Mac: the steps below |

C4 and C5, by hand by QA of T3. QA takes the commands from the README of the
ticket with a command and does not retype them.

1. In a new folder under `$TMPDIR`: the `git clone` line of R4. It asks for
   no credentials. The clone holds `master`; by C6 the ticket changes nothing
   that builds.
2. In the clone, with the environment of the clean copy (`HOME`, `USER`,
   `TMPDIR`, `DEVELOPER_DIR` when it is set,
   `PATH=/usr/bin:/bin:/usr/sbin:/sbin`): `make build`, then `make check`.
   Both exit with 0. `Config/Local.xcconfig` does not exist in the clone.
3. `make format`: `git status --short` prints nothing afterwards.
4. The copy command of R5. `git status --short` prints nothing. `make build`
   passes.
5. In that copy set `CLAM_BUNDLE_ID` to `org.example.Clam`. `make build`
   passes, and `xcodebuild -showBuildSettings` for Debug shows that bundle
   id.
6. `make testflight`, without anything after it: it prints the plan, says
   which condition does not hold, exits with 0 and leaves no archive.
7. Remove the clone.

QA does not run `open`, downloads no runtime and runs nothing with a
confirmation.

C10, by hand, kyukhin, on the pull request of a ticket, before the "yes" to
its merge. Step 1 on each of the three pull requests, for the file the
ticket wrote; steps 2 and 3 on the pull request of T3:

1. On the page of the pull request, "Files changed", open `README.md` or
   `SECURITY.md` with "View file" and read it. R1 and R3 are what Clam
   promises in public.
2. In Terminal, in a new folder: the three commands of "Building Clam".
3. `open Clam.xcodeproj`, choose an iPhone simulator, run.

Expected: `make build` ends without an error, and the simulator shows
`Clam`, `Version 0.1.0` and `Build 1`. A sentence kyukhin wants changed goes
the way of a comment on a pull request (CLAUDE.md, "Git and GitHub"). If
Xcode left a changed file in the clone (`git status --short`), the dispatcher
records it as a follow-up of E-01 (#60); it fails no criterion here.

## Open questions

None. The four questions of the draft are closed by kyukhin's "ok" of
2026-11-30, each with its option (a): the security policy is in this epic;
the text of the kit leaves the README; a build from source reaches its
builder's phone through the builder's own TestFlight; issues are welcome, and
a pull request that changes the app follows an issue that kyukhin agreed to.
"Decisions" holds each of them with the options that were not taken.

## History
- 2026-11-30: first draft.
- 2026-11-30: approved by kyukhin: "ok", in answer to "Do you approve the spec of E-04 as written,
  with the decisions A to D?" A to D are the open questions 1 to 4, each with its option (a): the
  security policy is in this epic; the kit text leaves the README; somebody who builds from source
  gets Clam onto a phone through an own TestFlight; issues are welcome, and a pull request that
  changes the app follows an issue kyukhin agreed to.
- 2026-11-30: after the approval, by the architect. The status stays
  `approved`: nothing changes in what the README and `SECURITY.md` say. The
  four open questions are closed and moved into "Decisions" with kyukhin's
  word and with the options that were not taken, and the places that pointed
  to an open question point there. The epic is cut into the tickets T1 to T3
  and the step of kyukhin (H1, H2): the column "Ticket" of the test plan
  holds the names, and two paragraphs above the table say what each ticket is
  and which ticket proves which part of a row with more than one. The README
  is written by two tickets, T2 and T3, so that what Clam is and what it
  promises does not wait for the delivery of E-01. "The line to E-01" names
  what each ticket follows. C9 and "Files" name one more place of the
  OVERVIEW that follows: its list of the settings of the repository. One more
  entry in "Decisions": kyukhin's words of 2026-11-30 about design changes
  (#62), which is why the README has no image.
- 2026-11-30: T1 (#66) added `SECURITY.md` and filled the "Proved by" cells
  of C2, C6, C8 and C9 with what it ran and read; no other change. Private
  vulnerability reporting was on when T1 started (H1, #65, on 2026-11-30).
- 2026-11-30: the bundle id that "Your own keys", item 3, names as the
  project's is `com.kyukhin.clam`, in lower case, on kyukhin's words of
  2026-11-30: "I like the lowercase one better." (spec E-01, "Decisions").
  Only the value changed, by T10 of E-01 (#73). The status stays `approved`.
- 2026-11-30: T2 (#67) rewrote `README.md` with the six parts R1, R2, R3, R6,
  R7 and R8, changed the row of `README.md` in the OVERVIEW, added a line to
  "History" of ADR-0005 and filled the "Proved by" cells of C1, C2, C3, C6,
  C7, C8 and C9 with what it ran and read;
  the pipes in the code spans of C1, C8 and C9 are escaped; no other change.
- 2026-12-02: R9, "Releasing", added by the architect with #88, on kyukhin's
  decision of 2026-12-02 that the release rules are written now ("1 now";
  the words are on #88). "The README" has nine parts, C2 counts R9, the
  paragraph above the test plan says which pull request proves all nine,
  and "What later epics owe the README" says who keeps R9 true. A reader of
  the repository sees a new part. 2026-12-02 (kyukhin, translated): "yes"
  to option (b) of finding B2 of QA on #88 (`docs/qa/0088.md`): kyukhin's
  "yes" to the pull request of #88 also re-approves this edit. So the
  status stays `approved`, and #68 (T3) goes on.
- 2026-12-07: T3 (#68) added "Building Clam" and "Your own keys" to `README.md`. It changed the row of `README.md` and the last paragraph of "Keeping this file current" in the OVERVIEW. It filled the "Proved by" cells of C2, C4, C5, C6 and C9 with what it ran and read. No other change.
- 2026-12-07: T3 (#68), the last ticket of the epic, lands. All tickets of the epic are done, so the status moves from `approved` to `implemented`. No other change.
- 2026-12-08: T1 of E-09 (#95) added a sixth item to "Your own keys (R5)",
  and a paragraph after the item about Telegram to `README.md`. A build with
  another bundle id carries no CarPlay entitlement and needs no grant from
  Apple. Clam does not appear in a car with that build. This is what "What
  later epics owe the README" asks of E-09 for an entitlement that Apple
  grants per account. R5 in the table of parts and the criterion C5 say six
  things where they said five. The README is 150 lines. The status stays
  `implemented`.
- 2026-12-11: T5 of E-09 (#127) changed the row "K1, the Mac" of the table of
  what E-01 made. K1 needs no Xcode 26 now (ADR-0007). No other change. The
  status stays `implemented`.
- 2026-12-11: #135 removed the workflow `ci.yml` (spec E-03, "Decisions",
  2026-12-10). R6 says that a pull request gets an automated review, and no
  longer says that it gets the checks on GitHub. "The line to E-03" says that
  the workflow is gone. "What proves 'from a clean clone by the README'" no
  longer names the job `check`. The status stays `implemented`.
