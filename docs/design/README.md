# Design: mockups, the skin and the graphics

The look of Clam lives in this folder. The designer draws it and kyukhin
approves it; every other role builds and checks against what is here and
changes nothing of it (CLAUDE.md, "Design").

## Rules

1. **Read first.** Before a screen is specified, built or checked, read the
   page of that screen and `skin.md`.
2. **A mockup is an HTML page,** one file per screen:
   `docs/design/screens/<screen>.html`. The main screen has two pages, one
   for each of its parts: `library.html` and `player.html`. A page holds its
   styles and its graphics in itself (CSS and inline SVG) and has a `<title>`
   that names the screen. It loads nothing from the network, and it needs no
   script to be seen. It opens in a browser straight from the disk: that is
   how kyukhin looks at it, and it is published nowhere (CLAUDE.md,
   "Design").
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
   architect. The designer adds no third-party file. It names the font that
   the look needs. The architect checks its license and records it, and
   kyukhin approves the font with the page that uses it.
9. **Texts** in a page are English, as everywhere outside the localization
   resources (CLAUDE.md, "Language"). The language rule has no exception for
   a page (spec of E-05, "Decisions"). A page has no Russian or Greek word.
   `kit.html` draws the Russian and Greek letters as pictures: each letter
   is a bitmap of ours. So no file holds a Russian or Greek letter, and the
   `language` check passes.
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
| `skin.md` | approved | The skin as named values. E-05 (#10) |
| `screens/kit.html` | approved | The kit: its 11 pieces, the letters, and the equalizer window of a later release. E-05 (#10) |
| `screens/library.html` | approved | The main screen, list window. E-05 (#10) draws it, E-07 builds it |
| `screens/player.html` | approved | The main screen, main window. E-05 (#10) draws it, E-08 builds it |
| `screens/sign-in.html` | approved | The sign-in window. E-05 (#10) draws it, E-10 builds it |
| `screens/add-book.html` | approved | The add-a-book window. E-05 (#10) draws it, E-11 builds it |
| `screens/about.html` | approved | The About window. E-05 (#10) draws it, E-14 and E-10 build it |
| `screens/lock-screen.html` | approved | The picture of a book on the lock screen. E-05 (#10) draws it, E-08 builds it |
| `screens/app-icon.html` | approved | The app icon and the screen before the first frame. E-05 (#10) |
| `screens/player-demo.html` | approved | A study of the look: a player, an equalizer and a list. E-05 (#10) |

`screens/player-demo.html` is a study of the look, not a mockup of a screen.
It has a player, an equalizer and a list with sample content, and nothing is
built from it. Its small script moves the bars of the spectrum. The page
shows its first frame without the script.

The graphics of these pages are the SVG files under `graphics/`. Each letter
of these pages is a bitmap of ours, and the repository has no font file. The
reference pictures of kyukhin are not in the repository.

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
- 2026-12-11: `skin.md`, the four pages of E-05 (#10) and their graphics, as
  drafts. Rules 2, 8 and 9 follow the draft spec of E-05.
- 2026-12-11 (kyukhin, translated), on the first drafts: "I do not like the
  kit. I need it to be practically indistinguishable from" the picture of a
  player that kyukhin gave as the reference. Every graphic and every letter
  shape stays a drawing of ours (PRD, Q9). The designer drew `skin.md`,
  `kit.html`, `library.html` and `player.html` again, and the icon got the
  new colors.
- 2026-12-11 (kyukhin, translated): "In portrait at the bottom, in landscape
  on the right." And later that day: "I think we should start with portrait,
  and we will do landscape in the next releases." The pages draw portrait
  only, with the list under the player.
- 2026-12-11 (kyukhin, translated), on the second drafts: "Not what I want.
  Though this skin might be used in future. And in future we should be able
  to change the skins from presets and maybe even from user files. I want it
  to be vintage, more pixelery." kyukhin gave a second reference picture. The
  designer drew the pages again as pixel art. One pixel of the look is 2
  points, with hard edges, patterns and one font of square pixels.
- 2026-12-11 (kyukhin, translated), on the pixel drafts: "not even close".
  kyukhin named gradients, no moving bars, a wrong font and buttons with
  shadows. kyukhin gave a third reference picture. The designer made
  `screens/player-demo.html`, a study of the look at 275 by 348 pixels. It
  has no gradient and no shadow, and each letter is a bitmap of ours. The
  other pages do not change until kyukhin sees the study.
- 2026-12-11 (kyukhin, translated), on the study: "Fire. I am happy with
  both artifacts." The second artifact is a picture of the study next to the
  reference, which is not in the repository. The designer drew `skin.md`,
  `kit.html`, `library.html`, `player.html` and the icon again from the
  study. One pixel of the study is 4 screen pixels of the reference phone.
  The sample titles of these pages are books in the public domain. Each page
  stays `draft`.
- 2026-12-11 (kyukhin, translated), on that redraw: "This is not even close
  to what I approved. Before showing me anything, compare it properly." The
  redraw did not have each part of the study. The designer drew the pages
  again. The main screen is the three windows of the study, one over the
  other. Each window is the picture of the study, and a state changes only
  its content.
- 2026-12-11 (kyukhin, translated): "The equalizer is a feature of the next
  releases." The pages draw the equalizer window as the study draws it. It
  is decoration for now.
- 2026-12-12 (kyukhin, translated): "Not CLAM PLAYLIST, but just PLAYLIST."
  The title of the list window is "PLAYLIST", in `screens/player-demo.html`
  and in each page. It stands in the middle, and each rail is longer, so the
  space between the title and a rail did not change. The titles "CLAM" and
  "CLAM EQUALIZER" did not change.
- 2026-12-12 (kyukhin, translated): the equalizer window has the title
  "EQUALIZER", "and this will be in the next versions, I said so." The main
  screen is two windows: the main window and the list window. The equalizer
  window is in `screens/player-demo.html` and in `screens/kit.html` only, as
  a piece of a later release. The title "CLAM" of the main window did not
  change.
- 2026-12-12 (kyukhin, translated), answers to the designer's questions.
  The previous and next buttons change chapters. The height of a row is
  open, and the pages do not change it. The width of Play and the height of
  the long slider are accepted under 44 points. kyukhin added: "and the
  equalizer must be hidden behind the EQ button". The bit rate and the
  frequency are on the screen, "all as in the original". The pages follow:
  buttons 1 and 5 are previous chapter and next chapter, and the two numbers
  have the values of the file that plays.
- 2026-12-12 (kyukhin, translated), on the height of a row: "Yes, make it
  larger of course. We must record that it can be set in the future." A row
  stays 33 pixels: 44 points. `row-height` of `skin.md` is the one value for
  it. A later release lets the user set it. The pages draw no compact list.
- 2026-12-12 (kyukhin, translated), on the new icon: "For now yes, accept
  it, later we will fantasize." The icon of `screens/app-icon.html`, the
  gold shell over nine bars, is a placeholder for E-05. The final icon comes
  later from kyukhin.
- 2026-12-12 (kyukhin, translated): the words mono and stereo follow the
  file: "yes, it depends on the track". The lit word gives the channels of
  the file that plays, and no word is lit while no file plays. Back and
  forward 30 seconds stay for later: the pages have no control for them.
  kyukhin also accepted the volume and the balance at 40 points high.
- 2026-12-12 (kyukhin, translated): the designer draws each phone screen of
  `v0.1.0` now, and "No multilingual at all. In the first version we do only
  English." The spec `E-05-screens.md` lists the screens. New pages, all
  `draft`: `sign-in.html`, `add-book.html`, `about.html` and
  `lock-screen.html`. `player.html` and `library.html` have new frames. They
  are the ways to add a book and to About, and the last book after the app
  opens. They are also a book that the source no longer has, and the end of
  the session. On the volume and the balance kyukhin said: "Both work." Rule
  9 and the paragraph under the index follow.
- 2026-12-12 (kyukhin, translated), answers on the new pages. About opens
  from the shell in the corner of the main window: yes. A task window stands
  in the place of the list: yes. The square with the cross in the title of a
  task window also closes it: yes. The button that leaves stays. The picture
  of the lock screen is the same for each book "for a start". Later a cover
  or an icon for each book comes from the internet. The notes of the pages
  follow, and no picture changed.
- 2026-12-12 (kyukhin, translated), on the whole set of E-05, the nine pages and
  `skin.md`: "yes". The dispatcher sets each of them to `approved` in the index.
  A change of an approved look goes back to `draft`.
- 2026-12-12: after kyukhin's "yes", the status label of each page and the
  header of `skin.md` say `approved`, as the index does.
  `screens/player-demo.html` has that label now, under its pictures. No look
  and no picture changed.
- 2026-12-12: rule 8 has the text of `master` again, in shorter sentences.
  The skin has no font file, and no page uses one. A note of
  `screens/lock-screen.html` gives the buttons that iOS draws: play, pause,
  back and forward 30 seconds (kyukhin's "yes" to PRD M5).
- 2026-12-12 (kyukhin, translated): "yes" to neutral titles for the sample
  texts of `screens/player-demo.html` (#149). Its four rows and its line now
  have titles of books in the public domain. Each text is as wide as the old
  text, and each new letter is a letter of the pages. No look changed, and
  the study stays `approved`.
- 2026-12-12: `skin.md`, "Alphabets", names the 21 letters of `font-button`
  in the order of its sheet, for #143. It is a note: no value and no picture
  changed.
- 2026-12-14: board K2 of `screens/kit.html` has two title bars: the main
  window and the list window. The title bar of the equalizer window left the
  board. That window is a later release, and the skin has no picture of it
  for `v0.1.0`. The board is 72 pixels high. Each other board did not
  change. The page is `approved` again after kyukhin's "yes" of 2026-12-14
  ("yes" to "Board K2 of the kit without the equalizer title bar?").
- 2026-12-14: `skin.md`, `list-button-text`, says where a word stands on a
  button under the list, for #144. It is a note: no value and no picture
  changed.
- 2026-12-15: `skin.md`, `line-step`, names three exceptions, for #146. In a
  scrolling title, a number and a text field the letters `T`, `*` and `/`
  have the step 5, as the study and each page draw them. The old note gave
  them the step 6. No page and no picture changed. `skin.md` is `approved`
  again after kyukhin's "yes" of 2026-12-16 ("yes" to "accept the note with
  the three exceptions?"). kyukhin did not ask to draw `T` and `*` narrower.
- 2026-12-19 (kyukhin, translated), on build 202612181421: "In the end it
  must fill the whole width always." The designer gave four options, and
  kyukhin tried option A. After the trial: "Okay, then let us do A." A window
  stays 275 pixels wide and fills the width of the screen. `pixel` is the
  width of the screen divided by 275, and each edge stands on the nearest
  screen pixel. A row stays 33 pixels. `skin.md` and the six pages that draw
  a window are `draft` again. `player.html` and `library.html` each have a
  new frame at 440 by 956 points: P13 and L17.
- 2026-12-19 (kyukhin, translated), on `skin.md` and the six pages of option
  A: "1 yes 2 yes 3 yes". Question 1 was to approve `skin.md` and the six
  pages as they are. The six pages are `kit.html`, `library.html`,
  `player.html`, `sign-in.html`, `add-book.html` and `about.html`. Question 2
  was to accept the `Display Zoom` default of the spec of E-05. Question 3 was
  about a test, and it changes no look. The dispatcher sets `skin.md` and each
  of the six pages to `approved` in the index. No look and no picture changed
  after the drafts of 2026-12-19.
- 2026-12-19: `library.html` and `player.html`, "Not in a picture: tap
  targets", name the widths at which an area has 44 points, for the review of
  #165. Play and the long slider are under 44 points at each width. The volume
  and the balance are under 44 points up to 402 points wide. With
  `Display Zoom` each area is smaller (spec of E-05, "Decisions"). It is a
  note: no value and no picture changed.
- 2026-12-19: the edge rule of `skin.md` says that a content counts from the
  top left pixel of the picture under it. An example gives the lit word
  stereo on a screen of 393 points. It is a note: no value and no picture
  changed. kyukhin said "yes" to this text as a note (#166), and each page
  stays `approved`.
- 2026-12-20 (kyukhin, translated), on the thumb of a list at the end of the
  list (#166): "1 C, 2 yes". Option C: the thumb is one picture that moves by
  whole screen pixels, as a row does. At the end of the list its bottom is
  the last screen pixel of the rows. `skin.md` says so, and `library.html`
  has one new sentence under "Not in a picture". The second "yes": it is a
  note, and each page stays `approved`. No frame changed: each frame draws
  the thumb at its highest place.
- 2026-12-20 (kyukhin, translated), on the parts of a window and the messages
  of `kit.html` (#167): "1 a, 2 yes". Option (a): the page follows the rule.
  A part of a picture counts its pixels from the top left pixel of the whole
  picture, and `skin.md` says so. The boards K1, K3, K4, K6, K7, K8, K9, K10
  and K15 of `kit.html` follow the rule. An edge in a part of a window, in a
  message or in a confirmation moved by 1 screen pixel. No value and no pixel
  of the look changed. The second "yes": it is a note, and `kit.html` stays
  `approved`.
- 2026-12-22: five answers to the draft spec of E-07 (#12), each a draft.
  `library.html` has two new frames. L18 is the chapters of a book with no
  audio. L19 is a library with no book and no action. Its section of tap
  targets says where each area stands in the bottom of the list window, with
  two drawings, and `skin.md` has five new places, `list-tap-*`. In that
  section the picture of a button under the list is 22 by 18 pixels, as
  `skin.md` and each frame have it. The 25 pixels of the old table had the 3
  pixels of the bar before the button. `skin.md` says that a square of
  `scrim` is one `pixel`, as L7b and frame B3 of `about.html` draw it. A note
  of `library.html` says what the main window is before E-08, and the page
  has no frame for it. No frame of an approved page changed. `skin.md` and
  `library.html` are `draft`.
- 2026-12-24 (kyukhin, translated): "1 a, 2 a, 3 a, 4 a, 5 yes, 6 yes, 7 yes", to the gate of E-07 (#12). Questions 4 to 7 are the pages. 4: the tap areas as T1 and T2 draw them. 5: the rule of `scrim`, one pixel of the look. 6: the frames L18 and L19. 7: a note is enough for the main window before E-08. `skin.md` and `library.html` are `approved`.
- 2026-12-24: new text of `skin.md` and of `library.html` has other words,
  for the lint of ASD-STE100 (QA of #175). In `skin.md` they are the status
  line and the paragraph of `scrim`. In `library.html` the first is the note
  about the main window before E-08. The others are the rows of REM and SORT
  in the table of tap targets, and the paragraph under that table. No look,
  no value and no frame changed. `skin.md` and `library.html` stay
  `approved`.
- 2026-12-29: an answer to #180. No page said where the
  confirmation of a removal stands on a phone that is not the reference
  phone. `skin.md` has two new places. `list-confirm` puts the top of that
  confirmation 138 pixels over the end of the rows. `about-confirm` is the
  place of frame B3 of `about.html`. `library.html` has two new frames, L20a
  and L20b, a drawing C1 and a section with the numbers of three phones. L7b
  and each other frame did not change. 2026-12-29 (kyukhin, translated):
  "1 yes, 2 yes, 3 yes" to three questions. They were the rule "138 pixels
  over the end of the rows" with L20a, L20b and C1, the growth of a long text
  upward, and `about-confirm`. `skin.md` and `library.html` are `approved`.
