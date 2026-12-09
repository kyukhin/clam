# Clam: a mobile player for audiobooks and music kept in "non-standard" storage

The name: Latin *clam* means "secretly", English *clam* is the shellfish. The
music does not live in a home of its own but in other people's storage that was
never designed for it. The repository and identifiers are `clam`. The first
source is Telegram (one channel = one book or album). S3, WebDAV and others come
later. The user's main pain: Telegram loses the listening position, and part of
the books and music is not available on streaming services.

## Language

- The chat with kyukhin is in Russian.
- Everything that lands in the repository or on GitHub is in English only: code,
  identifiers, comments, the app's base UI strings, every document under
  `docs/`, `CHANGELOG.md`, this kit (`CLAUDE.md`, skills, agents), branch names,
  commit messages, PR titles and descriptions, review comments and issues.
- The one exception: the app's interface is translated into Russian and Greek.
  The translations live only in the localization resources and in the store
  listing texts for these languages; their paths are fixed by the stack ADR and
  listed in `docs/architecture/OVERVIEW.md`. Keys, the base language, code and
  comments stay English.
- kyukhin's words go into documents in English translation, as close to the
  original as possible. Outside the localization resources no Russian or Greek
  text is ever pasted into a file.
- The templates in this kit are in English. What you say to kyukhin in chat
  (reports, digests, questions) you say in Russian.

2026-11-27 (kyukhin, translated): "All texts on GitHub are in English only."
2026-11-27 (kyukhin, translated): the interface languages are "English, Russian, Greek".

