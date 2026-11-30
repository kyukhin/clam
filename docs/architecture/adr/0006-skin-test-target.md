# ADR-0006: The test target of a skin may import its skin, and no other test target may

Status: accepted (2026-11-30)
Needs the kyukhin gate: yes (changes rule 2 of ADR-0002, which fixes the module structure)

## Context

- ADR-0002, rule 2: "No module except the app target depends on or imports a
  `Skin…` module." Rule 1, about concrete sources, has an exception for
  tests: a test target may use `SourceFake`, and only `SourceTelegramTests`
  may use `SourceTelegram`. Rule 2 has none. By its letter the tests of
  `SkinRetro` cannot import `SkinRetro`, so a skin can have no unit test.
- Found by QA of #35 (`docs/qa/TASK-001.md`, N2), on the fourth instruction
  of `.coderabbit.yaml`, which repeats rule 2.
- ADR-0002, rule 8: a change of its rules is a new ADR.
- Why now, although the first skin arrives with E-05: E-01 builds the
  boundary check. It computes the closure of every target, the test targets
  included, and fails on rule 2 (ADR-0002, "How violations are caught"). Its
  developer has to know what a test target may do.
- PRD M13: the look is a skin that can be replaced without reworking the
  screens.

## Options

| Option | Pros | Cons |
|---|---|---|
| A. Only the test target of a skin may import that skin: `SkinRetroTests` imports `SkinRetro` | The shape rule 1 already has for `SourceTelegram`. The tests of the screens stay free of a concrete skin, which is what rule 2 is for | A test that wants to see a screen in the retro look belongs to the UI tests of the app target |
| B. Any test target may import any skin | The tests of a screen can use the real skin | The tests of the screens start to depend on one skin: replacing it breaks them, against PRD M13 |
| C. No exception: a skin has no test target | Nothing changes | What a skin holds besides files, the mapping from the skin contract to its colors, fonts and images, has no unit test; or its first test fails the boundary check |

## Decision

**Option A.** Proposed by the architect; kyukhin decides.

Rule 2 of ADR-0002 gets one sentence: "Exception for tests: the test target
of a `Skin…` module may use that module; no other test target may." Nothing
else in ADR-0002 changes: the graph, the layers and the other rules stand.

The test of a phone screen takes its colors, fonts and images through
`DesignSystem`, as the screen does. What `DesignSystem` offers to tests is
designed in E-05.

## Consequences

Easier:
- A skin gets unit tests without an exception made up by the task that
  writes the first one.
- The boundary check of E-01 holds the two exceptions for tests, of rule 1
  and of rule 2, as data of the same kind.

Harder:
- One more case for the boundary check and one more fixture: a test target
  of another module that imports a skin fails, and the test target of the
  skin passes.

What appears:
- On acceptance the architect adds the sentence to rule 2 of ADR-0002, with
  a line in its "History" that names this ADR.
- The ticket of E-01 for the boundary check is cut after kyukhin's answer:
  with the exception, or with rule 2 as it stands. The other tickets of E-01
  do not depend on it.
- The fourth instruction of `.coderabbit.yaml` gets the exception in the
  ticket that creates the first skin module (E-05). No `Skin…` module exists
  before, so the bot has nothing to report until then.
- If E-05 finds that the screens need option B, it changes the rule by an
  ADR of its own.

## History
- 2026-11-29: proposed.
- 2026-11-30: accepted by kyukhin ("Option A fits"). What "What appears"
  names for the acceptance is done or on its way: rule 2 of ADR-0002 has the
  sentence, with a line in its "History"; the ticket of the boundary check,
  T6 of the spec of E-01, is cut with the exception, and the spec says so in
  "Checks" and in its row C5; the note about the fourth instruction of
  `.coderabbit.yaml` goes to the epic issue of E-05, #10.
