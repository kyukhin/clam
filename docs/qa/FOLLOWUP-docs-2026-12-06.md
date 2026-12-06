# QA: the follow-up edit of the architecture documents after E-02 (#60, #93)

No ticket: a documents-only change of the architect from the follow-ups issues #60 and #93.
The tree is the architect's uncommitted worktree on `master` `cf573e0`. Changed files:
`docs/architecture/OVERVIEW.md`, `docs/architecture/CONTRACTS.md`,
`docs/architecture/adr/0003-media-source-contract.md`, `docs/specs/E-01-project-skeleton.md`.

## Check 1 — 2026-12-06 — FAIL

### Build and tests

| Command | Result | Tests | Warnings |
|---|---|---|---|
| `make lint` (in the worktree) | exit 0 | — | 0 |
| `make test-tools` (in the worktree) | exit 0 | 430 tests in 16 suites passed (86 s) | 0 |
| `git diff --check` | no output | — | — |

No `xcodebuild` step: no code, project file or manifest changed (the brief).

### The architect's claims

| Claim | How checked | Result |
|---|---|---|
| OVERVIEW header "As of 2026-12-06", six modules | `Packages/ClamKit/Package.swift`: six library products and six targets; `ls Packages/ClamKit/Sources` lists the same six | met |
| The diagram: six modules, the app target, the test targets, the arrows | every arrow compared with the `dependencies` of each target in `Package.swift`; the app target's arrows with `packageProductDependencies` of `Clam.xcodeproj/project.pbxproj` (only `Localization` and `FeatureAbout`; `ClamUITests` links none); the layer names with ADR-0002, "The graph" | met: every arrow and every test target matches, none is missing or extra |
| Rows for `scripts/` and `.swift-format` | `ls scripts` (11 files: the 9 the `Makefile` row names, plus `testflight-tests.sh` and `make-test-sound.sh`); `Makefile`; `ci.yml` runs neither of the two; E-01 "Layout" names both paths | facts met, but one sentence of the `scripts/` row is wrong, see B1 |
| The `ContractSuite` bullet says "the row of `ContractSuite`", not "rule 7" | ADR-0002: the table row of `ContractSuite` says "only test targets depend on it"; rule 7 is about the packages | met; "there are two" test targets that depend on it: `ContractSuiteTests` and `SourceFakeTests`, as in `Package.swift` |
| CONTRACTS paragraph: `ContractSuite` holds 16 cases, the fake passes all | `MediaSourceContract.cases` in `ContractCase.swift` has 16 `ContractCase` values; `FakeContractTests` runs `cases(for:)` and asserts it equals the whole list; `make test` runs `SourceFakeTests` | met |
| "Positions" is not in code | no `PositionStore` target or folder | met |
| `FeatureSoundCheck` is future, not existing | OVERVIEW: table "Made real by" (E-02), "The sound check of E-02 is to come", the last paragraph; no such folder on `master`; #108 is open | met |
| CONTRACTS: header date and a History line; no declaration, rule or suite case changed | `git diff docs/architecture/CONTRACTS.md`: three hunks, the header, the paragraph under the title and the History line | met |
| ADR-0003: "What this changes in ADR-0002" in the past tense | diff; #100 is closed, PR #110 merged | met |
| ADR-0003: the layer-table check does not read project links | `BoundaryRules.swift` and `LayerTable.swift` read manifests and imports only; E-01 "The Xcode project" says the same | met |
| ADR-0003: A2 answered by `compat` of PR #111 (#99), 2026-12-03 | `gh pr checks 111`: `compat` pass (Actions run 47034323542, created 2026-12-03T04:19Z, success, the only run of that branch); its log prints "Xcode 26.6" and "Build version 17F113", builds the declarations module and its test target, and ends with `BUILD SUCCEEDED` | met |
| ADR-0003: History line, status `accepted` unchanged | diff: the header is not touched | met |
| E-01: header lists "#84 (T11)", "Updated: 2026-12-06" | diff | met |
| E-01: "T11 merged after T8, not before as planned" | PR #86 (T8, #58) merged 2026-12-01T15:21Z, PR #87 (T11, #84) merged 2026-12-02T04:13Z; on `master` `601d24a` comes before `9351bb0` | met; the citation is weak, see N1 |
| E-01: "What `boundaries` holds" names both changes of ADR-0003 | ADR-0002 holds the `ContractSuite` row and rule 7 with "its test target for `ContractSuite` as well" | met |
| E-01: `App/` may import every module except one made for tests | `BoundaryRules.useVerdict`: for a row with `madeForTests` every subject that is not a test target, the app included, gets `refused`; the "Assembly" row is `mayImport: .everything` otherwise | met |
| E-01: "The Xcode project" names a module made for tests | diff | met |
| E-01: History line; status `implemented` unchanged | diff | met |

