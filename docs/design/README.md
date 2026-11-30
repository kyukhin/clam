# Design: mockups, the skin and the graphics

The look of Clam lives in this folder. The designer draws it and kyukhin
approves it; every other role builds and checks against what is here and
changes nothing of it (CLAUDE.md, "Design").

## Rules

1. **Read first.** Before a screen is specified, built or checked, read the
   page of that screen and `skin.md`.
2. **A mockup is an HTML page,** one file per screen:
   `docs/design/screens/<screen>.html`. The page holds its styles and its
   graphics in itself (CSS and inline SVG) and has a `<title>` that names the
   screen. It loads nothing from the network, and it needs no script to be
   seen. It opens in a browser straight from the disk: that is how kyukhin
   looks at it, and it is published nowhere (CLAUDE.md, "Design").
3. **What a page shows.** The screen in the size of the reference phone, in
   points. Which phone that is, is no matter of look: the spec of E-05 names
   it, and `skin.md` repeats it. Every state that the spec of the epic or the
   PRD names for the screen (empty, loading, playing, an error, no network)
   is a frame of its own with its name above it. Next to the frames the page
   lists what a picture cannot show: what moves and how, the VoiceOver label
   of every control, and the size of every tap target.
4. **Real size.** A frame is drawn in the points of the reference phone, one
   CSS pixel for one point. On a wide window the frames stand side by side,
   on a narrow one under each other.
5. **Statuses:** `draft` (drawn, kyukhin has not approved it) → `approved`
   (kyukhin's "yes"; the dispatcher writes it, never the designer). The
   status is in the index below. A change of an approved page sends it back
   to `draft`, and nothing is built from a `draft`.
6. **The skin description,** `skin.md`: the colors, the fonts, the sizes and
   the spacing of the look, each as a named value. A page uses these names
   (CSS custom properties) and no value of its own.
   The UI kit of the app is built from the same names: the look is a skin
   that can be replaced (PRD, M13).
7. **Graphics.** The sources are SVG files under `docs/design/graphics/`.
   Every graphic is drawn by us: no icon, logo or name of Winamp or of anybody
   else (PRD, Q9), and no file brought in from outside.
8. **Fonts and other files of others.** A page uses a system font, or a font
   file that is already in the repository with its license recorded by the
   architect. The designer adds no third-party file: it names the font the
   look needs, the architect checks its license and records it, and kyukhin
   approves the font with the page that uses it.
9. **Texts** in a page are English, as everywhere outside the localization
   resources (CLAUDE.md, "Language"). Samples in Russian and in Greek, which
   the display font and the long strings need, wait for an exception to that
   rule and to the `language` check; the spec of E-05 decides it.
10. **kyukhin's decisions** are recorded in "History" with the date and the
    words: `2026-12-01 (kyukhin): …`.
11. **Not here:** the plan and the state of the work (they are on GitHub),
    the behavior of a screen (the spec of its epic), app code and the asset
    catalog of the app (the developer makes them from the sources here).

The stubs of stage 1 of `v0.1.0` have no page and no source here: the screens
of the specs of E-01 and E-02 keep the plain system look that their specs
describe, and the placeholder icon is the one the spec of E-01 decides. They
are stubs only, and none of them is in a build that goes to the App Store
(CLAUDE.md, "Design").

## Index

| File | Status | Screen and epic |
|---|---|---|

No page yet. `skin.md` and the first pages come with E-05 (#10).

## History

- 2026-11-30: the folder and its rules, with the designer role (#62).
  kyukhin: "Do not forget that the initial UI mockups must be developed by
  the designer and agreed with me; in general all design changes go only
  through me and the designer." and "We must not tie ourselves to Figma. We
  keep git + HTML."
- 2026-11-30 (kyukhin): "no" to showing a mockup as a private page on
  claude.ai: a page is opened from the disk on the Mac and is published
  nowhere. And about the placeholder icon of E-01: "Only a stub; it must not
  get into any of the variants on the App Store."