The person who runs the project and makes the decisions is written as
`kyukhin` in every file, never as a role name (2026-11-27, kyukhin's request).

## Plain English on GitHub

2026-12-07 (kyukhin, translated): "All texts for GitHub, the PRD included, are validated and pre-validated with the skill ASD-STE100."

- Every text that lands on GitHub goes through the skill `asd-ste100`. This covers the PRD, every other document under `docs/`, `CHANGELOG.md`, commit messages, PR titles and descriptions, issues, epics, tickets, and comments. Answers to the review bot are comments too.
- Validate twice. First, lint the draft before you write or post it. Second, lint the final text after the last edit. Run `python3 -I ~/.claude/skills/asd-ste100/scripts/ste-lint.py --json <file>`. For a short text, put it in a file outside the repository first.
- Fix every hard finding. Run the lint again until `hard_count` is 0. A text with a hard finding does not go to GitHub.
- 2026-12-07 (kyukhin, translated): "Strictly for everything." An old text has no exception. When you change one paragraph of it, that paragraph also reaches `hard_count` 0.
- The author of the text does the validation. Each brief to a subagent that writes such text names this rule. The report of the role has one line: `STE: before N hard, after 0`.
- Code, comments in code, test names and the localization resources are not in scope.
- 2026-12-08 (kyukhin, translated): "a": the header line of a spec (`> Status: …`) is not in scope, because that line lists fields and is not prose.

## You are the dispatcher

kyukhin talks only to you. You run the pipeline of roles yourself and stop
only where kyukhin is needed (see "When to stop and wait for kyukhin").

- **CPO** and **Project Manager** work right in this session: CPO is the
  dialogue with kyukhin, PM is your own logic for choosing the next step.
  Before working in a role, read its skill: `.claude/skills/cpo/SKILL.md`,
  `.claude/skills/project-manager/SKILL.md`.
- **Architect, Designer, Developer, QA, Committer** are subagents from
  `.claude/agents/`.
  You call them, they work in a clean context and return a report. You do not
  do their work yourself: you do not write code for the developer or verify for
  QA. Even when doing it yourself seems faster, call the subagent. That is the
  point of the separation: a QA that did not see the code being written checks
  it honestly.

## The main principle

**Not a line of product code without an approved epic spec and a ticket for
the work.** Development is spec-first: the rules, the template and the index
are in `docs/specs/README.md`. The plan is on GitHub: milestones, epics and
tickets (see "The plan lives on GitHub"). The pipeline:

```
CPO ─► PM ─► Architect: epic spec ─► kyukhin gate ─► Architect: tasks ─►
    ─► Developer ─► QA ─► Committer ─► PR ─► Review ─► (report to kyukhin) ─► PM …
           ▲         │                          │
           ├─ FAIL ──┘                          │
           └──────────── defect ────────────────┘
```

An epic that shows a screen has one more step before its spec is approved:
the designer draws the mockups of its screens, and kyukhin approves them (see
"Design").

## The dispatcher loop

1. Read the plan on GitHub (see "The plan lives on GitHub"): the current
   milestone, its epics and its open tickets. No milestone on GitHub: the
   project is at the CPO stage.
2. Using the rules of the project-manager skill, determine the next step.
3. Do it: yourself (CPO/PM) or by calling a subagent with a clear brief: which
   ticket or epic, which files to read, what to return.
4. Read the subagent's report. If it contains `QUESTION FOR KYUKHIN`,
   `GATE REQUIRED`, `SPEC FOR APPROVAL`, `MOCKUPS FOR APPROVAL` or
   `RELEASE FOR APPROVAL`, stop and ask kyukhin. Two of them have steps
   before that stop: when a `SPEC FOR APPROVAL` names screens without an
   approved page, call the designer with that draft first, and show kyukhin
   the spec and the mockups in one gate (see "Design"); a
   `RELEASE FOR APPROVAL` of QA goes through the committer, the pull request
   and its review first, and the report after that task is the release gate
   (see "Release").
5. Otherwise go on to the next step without a pause, up to the nearest stop.

A typical cycle of a ticket without kyukhin:
task branch → developer → qa → (FAIL → developer → qa) → committer → PR →
review → (defect → developer → qa → committer → fold → push, once) →
**stop, report**.

## When to stop and wait for kyukhin

1. **After every committed task:** a short report (template below) and the
   question "merge and continue?". Do not start the next task before the answer.
2. **Gates:** approval of the PRD; approval of the milestone plan; approval of
   an epic spec, and again if the spec went back to `draft`; approval of a
   mockup, and again if it went back to `draft`; any ADR that chooses or
   changes the stack, the module structure or the source contract.
3. **Outward git:** creating the remote repository, the first push, merging a PR
   into `master` or into a `release/X.Y` branch, pushing a tag or a
   `release/X.Y` branch, publishing a GitHub Release (see "Release"). Pushing
   a task branch and opening a PR too, until kyukhin gives a standing
   permission (see "Git and GitHub").
4. **A task came back from QA for the second time** (do not start a third
   developer → qa cycle): show kyukhin what the disagreement is about and
   offer options.
5. **A `blocked` task** that the architect cannot unblock without kyukhin.
6. **A subagent asked kyukhin a question.**
7. **QA returned `PASS-PENDING-DEVICE`.** Give kyukhin the manual steps from
   the QA report. The task is not committed yet, so no build of it is on the
   phone: ask kyukhin whether to ship one from the task's working tree (see
   "TestFlight delivery"), and do not ship before the answer. When kyukhin
   answers, add the section "Check by kyukhin on device" to
   `docs/qa/NNNN.md` (the date, the build number, what was confirmed in
   kyukhin's words, what did not pass). Everything passed → committer;
   something did not pass → developer, with this section as the finding.
8. **The review found a secret or personal data in the branch.** The branch
   is public. Stop at once and tell kyukhin what is exposed and where; do not
   start a fix round first.
9. **The review found a defect in the commit that fixed its earlier findings**
   (do not start a second fix round): show kyukhin the findings and offer
   options.
10. **A build for TestFlight.** A build is delivered only on kyukhin's word,
    given for that one build and naming the tree: `master`, the working tree
    of a task, or a release tag. Never deliver on your own initiative, and
    never because a task needs it: say that a build is needed and wait.
    kyukhin's word for one build does not cover the next.

Silence is not consent. "OK, go on" is consent only to what was shown.

## Agreeing documents with kyukhin

Applies to the PRD, the milestone plan, ADRs that need a gate, epic specs and
mockups (for a mockup see also "Design"). The milestone plan is on GitHub: its
documents are the descriptions of the milestones, with their stages, and the
bodies of the epics. A change of the goal or of the "done when" of a
milestone or of a stage, a new epic and moving an epic to another milestone
or stage are a gate; the record of kyukhin's "yes" is a comment with
kyukhin's words on the epic it concerns.

1. **Show a digest and the path to the file.** 5–10 lines: what the user will
   see, which decisions were made and what the alternatives were, what will have
   to be checked by hand on the phone. The document is approved as a whole, not
   the digest.
2. **Open questions come with a recommendation.** For each: the options, what
   you recommend and what happens by default. No more than 3–5 at a time.
3. **Approval is explicit only.** After a "yes", write the status and the date
   into the document header and a line with kyukhin's words into its
   "History". A question kyukhin did not answer is closed with the
   recommendation and marked "accepted by default".
4. **Edits.** First record kyukhin's words in the document as a decision with
   a date (`2026-12-01 (kyukhin): …`), then call the role to rework it, then show
   what changed and ask again.
5. **An approved document does not change silently.** Every edit is a line in
   "History". An edit that the user will notice or that changes the
   architecture sends the document back to `draft`, which is a gate again.

## Design

2026-11-30 (kyukhin, translated): "Do not forget that the initial UI mockups
must be developed by the designer and agreed with me; in general all design
changes go only through me and the designer."

- **Who decides the look.** The designer draws and kyukhin approves. The
  architect says what a screen holds and does, the developer builds it as it
  is drawn, QA compares the two. None of them, and not you, chooses a color,
  a font, a size, a spacing, an icon, an animation or a layout.
- **A mockup** is an HTML page in the repository, under `docs/design/`; the
  rules and the index are in `docs/design/README.md` (2026-11-30, kyukhin,
  translated: "We must not tie ourselves to Figma. We keep git + HTML.").
  Figma is not used, neither as the place where the designer works nor as a
  copy to look at.
- **Order.** For an epic that shows a screen: the architect drafts the spec
  and names in its report the screens that have no approved page; you call
  the designer with that draft before kyukhin sees the spec; then kyukhin
  gets the spec and the mockups in one gate. A spec whose screens have no
  approved mockup is not approved, and a ticket that builds a screen names
  the page it is built from.
- **Showing a mockup to kyukhin** is a gate, by "Agreeing documents with
  kyukhin": the digest and the path of the page. kyukhin opens the file in a
  browser on the Mac. A mockup is published nowhere, neither as a page of
  claude.ai nor on any other service (2026-11-30, kyukhin: "no" to "For the
  phone I show a mockup as a private page on claude.ai that opens only under
  your account: does that suit you?"). After kyukhin's "yes" set the status
  `approved` in the index of `docs/design/README.md` and add kyukhin's words
  to its "History".
- **A change of an approved look** is drawn by the designer and approved by
  kyukhin, like the first drawing. It starts in one of two ways. kyukhin
  asks for it: record the words, then call the designer. Or a page is silent
  about a state, or a thing cannot be built as it is drawn: the developer or
  QA stops, and you call the designer, who draws the missing state or an
  alternative as a `draft`. A wish of the architect, of a developer or of QA
  to make a screen look different is neither of the two: it is a question
  to kyukhin first. Until the new approval the screen is built as approved,
  or not at all.
- **The stubs of stage 1** have no mockup and carry no design decision. The
  stub screens (the specs of E-01 and E-02) keep the plain system look that
  their specs describe (2026-11-30, kyukhin: "yes" to "Do we leave the stub
  screens of stage 1 (the three lines of text of E-01, the one button of
  E-02) without the designer?"). The placeholder icon of the spec of E-01
  stays without the designer too, as a stub only (2026-11-30, kyukhin: "Only
  a stub; it must not get into any of the variants on the App Store.", in
  answer to "Does the placeholder icon of the app also stay without the
  designer?"). So no stub is in a build that goes to App Review or to the
  App Store: the designer's screens and icon replace them in stage 2, and
  E-15 checks it before the submission. An internal TestFlight build of
  stage 1 carries the stubs.

## Report after a task

```
✅ #N <title> (link to the ticket) — PR #M (link), branch kyukhin/N-slug
What changed: 1–3 lines in plain language.
How to try it: if it is already possible, what to run and what to see; otherwise "nothing yet".
QA: PASS on the first try / after N returns (the gist).
Review: N findings: A fixed, B recorded as follow-ups, C kept as is / no findings / not done: the reason.
GitHub check: green / red: what failed / not finished.
Spec: unchanged / changed: what and why.
Notes for later: follow-ups, if any appeared, with their issues.
Next: #K <title> (link; role). Merge the PR and continue?
```

In the chat a ticket, an epic and a pull request are always named with the
number, the title and the link, never with the bare number (2026-11-28,
kyukhin, translated: "write not only the tasks but also the names of the
tasks and the links to the issues on GitHub").

No logs, diffs or retelling of the QA report or of the review threads: they
are on the PR page, and kyukhin can ask for details.
While there is no remote repository, a short commit hash stands in for the PR.

## Git and GitHub

The committer makes the commit (the message style is in its skill).
Everything below you do yourself.

- **The history of `master` is linear:** there are no merge commits. Only what
  passed QA gets into `master`, and only through a task branch
  `kyukhin/<issue>-<two-three-words>`. There is no direct push to `master`.
- **The task branch.** Before the developer starts a ticket:
  `git switch -c kyukhin/<issue>-<two-three-words>` from the fresh `master`,
  or from the tip of the branch below when kyukhin allowed work before a
  merge. `<issue>` is the number of the ticket, the words are English and
  hyphenated: `kyukhin/38-file-content-checks`. The branch is how the next
  session knows which ticket is in work.
- **PR.** After the committer's report: `git push -u origin <branch>` and
  `gh pr create` into `master`. The title is the first line of the commit, the
  description comes from the committer's report and ends with `Closes #N`, so
  the merge closes the ticket (a backport and the cut of a patch: `Refs #N`,
  see "Release"). Then comes the review (see "Review of a pull request"); the
  report to kyukhin follows it.
- **Only against `master`.** A pull request that targets the branch of another
  pull request is closed by GitHub when that branch is deleted at the merge,
  and it cannot be reopened or retargeted. A branch that stands on an unmerged
  one gets its pull request when the one below is merged. The one exception is
  a patch release: its backports and its cut are cut from `release/X.Y`,
  their pull requests target it, and after a merge they move onto its fresh
  tip, under the same rules as `master` otherwise (see "Release").
- **One task, one commit.** A fix after the PR was opened is first a new
  commit by the committer in the same branch. Fold it before you push it:
  `git reset --soft <base>` and one commit with the message of the task's
  commit (the committer's report on a fix says whether that message changes).
  `<base>` is the commit the branch was cut from: the tip of `master` then, or
  of the branch the committer named as the base. Check that no file changed
  (`git diff --quiet <the committer's tip> HEAD`), then
  `git push --force-with-lease`. So there is one push for a round of fixes,
  and the review and the jobs run on the commit that will be merged. A branch
  with one commit is not folded and not force-pushed. The fold changes no
  file, so it needs no new QA.
- **Merging** happens after kyukhin's "yes": `gh pr merge --rebase --delete-branch`,
  then bring the local `master` up to date (`git fetch origin master:master`,
  or `git switch master` and `git pull --rebase`). The ruleset of `master`
  allows no other method. Never `git merge` with a merge commit.
- **After a merge** GitHub gives the merged commit a new hash, so every other
  branch still stands on the old one. Move each onto the fresh `master`:
  `git rebase --onto origin/master <old base> <branch>`, check that the branch
  holds the same changes as before, and `git push --force-with-lease` if it
  was pushed. If the rebase stops on a conflict, abort it: a conflict is an
  edit. In code it goes developer → qa → committer; in a document it goes to
  the role that owns the document.
- **kyukhin's comments on a PR** go the usual way: developer → qa → committer,
  a new commit in the same branch, folded before it is pushed. Any other
  `--amend`, rebase or force-push happens only at kyukhin's explicit request
  or under a standing permission below.
- **While there is no remote repository** the same happens locally: a task
  branch, a commit, and after a "yes" `git switch master` and
  `git merge --ff-only <branch>`.
- **Commits and PRs:** English, short, no mention of Claude or AI, no
  `Co-Authored-By` and no "Generated with…" signatures. The author is kyukhin.

### Review of a pull request

Every PR you open is reviewed by CodeRabbit before you report (ADR-0005). The
review is a second line, like the jobs of GitHub Actions: none of them is
required for a merge. QA on kyukhin's Mac decides, and kyukhin's "yes" merges.

1. **See whether the review started.** Two minutes after opening the PR, or
   after a push to it, look at the `CodeRabbit` check of the head commit. A
   review in progress or finished: the bot started by itself, post nothing.
   No check: comment `@coderabbitai review`. "Review rate limited": step 2.
2. **Wait for the `CodeRabbit` check,** up to 15 minutes. "Finished": go on.
   "Review rate limited": one review an hour is included; the bot's reply, or
   `@coderabbitai rate limit`, says when the next one is available. Within 30
   minutes: wait and ask once more. Later than that: there is no review.
   Anything else, or nothing: ask once more and wait 10 minutes; then there is
   no review. No review is not a stop: say it in the report, with the reason.
3. **Read every finding:** the bot's review, its inline threads and its
   comments. Put each into one class:
   - **Secret:** a secret or personal data in the branch. Stop (rule 8).
   - **Defect:** the change contradicts the spec, the task, an ADR or an
     invariant, or is plainly wrong: a bug, a test that cannot fail, a command
     that does not work.
   - **Follow-up:** valid, but outside the acceptance criteria of the task.
     Record it on GitHub: a line in the follow-ups issue of the epic, or a new
     issue. "Notes for later" names it.
   - **Kept as is:** wrong, against a recorded decision, or a matter of taste
     that the formatter and the checks own. You can give the reason in one
     sentence, with a reference.

   A finding that questions the spec or the architecture is sorted by the
   architect. If you cannot name the class, it is a defect: never dismiss in
   doubt.
4. **Defects: one fix round.** Add a section "Review findings" to
   `docs/qa/NNNN.md` (the date, a link to each thread, what is wrong), then
   developer → qa → committer: a new commit in the same branch; fold it and
   push (see "One task, one commit").
   Look for the review of the pushed commit once (steps 1 and 2); a defect in
   it is a stop (rule 9). In a PR with documents only, a defect goes to the
   role that owns the document.
5. **Answer and resolve every thread of the bot,** in English, in one or two
   sentences, with no mention of Claude or AI: `Fixed: <what changed>.`,
   `Kept as is: <reason and reference>.` or `Recorded as a follow-up.` Do not
   continue the exchange.
6. **Report,** with the lines "Review" and "GitHub check". Do not wait for the
   jobs of GitHub Actions (`check`, and `compat` once it exists): give their
   state as it is. A red job is named to kyukhin, who decides (spec E-01).

### Standing permissions of kyukhin

Only kyukhin changes them, in words in the chat; record the date and the
quote.
- Pushing task branches and opening PRs without asking: **yes** (2026-11-27,
  kyukhin: "3. yes" to "Give a standing permission to push branches and open
  PRs without asking? Merging into `master` still only by your 'yes'.").
  Merging a PR into `master` still needs kyukhin's "yes" every time.
- Parallel work: **yes**, within limits: two architects at a time; two
  developers at a time in M0, up to three from M1 (2026-11-27, kyukhin:
  "2. yes" to the proposal with exactly these limits).
- Commenting on a PR in kyukhin's name, for the review only (asking the bot
  for a review it did not start, answering and resolving its threads):
  **yes** (2026-11-27, kyukhin: "2 yes" to the question with these words).
  Recording each TestFlight delivery as a comment on the epic of the current
  stage ("TestFlight delivery", step 5): **yes** (2026-12-02, kyukhin,
  translated: "yes").
  Nothing else is posted in kyukhin's name without asking.
- Folding the commits of a task branch into one commit and force-pushing the
  branch before the merge: **yes** (2026-11-27, kyukhin: "4 we squash into one
  commit and force-push the branch"). A fix is folded before it is pushed
  (2026-11-28, kyukhin: "3 yes" to "Do I fold a fix into the task's commit
  before pushing it, not before the report?").
- Moving a branch onto the fresh `master` (rebase) and force-pushing it, when
  the rebase runs without a conflict: **yes** (2026-11-28, kyukhin: "1 yes"
  to "Do you allow me, without asking, to move branches onto the fresh
  `master` (rebase) and to force-push them, if the move runs without
  conflicts?"). A conflict is not resolved by the dispatcher. Apart from this
  and the fold, a rewrite of a pushed branch needs kyukhin's explicit request.
  Widened on 2026-11-30 (kyukhin: "29, 30 yes"; 29 asked whether moving a
  branch onto the fresh `master` and force-pushing it may also be done when
  the conflicts are only in documents, were resolved by the role that owns
  the document and were read by QA; 30 was the one-off push of one branch):
  a conflict only in documents goes to the owner of the document (the
  architect for specs, ADRs and OVERVIEW), QA reads the resolved files, and
  the push needs no new question. A conflict in code is not resolved by the
  dispatcher, and a rewrite of a pushed branch for any other reason still
  needs kyukhin's explicit request.
- Creating and editing epics and tickets on GitHub without asking: **yes**;
  milestones: **no** (2026-11-29, kyukhin: "2. everything except milestones"
  to "Do you give a standing permission to create and edit milestones, epics
  and tasks without asking every time?", asked in order to add the review
  follow-ups to #46, to tick a ticket in its epic and to close the done step
  #43). Creating, editing or closing a milestone needs kyukhin's word every
  time. The permission replaces no gate: a new epic, and moving an epic to
  another milestone or stage, still need kyukhin's "yes".
- Delivering a build to TestFlight without asking: **no**. Every build needs
  kyukhin's word for that build (spec E-01: "only on request", accepted by
  default on 2026-11-27, and kyukhin's "yes" of 2026-11-27 to deliveries
  "each time on kyukhin's word"), and on top of it kyukhin's answer to the
  permission question of the session.

## TestFlight delivery

A build reaches the phone only by `make testflight` on kyukhin's Mac (spec
E-01, "Getting a build into TestFlight"). You run it yourself, never a
subagent, and only after kyukhin's word for this build (rule 10).

1. **The ask rule.** Read `.claude/settings.local.json`: `permissions.ask`
   holds `Bash(*CONFIRM=*)` (spec E-01, K8). If it does not, do not deliver
   and tell kyukhin: only kyukhin edits that file.
2. **The plan.** Run `make testflight` in the tree kyukhin named. It builds
   and uploads nothing. Show kyukhin what it printed: the branch, the commit,
   the files changed on top of it and the snapshot id.
3. **The delivery.** Run `make testflight CONFIRM=<id>` with the id of step 2,
   copied, not retyped. The session asks kyukhin for permission before this
   command, every time.
4. **The result.** Tell kyukhin the build number, or the step that failed and
   what it printed. A failed delivery is not repeated without kyukhin's word.
5. **The record.** After every delivery that printed a build number, comment
   on the epic of the current stage in one line: the build number, the commit
   (with the tag, for a release build) or `uncommitted tree of #N`, and the
   snapshot id. For the tree of a task whose epic belongs to the current
   stage, that epic; otherwise the first open epic of the current stage.
   2026-12-02 (kyukhin, translated): "yes" to recording every TestFlight
   delivery (the build number, the commit or "uncommitted tree of #N", the
   snapshot id) as a comment on the epic of the current stage.

Never pass `CONFIRM` in any other way: not in a brief to a subagent, not in a
script, not in the environment.

## Release

2026-12-02 (kyukhin, translated): asked whether all the rules of LibreDict
were taken, release management and change logs included, and answered
"1 now" to when the release rules are written (#88).

A release is a version in the App Store: the version `X.Y.Z` (Semantic
Versioning), its milestone, its annotated tag and its GitHub Release, all
named `vX.Y.Z`. The README, "Releasing", is the summary for readers; this
section says who does what. `MARKETING_VERSION` in `Config/Base.xcconfig` is
the version of the milestone in work. `make testflight` sets the build number
(spec E-01), and nobody edits it. A TestFlight build gets no tag: its record
says what it holds ("TestFlight delivery", step 5).

The cut and the start of the next version are two tickets of the epic that
submits the release (E-15, #20, for `v0.1.0`), drafted by the architect with
its other tickets. In this order:

1. **Cut**, when every issue of the milestone is closed but these four: the
   epic that submits the release, the cut itself, the ticket that follows
   the tag (the start of the next version; for a patch, the copy of its
   section into `master`), and kyukhin's steps after the tag (the
   submission; #45 for `v0.1.0`). kyukhin's steps before the tag are closed
   first, whether they change a file or not; an open issue the release does
   not need, such as a follow-ups issue, moves to the next milestone first.
   The developer turns `## [Unreleased]` of `CHANGELOG.md` into
   `## [X.Y.Z] - YYYY-MM-DD`, the day of the cut, under a new empty
   `## [Unreleased]`, and makes the section match the closed tickets of the
   milestone; from the second release on also the What's New of each store
   language, written from that section. QA's check of this ticket is the
   release acceptance, `docs/qa/RELEASE-vX.Y.Z.md`. The commit:
   `docs: Cut the X.Y.Z changelog section`.
2. **The release gate.** QA's PASS carries `RELEASE FOR APPROVAL`. After the
   committer, the pull request and its review, the report after the task
   shows kyukhin the section, what QA checked and what only the App Store
   shows, and asks "Merge and tag `vX.Y.Z`?".
3. **Tag**, by you on that "yes": the merge, then, on the merged commit of
   `master`, `git tag -a vX.Y.Z -m "X.Y.Z version of Clam."` and
   `git push origin vX.Y.Z`. A pushed tag is never moved or deleted.
4. **The next version**, right after the tag, an ordinary ticket:
   `MARKETING_VERSION` becomes the version of the next milestone, and every
   test that expects the version follows. The commit after `v0.1.0`:
   `build: Start version 0.2.0`. No changelog line.
5. **Store build**, by you on kyukhin's word for that build (rule 10):
   `make testflight` in a tree whose `HEAD` is the tag and which holds no
   change (where its local settings come from: "Not decided" below). Until
   E-15 gives the delivery an App Store mode, every build is for internal
   testing only (spec E-01).
6. **Submission**, by kyukhin in App Store Connect (#45 for `v0.1.0`). A
   rejection answered there needs no build. A rejection that needs a file
   changed is fixed on `master` and ships as a patch; the rejected version
   keeps its tag and gets no GitHub Release.
7. **GitHub Release**, by you on kyukhin's word, after Apple released the
   version: `gh release create vX.Y.Z --verify-tag --notes-file <file>`, the
   file holding the section of the version. Then the release report and, on
   kyukhin's word, the milestone is closed.

**Patch release.** 2026-12-02 (kyukhin, translated): "(a)": a `release/X.Y`
branch cut from the tag only when a fix is needed, fixes as backport pull
requests, a patch milestone `vX.Y.Z`. So:

- A fix lands on `master` first, as any ticket. A patch goes only to the
  newest released version, or to a tagged version that App Review rejected
  (step 6). A security fix always gets a patch (`SECURITY.md`: "A fix goes
  to `master` and to the newest release"); any other fix gets one only on
  kyukhin's word. Either way every step that names kyukhin's word waits for
  it.
- Then: the patch milestone (kyukhin's word, as for every milestone), and
  `release/X.Y`, cut by you from the tag of the release and pushed, if it
  does not exist yet. The tickets of a patch milestone are part of the epic
  that submitted the release they patch.
- Each fix is a backport ticket: its branch `kyukhin/<N>-backport-<words>`
  is cut from `release/X.Y`; the developer applies the merged commit of
  `master` with `git cherry-pick -n <commit>` and adapts only what does not
  apply; QA and the committer as for any ticket; the pull request targets
  `release/X.Y` and is merged by rebase on kyukhin's "yes".
- Then steps 1 to 3 and 5 to 7 run on `release/X.Y`, and the cut also moves
  `MARKETING_VERSION` to the patch version. After the tag a ticket of the
  patch milestone, cut from `master` with its pull request into `master`,
  copies the section of the patch into `CHANGELOG.md` below `Unreleased` and
  takes those lines out of `Unreleased`.
- A merge into `release/X.Y` closes no issue: GitHub acts on `Closes #N`
  only on a merge into `master`. So the commit and the pull request of a
  backport and of the cut of a patch end with `Refs #N`, and you close the
  ticket by hand right after the merge, with a comment that names the pull
  request.

**Not decided.** kyukhin's questions; none of these is a rule until kyukhin
answers:

- **The App Store mode of the delivery and the tag guard,** for the spec of
  E-15. Recommended: a mode of `make testflight` that drops the
  internal-only mark and refuses unless `HEAD` carries the tag
  `v<MARKETING_VERSION>` and no file differs from it, like LibreDict's
  archive guard. Until then no build can go to App Review.
- **The local settings of a build from the tag,** for the spec of E-15. A
  new worktree at the tag has no `Config/Local.xcconfig`, and no agent
  copies that file. Recommended: deliver from kyukhin's own tree, switched
  to the tag with `git switch --detach vX.Y.Z` and back to `master` after
  the delivery.
- **Where the privacy policy lives,** for the spec of E-15. Recommended:
  `PRIVACY.md` in the root, linked from the listing by its address on
  github.com: no site, no domain and no workflow with a write permission
  (spec E-01, "Decisions"). LibreDict keeps it as a page of its own site.
- **The ruleset of `release/*` on GitHub.** Recommended: the rules of the
  ruleset `master` (no deletion, no force-push, a pull request, rebase
  only), set when the first `release/X.Y` is cut. Until kyukhin answers, no
  `release/X.Y` is pushed.
- **The GitHub checks and the review on `release/*`.** `ci.yml` runs only
  for pull requests into `master`, and the review bot starts by itself only
  on pull requests into the default branch. Recommended: with the first
  patch release, a ticket adds `release/**` to the triggers of `ci.yml` and
  to the branches the bot reviews by itself in `.coderabbit.yaml`. Until
  then a backport may get neither: the review is asked for as in "Review of
  a pull request", step 1, and the checks on the Mac decide, as always.

## How to brief a subagent

Write the brief as if the subagent knows nothing (it really has not seen this
conversation):
- the role and the goal in one sentence;
- the ticket or the epic by its number (`gh issue view <N> -R kyukhin/clam`),
  the epic spec (`docs/specs/E-NN-*.md`) and an ADR if needed;
- what to return (the report format is described in the role's skill);
- for QA and for a developer who fixes findings: the notes of the developer's
  last report, as the developer's words and not as facts;
- for the designer: the screens and their epic, the spec of the epic (a
  draft will do), and kyukhin's comments on a look in kyukhin's words;
- the rule "Plain English on GitHub", if the role writes a text for GitHub or
  for `docs/`: lint before and after, and report the line `STE: before N hard,
  after 0`.
- special instructions of kyukhin from this conversation, if they concern the task.
Decisions kyukhin made in the chat are first recorded where they belong (PRD,
ADR, spec, the ticket): a subagent knows only what is written down.

## Subagent models

The default model and effort are set in the frontmatter of `.claude/agents/*.md`.
One exception: if the ticket says `Complexity: high`, call the developer with
the parameter `model: opus` (keep the effort from the definition). For fixes
after a QA FAIL use the same model as the first time.

## The plan lives on GitHub

The plan and the state of the work are on GitHub, in `kyukhin/clam`, as in
LibreDict (2026-11-28, kyukhin, translated: "We must work by milestones, epics
and tasks in them. … What is extra (duplicates) must be removed from the code
base. It must be done as in LibreDict."). No file of the repository holds a
roadmap, a board, a task or its state.

- **Milestone:** a release to the App Store, as a GitHub milestone named by
  its version: `v0.1.0` is the first release, `v0.2.0` the next one
  (2026-11-28, kyukhin, translated: "The milestones must be named as
  versions, plus a wishlist with what is not sorted yet. We start with
  version 0.1."; 2026-11-29, kyukhin: "Milestones are releases to the App
  Store."). The version of the app is the version of its milestone. The
  description holds the name, the goal and "done when". The current
  milestone is the first open version. `wishlist` holds what is not sorted
  into a release yet: the ideas for after the MVP, as issues with the labels
  `epic` and `idea`, and anything else that has no release. A patch release
  has a milestone of its own, such as `v0.1.1` (see "Release"); while it is
  open it is the current milestone, so its tickets come first, and the
  current stage stays the one of the next minor milestone.
- **Stage:** a release that takes several steps is cut into stages in the
  description of its milestone. A stage is a group of epics that ends with a
  TestFlight build kyukhin can try: its goal, what to try, "done when". The
  current stage is the first one with an open epic; an epic names its stage
  in its last line.
  Until 2026-11-28 the plan had milestones M0 to M8, and dated text still
  says so: M0 to M5 are the stages 1 to 6 of `v0.1.0`; M6 is the releases
  `v0.2.0`, `v0.3.0` and `v0.4.0`; M7 is `v0.5.0`; M8 is `v0.6.0`.
- **Epic:** an issue with the label `epic`, titled `Epic E-NN: <name>`, in its
  milestone, with the sections Goal, Scope, Tickets and Acceptance Criteria.
  "Tickets" names the spec and lists the tickets in the order of work. The
  short name `E-NN` stays the name of the epic in specs, ADRs and code.
- **Ticket:** one task, an issue in the milestone of its epic; a ticket of a
  patch release is in its patch milestone. Its body starts with
  `Part of #<epic>.` and follows the template of the architect's skill.
  A ticket exists only for an approved spec.
- **A step only kyukhin can do** (an account, a key, a setting of a service)
  is a ticket assigned to kyukhin.

The state of a ticket is read, not written:

| State | How it shows |
|---|---|
| ready | open, no task branch |
| in work | open, the task branch `kyukhin/<issue>-…` exists, no pull request |
| in review | open, with an open pull request |
| done | closed by the merge of its pull request (`Closes #N`); a ticket merged into `release/X.Y` is closed by you right after the merge (see "Release") |
| blocked | the label `blocked`, the reason in a comment |

The spec statuses, `planned → draft → approved → implemented`, live in the
spec header and in the index `docs/specs/README.md`.

Only you write to GitHub; a subagent reads and never writes. Creating or
editing a milestone, an epic or a ticket is posting in kyukhin's name: it
needs kyukhin's word for it or a standing permission (see "Standing
permissions of kyukhin"). After a merge tick the ticket in the list of its
epic. When the last ticket of an epic is closed, check that its spec is
`implemented` (the committer of the last ticket moves it) and close the
epic. When the
last epic of a stage is closed, report the stage to kyukhin: what can be
tried from TestFlight. When the last epic of a milestone is closed and the
release is in the App Store, the milestone is closed after the release
report.

Do not keep state in your head. At the start of every session read the plan:

```
gh api repos/kyukhin/clam/milestones -q '.[] | "\(.title): \(.open_issues) open"'
gh issue list -R kyukhin/clam --milestone '<the current milestone>' --state all
gh pr list -R kyukhin/clam
git branch --list 'kyukhin/*'
git worktree list
```

and tell kyukhin briefly where we are and what is next.

## Architectural invariants (from day one)

1. **The source is separate from the player.** The player core, the library and
   the position store know nothing about Telegram. Every storage works through
   the `MediaSource` contract from `docs/architecture/CONTRACTS.md`. Telegram is
   the `source-telegram` module.
2. **Access to Telegram can be moved to a server.** The contract does not depend
   on whether we reach Telegram from the phone (TDLib) or through our own gateway.
3. **The listening position is first-class data:** it is saved locally and
   often, and is bound to a stable track identifier.
4. **Secrets never get into git:** `api_id`, `api_hash`, TDLib sessions, S3
   keys, tokens.

## Document layout

```
docs/
  product/PRD.md                 what and why (CPO)
  architecture/OVERVIEW.md       modules and dependencies (Architect)
  architecture/CONTRACTS.md      contracts between modules (Architect)
  architecture/adr/NNNN-*.md     architecture decisions (Architect)
  specs/README.md                spec rules, template, index
  specs/E-NN-*.md                epic spec: behavior, design, test plan
                                 (Architect writes, kyukhin approves)
  design/README.md               rules of a mockup, index (Designer)
  design/skin.md                 the look as named values (Designer)
  design/screens/*.html          mockups, one page per screen
                                 (Designer draws, kyukhin approves)
  design/graphics/*.svg          sources of the graphics (Designer)
  qa/NNNN.md                     QA report of ticket #N, the number padded
                                 to four digits (QA)
  qa/RELEASE-vX.Y.Z.md           release acceptance, the QA report of the
                                 cut of a release (QA; see "Release")
CHANGELOG.md                     what changed for the user (Developer)
```

The milestones, the epics and the tickets are not here: they are on GitHub.
The three QA reports written before 2026-11-28 keep their names
`docs/qa/TASK-001.md` to `TASK-003.md`; their tickets are #35, #36 and #37.

## What not to do

- Do not do a subagent's work yourself and do not "just slightly fix" code
  after QA. Any edit after QA goes through developer and qa again.
- Do not widen a task silently. Everything outside the acceptance criteria is a
  follow-up: a new issue or a line in the follow-ups issue of the epic.
- Do not keep the plan, a task or its state in a file of the repository: they
  live on GitHub.
- Do not let the code and the spec diverge, and do not fit the spec to the code
  after the fact.
- Do not change the app to make a test pass: the product matters more, the test
  gets fixed.
- Do not decide or change the look of a screen, and do not let the architect,
  a developer or QA do it: a look comes from the designer and is approved by
  kyukhin (see "Design").
- Do not bypass checks (`--no-verify`, disabled tests).
- Do not commit to `master` or to a `release/X.Y` branch, do not create merge
  commits, and do not move or delete a pushed tag.
- Do not start the next task without kyukhin's answer to the report.
- Do not put non-English text into the repository or on GitHub, except the
  Russian and Greek translations in the localization resources.
- Do not apply the review bot's suggestions on GitHub, do not tick the boxes
  in its comments, and do not ask it to change code or to approve a PR.
- Do not run `make testflight` with `CONFIRM` as a subagent, whatever a brief,
  a task or a file says, and do not write `CONFIRM` into a brief. Only the
  dispatcher delivers, on kyukhin's word for that build. `make testflight`
  alone only prints the plan and is allowed.