### Does a change move a decision, the architecture or what the user sees?

No. Every edit states what `master` already holds or does:

- The E-01 sentence about `App/` follows the decision that kyukhin accepted with ADR-0003 ("only
  test targets depend on it", the row in ADR-0002) and the E-01 bullet "A module made for
  tests" that was already there; the check refuses that import since #100. N6 of
  `docs/qa/0075.md` asked the architect to confirm the wording, not kyukhin to decide.
- The ADR-0003 paragraph about project links states a limit that E-01 "The Xcode project"
  already gave to QA's reading for `Source…` and `Skin…` products. It adds no rule.
- The ADR-0003 tense change and A2 record facts of 2026-12-03.
- Nothing visible on the phone changes. So neither the spec nor the ADR goes back to `draft`,
  and the History lines are the right form.

### The plain-English step

Two of the four saved reports were read in full: `OVERVIEW-ste.md` and
`0003-media-source-contract-ste.md`, under `/Users/kirillyukhin/.claude/jobs/95b2cc60/tmp/ste/`.
Both say 0 hard findings after the rewrite (18 to 0 and 10 to 0). The draft and the rewrite
(`work/*-before.md`, `work/*-after.md`) of all four documents were compared: the dates, the
issue numbers and the counts are the same in each pair, and no hedge was added or dropped. The
ADR-0003 rewrite adds "Only" to "QA's reading of the project file catches such a link", which
matches the E-01 wording that was already on `master`. One sentence changed its meaning (B1).

### Change scope, spec and invariants

`git status`: the four files and nothing else (this report is the fifth). `docs/specs/README.md`
and its index are unchanged; no code, no test, no manifest, no project file. The ADR-0002 table
is unchanged, and the tool tests that compare it with `LayerTable.swift` pass. No invariant is
touched.

### Security and language

- The secrets search of the diff (the Telegram keys, tokens, keys, phone numbers, session files)
  has no hit.
- The Cyrillic and Greek search of the diff prints nothing.
- Non-ASCII in new lines: only `·` and `…`, as on `master`, and `──►` in the diagram, which
  ADR-0002 and the architect skill already use.
- No prose line of the diff is longer than 80 characters (counted in characters, not bytes);
  the longer lines are table rows and headers, as on `master`.
- Every path that the new text names exists: `docs/qa/0084.md`, `docs/qa/0075.md`,
  `LayerTable.swift`, `Packages/ClamKit/Sources/SourceAPI/`, `scripts/make-test-sound.sh`,
  `scripts/testflight-tests.sh` and `.swift-format`.
- Every section that it names exists: E-01 "Layout", "Commands" and "The Xcode project"; E-02
  "Modules" and "The test sound"; CONTRACTS "The contract suite" and "Positions".

### Findings

Blocking (the reason for FAIL):

- **B1. OVERVIEW, row `scripts/`, a fact changed in the rewrite.** The draft said "plus two
  that no `make` target runs: `testflight-tests.sh` … and `make-test-sound.sh` …". The file now
  says "No `make` target runs two of the scripts." Read as written, that says no target runs two
  scripts. That is false: `make check` runs `build.sh`, `test.sh`, `ui-test.sh` and
  `archive.sh`; `make build` runs `build.sh`, which runs `pick-simulator.sh`; `make clean-check`
  runs `clean-check.sh` and `clean-copy.sh`. The meaning of the draft, "two of the scripts are
  run by no `make` target", is lost. OVERVIEW is read before every task. Fix: name the two,
  for example "No `make` target runs `testflight-tests.sh` or `make-test-sound.sh`."

Non-blocking (follow-ups):

- N1. E-01, the order of work: "(`docs/qa/0084.md`)" backs "It was merged after T8", but
  that report does not say so. The order came from the QA hand-off of #84, which became the
  comment on #60. The fact is right: PR #86 merged before PR #87. A pointer to #60, or to the
  two pull requests, would back it.
- N2. OVERVIEW, the last paragraph: "The ticket that does each of the two updates "Modules" and
  its diagram." can be read with "the two updates" as a noun phrase. "Each ticket that does one
  of the two updates …" reads one way only.
- N3. The `Updated:` rule. The E-01 History says the header date is the date of the newest
  History line, whoever adds it. `docs/specs/README.md` defines no such rule, and E-02 (header
  2026-12-02, newest line 2026-12-05) and E-03 (header 2026-11-30, newest line 2026-12-01)
  do not follow it. The choice is sound, but a rule stated in one spec's History binds no other
  spec. If it is to hold for all specs, it belongs in rule 5 or in the template of
  `docs/specs/README.md`, as one yes/no question to kyukhin.
- N4. Code comment out of step with the corrected OVERVIEW: `Packages/ClamKit/Package.swift`
  says of `ContractSuite` "Only test targets depend on it (ADR-0002, rule 7)"; the reference is
  the row of `ContractSuite`. For a later code ticket.
- N5. The E-02 header still says "Tickets: none yet", though #99 to #108 exist. The dispatcher
  writes those numbers (`docs/specs/README.md`, after the template).

One summary line for the PR: `QA: lint clean, tool 430 pass, docs only; one rewritten sentence is false`

## Check 2 — 2026-12-06 — PASS

The architect's fix of B1, N1 and N2, in the same uncommitted worktree.

### Build and tests

| Command | Result | Tests | Warnings |
|---|---|---|---|
| `make lint` (in the worktree) | exit 0 | — | 0 |
| `make test-tools` (in the worktree) | exit 0 | 430 tests in 16 suites passed (79 s) | 0 |
| `git diff --check` | no output | — | — |

### The fixes

| Finding | How checked | Result |
|---|---|---|
| B1: OVERVIEW, row `scripts/`, now "No `make` target runs `testflight-tests.sh` or `make-test-sound.sh`." | `Makefile`: no target and no recipe names either script; the scripts that the targets run (`build.sh`, `test.sh`, `ui-test.sh`, `archive.sh`, `clean-check.sh`, `clean-copy.sh`, `testflight.sh`, `swift-format.sh`, `pick-simulator.sh`) do not call them; `.github/workflows/ci.yml` runs only `make check` and `make build test` | fixed: the sentence is true |
| N1: E-01, the order of work, now cites the two pull requests and the comment on #60 | `gh pr view 86`: merged 2026-12-01T15:21:13Z; `gh pr view 87`: merged 2026-12-02T04:13:51Z; the comment "Follow-ups from QA of #84" on #60 says "T8 (#58) was merged first" | fixed: dates and pointer right |
| N2: OVERVIEW, the last paragraph, now "Each ticket that does one of the two updates …" | read | fixed: reads one way only |

N3, N4 and N5 stay follow-ups, as in check 1.

### Nothing else changed

No copies were kept after check 1, so the current `git diff` was compared hunk by hunk with
the diff that check 1 read. `docs/architecture/CONTRACTS.md` and
`docs/architecture/adr/0003-media-source-contract.md` are the same as in check 1 (15 and 53
changed lines). `docs/architecture/OVERVIEW.md` differs only in the two sentences of B1 and N2.
`docs/specs/E-01-project-skeleton.md` differs only in the order paragraph: one line more, 43
instead of 42. Its History line of 2026-12-06 already names that paragraph. `git status`: the
four files and this report, nothing else.

### The plain-English reports

`OVERVIEW-ste.md` and `E-01-project-skeleton-ste.md` were updated at 13:02, after check 1. They
record round 2: the old and new sentences of B1, N1 and N2, and why each changed. A script
checked every paragraph of `work/overview-after.md` (13) and `work/e-01-after.md` (10)
against the files, with the line breaks and the bullet and quote marks taken out. Every
paragraph is in the file word for word. The table cells match with only the closing period of
the extract taken out, and two rows written as "cell: cell". So the reports describe the files
as they are.

### Security and language

The diff has no Cyrillic or Greek text. No prose line is longer than 80 characters. The new
text holds no secret: two pull request numbers, two dates and an issue number.

### Findings

Blocking: none.

Non-blocking (follow-ups): N3 (the `Updated:` rule, a question for kyukhin if it is to hold for
every spec), N4 (the `Package.swift` comment "ADR-0002, rule 7"), N5 (the E-02 header "Tickets:
none yet"), as in check 1.

One summary line for the PR: `QA: lint clean, tool 430 pass, docs only, check 1 findings fixed`
