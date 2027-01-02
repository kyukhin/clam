# E-05: Retro design and UI kit

> Status: implemented (approved by kyukhin 2026-12-22, first approval: 2026-12-12) · Milestone: v0.1.0 · Epic: #10 · Tickets: #142 (T1), #143 (T2), #144 (T3), #145 (T4), #146 (T5), #147 (T6), #166 (T7), #167 (T8), #172 (T9) · Updated: 2026-12-22

Read first: `docs/architecture/OVERVIEW.md`, `docs/design/README.md` and
`docs/design/skin.md`. PRD M13, Q9 and §14. ADR-0002: the graph, the rows "UI
resources", "Skins" and "Phone screens", rules 2 and 5. ADR-0006. CLAUDE.md,
"Design".

## Why

kyukhin wants the look of the classic Winamp (PRD M13, Q9). E-07 and E-08
build the phone screens of stage 2 of `v0.1.0`, "Retro shell", and E-10 to
E-14 build the others. Before them the look needs pages that kyukhin approved
(PRD §14). It also needs a UI kit, so that no screen sets a color, a letter
or a size of its own. And it needs a skin that another skin can replace with
no change of a screen (PRD §6).

E-05 covers PRD M13 and the risk row "A look copied from Winamp" of PRD §12
("Decisions").

## Behavior

### The pages

The designer drew `docs/design/skin.md` and nine pages. kyukhin approves all
of them together with this spec, and their statuses are in the index of
`docs/design/README.md`. `E-05-screens.md` names the frames of each page.

| Page, under `docs/design/screens/` | Draws | Built by |
|---|---|---|
| `player-demo.html` | The study of the look: the three windows of the reference, drawn by us ("Decisions") | Nothing |
| `player.html` | The main screen in the 13 states of its main window | E-08, E-13 |
| `library.html` | The main screen in the 17 states of its list window, in 19 frames | E-07, E-10, E-11 |
| `kit.html` | The 11 pieces of the kit in each state, the letters and the pictures, on 17 boards: the kit gallery of the phone | E-05 |
| `app-icon.html` | The icon of the app, and the screen that iOS draws before the first frame of the app | E-05 |
| `sign-in.html` | The sign-in window in 13 states, in 14 frames | E-10 |
| `add-book.html` | The add-a-book window in 10 states, in 11 frames | E-11 |
| `about.html` | The About window in 3 states, in 4 frames | E-14, E-10 |
| `lock-screen.html` | The picture of a book on the lock screen | E-08 |

What each page follows, besides `docs/design/README.md`:

- **The reference phone** is the iPhone 16: 393 by 852 points, 3 screen
  pixels for a point. It is kyukhin's phone by the spec of E-01, question 4.
- **The smallest screen** is 375 by 667 points, the iPhone SE of the 2nd
  generation (ADR-0001). **The widest** is 440 by 956 points, the iPhone 16
  Pro Max. `library.html` and `player.html` each have a frame of each size.
- **States.** A page draws the frames that `E-05-screens.md` names, and no
  other.

### The main screen

The phone has one main screen: the main window and, under it, the list
window, as the study has them. The app is portrait only ("Decisions"). Each
window is a picture of the study, and a state changes only what stands over
it (`skin.md`).

Each part of a window is a function or a decoration, and the pages list each
part. A decoration answers no touch, and VoiceOver does not read it. The specs
of E-07 and E-08 own the behavior, and the designer draws each state that
they add.

| Window | Function | Decoration |
|---|---|---|
| Main, built by E-08 | The time in the chapter, with a sign (plays, paused or none) and two lamps (a book plays, Clam loads or waits). The title line: the chapter, its length and the book, or a message. The long slider over the chapter. The buttons previous chapter, play, pause and next chapter. The readout of the file that plays: its bit rate in kbps, its sample rate in kHz and its channels. For the channels the word mono or the word stereo is lit. With no file the numbers are empty and no word is lit. The volume and the balance, as two small sliders. The shell in the corner, which brings the About window | The spectrum: its bars move by chance while a book plays. The buttons EQ, PL, stop, eject, shuffle and repeat |
| List, level "books", built by E-07 | One row for each book: the title, the count of chapters, the progress in percent and as a progress mark. The row of the book in the player is marked. The search field in the black box. The button REM, which starts the removal of a book. The button ADD, which brings the add-a-book window. The thumb at the side of the rows | The buttons SEL, MISC and LIST OPTS. The small box with a time |
| List, level "chapters", built by E-07 | One row for each chapter: the number, the title, the duration. The row of the chapter in the player is marked. The button BACK returns to the books. The switch SORT orders the chapters by file name. The black box has the title of the book | As on the level "books", and the button REM |

The list has one level on the screen at a time. The user removes a book in
three steps: a tap on REM, a tap on the book, an answer to the confirmation.
A task window (sign in, add a book, About) stands in the place of the list
window, and the main window stays and works.

### The kit

A screen has these pieces and nothing else.

| Piece | Holds | Does, and its states |
|---|---|---|
| Panel | A window: its picture, and the places of what stands over it. A task window is a panel of parts of the main window, with its own title and with lines of text. A panel in a panel is a sunken box | A line that says what is wrong has the warn color |
| Title bar | A part of the picture of its window, with the title of that picture | VoiceOver reads a heading that the screen gives. The squares of a title bar answer no tap. The one exception is the square with the cross of a task window. It closes that window, on an area of 33 by 33 pixels, with the label "Close" |
| Time display | A time from 0 seconds to 99:59:59, with or without a minus sign. A sign and two lamps before the time. The page says how it writes a time | States: 0 seconds, 59:59, 1:00:00, 99:59:59, a minus sign, no time. VoiceOver reads the words that the screen gives |
| Scrolling title | One line of text of any length | A text that fits stands. A longer text moves, as the page says. With Reduce Motion on, it stands. VoiceOver reads the whole text once. The piece also serves a number and a message of the main window |
| List and row | A row holds a number, a title, a second text, a text at its end and a progress mark. Each but the title can be absent. The list has a thumb at the side of its rows | States of a row: plain, marked, under the finger. A list of 3,000 rows scrolls (PRD §10). The thumb follows the list and answers no finger. VoiceOver reads a row as one element with its actions |
| Button | A part of a window picture, or a text. The screen says whether the button can be on | States: plain, pressed, disabled, on |
| Slider | A share from 0 to 1. A long kind and a small kind | The user drags it. States: 0, the middle, 1, under the finger, disabled. VoiceOver moves it in steps that the screen gives |
| Text field | One line of text, a prompt, a control that clears the text. A field can hide its letters: a small square stands for each letter. It names the keyboard of iOS that it needs | States: empty, with a text, with the keyboard. A field writes its text as the user typed it |
| Message | A text of up to three sentences. An action and a busy mark, each of which can be absent | States: the text only, with the action, busy |
| Confirmation | A title, a text and two actions | One action can carry the mark of an action that removes something |
| Progress mark | A share from 0 to 100 percent | States: 0, 37, 100 |

Rules of every piece:

- **Tap targets.** A control answers a tap on an area of 44 by 44 points or
  more (PRD M13). The area can go over a decoration next to it. kyukhin
  accepted four smaller areas of the main window ("Decisions"). No skin makes
  an area smaller. Display Zoom gives an area fewer points ("Decisions").
- **VoiceOver.** No control exists without a label. A control has its trait
  and its state: on, disabled, marked.
- **The pressed look.** A button and a row look pressed from the touch of the
  finger. This holds when the tap is quick and in a scroll view.
  A scroll view gives its content a touch about 0.15 seconds late. So the
  piece follows the finger itself. The look ends when the finger leaves the
  area, when it lifts or when the scroll starts. The look is the one that
  `skin.md` gives. This rule adds no color, size or time.
- **The vibration.** A button and a row give one vibration, the light impact
  of iOS, when the pressed look starts: at the touch, not at the lift. The
  square with the cross of a task window gives one too. A disabled button, a
  slider and a text field give none. A touch that becomes a scroll vibrates
  too. iOS plays a vibration only with System Haptics on, and Clam has no
  switch for it in `v0.1.0`. With VoiceOver on, a piece gives none.
- **Texts.** A piece holds no text of its own. The screen gives each text and
  each label (ADR-0002, rule 5). `kit.html` says which pieces write their
  text in capital letters. A text field does not, because a link needs its
  case.
- **What iOS draws** stays as iOS draws it: the keyboard, the status bar, the
  menu of a text field and the home indicator. `kit.html` names their look,
  dark or light.

### On the phone after E-05

| What | What kyukhin sees |
|---|---|
| The home screen and TestFlight | The icon of `app-icon.html`, a placeholder ("Decisions"). The placeholder of E-01 is gone |
| The app | The two stubs of stage 1, in the dark look of iOS that the retro skin asks for. Under them the kit gallery, which is `kit.html` as built |
| A phone set to another language | English texts: the interface of `v0.1.0` is English only ("Decisions") |

The gallery holds fixed samples and loads nothing. So it has no state
"loading", "empty", "failed" or "no network".

### Decisions

kyukhin's decisions, in translation. The epic #10 holds the words.

| Date | kyukhin's words | So |
|---|---|---|
| 2026-12-11 | "I do not like the kit. I need it to be practically indistinguishable from" the Winamp reference. On the study: "Fire. I am happy with both artifacts." | The look is the look of `player-demo.html`. We draw each graphic, and nothing has the name or an icon of Winamp (PRD Q9) |
| 2026-12-11 | "I think this risk is medium." "So we continue the development." | The risk row "A look copied from Winamp" of PRD §12 stays |
| 2026-12-11 | "I think we should start with portrait, and we will do landscape in the next releases." | Portrait only, with the list under the player. Landscape, with the list on the right, is a later release |
| 2026-12-12 | "Not CLAM PLAYLIST, but just PLAYLIST." | The titles of the windows are "CLAM", "PLAYLIST" and "EQUALIZER" |
| 2026-12-12 | "And this will be in the next versions, I said so." | No screen has the equalizer window. The button EQ is a decoration until a later release, which makes it open and close that window |
| 2026-12-12 | Previous and next change chapters. The readout is "all as in the original". Mono and stereo: "yes, it depends on the track" | The functions of the main window |
| 2026-12-12 | "Let us not do it for now, we postpone it to the next releases." | No window has a control for back and forward 30 seconds |
| 2026-12-12 | "Yes, make it larger of course. We must record that it can be set in the future." | A row is 33 pixels high, with two lines. `row-height` is the one value for it, and a later release lets the user set it |
| 2026-12-12 | Accepted: play at 31 points wide, the long slider at 21 points high, the volume and the balance at 40 points high | The four smaller tap areas: 23, 16 and 30 pixels. Only Display Zoom gives them fewer points |
| 2026-12-12 | "For now yes, accept it, later we will fantasize." | The icon of E-05 is a placeholder. The final icon comes from kyukhin, and E-15 checks that no build for the App Store has the placeholder |
| 2026-12-11 | "And in future we should be able to change the skins from presets and maybe even from user files." | A later release (#32). `skin.md`, "A skin from a file", says what such a skin gives |
| 2026-12-12 | To question 1, the volume and the balance: "Both work" | E-08 builds both. An `AVPlayer` has no balance (ADR-0001, "Audio"), so an ADR for that audio processing comes before E-08 builds it |
| 2026-12-12 | To question 2: the shell on black | The screen before the first frame is as `app-icon.html` draws it |
| 2026-12-12 | To question 3: "ok" | The kit gallery is in the internal builds, under the stubs of stage 1, and in no build for App Review |
| 2026-12-12 | To question 4: option (b) | The designer draws every phone screen of `v0.1.0` now (`E-05-screens.md`) |
| 2026-12-12 | To question 5: "No multilingual at all. In the first version we do only English." | The interface of `v0.1.0` is English only. Russian and Greek are a later release. A word in a picture is English |
| 2026-12-12 | To "Continue" of PRD M6: option (a) | No button of its own. Play continues: after the app opens, the last book stands in the main window, paused (E-13) |
| 2026-12-12 | To the buttons of the lock screen and of the headset: "yes" to back and forward 30 seconds, as PRD M5 says | iOS draws those buttons, and they are the control for 30 seconds of `v0.1.0`. Previous and next of the main window stay chapters |
| 2026-12-12 | The About window opens from the shell in the corner of the main window: "yes" | As `player.html` draws it |
| 2026-12-12 | A task window stands in the place of the list: "yes, probably it can be so". The square with the cross also closes it: "yes" | The sign-in, add-a-book and About windows. The action "Cancel" or "Close" stays |
| 2026-12-12 | The lock screen has the same picture for every book: "yes, for a start" | One picture. A cover for each book from the internet is a later wish (#34) |
| 2026-12-19 | On build 202612181421: "In the end it must fill the whole width always." On option A: "Okay, then let us do A." | Each window stays 275 pixels wide and fills the width of each phone. So `pixel` is that width divided by 275, with each edge on the nearest screen pixel (`skin.md`). A row stays 33 pixels |
| 2026-12-19 | To the Display Zoom default: "2 yes" | With Display Zoom a screen is as narrow as 320 points. The windows fit. Each tap area keeps its size in the hand. On the smallest phone a row has 38.5 points, and the four smaller areas 27, 18.5 and 35 |

Decisions of the architect, approved with this spec:

- The main screen has two pages, so a change of one does not send the other
  back to `draft`.
- The contract has one value for each name, so the look does not follow the
  light or dark setting of iOS.
- A skin gives colors, pictures, alphabets, numbers and places. It does not
  change what a screen holds or does.
- The skin has no font file and no font of iOS. Its letters are pictures
  ("The letters"), so a text does not follow the text size setting of iOS.
  The Tiny5 file of an earlier draft left the worktree on 2026-12-12, before
  any commit.
- The icon and the screen before the first frame do not follow the skin: iOS
  reads them from the app target before any code runs. The picture of the
  lock screen is in the app target too (`skin.md`).
- The language rule has no exception for a page. A page has no Russian or
  Greek word, and its Russian and Greek letters are pictures.
- The Russian and the Greek letters that the designer drew stay in the
  alphabets, and the kit draws them. The interface needs Basic Latin only.
  But a title of a book comes from the source in its own language (PRD M11).
  Without those letters iOS draws such a title in the system font.

## Design

### Modules

All in `Packages/ClamKit` but the app target. The layers are ADR-0002.

| Module | Layer | Imports from the project | Holds |
|---|---|---|---|
| `DesignSystem`, new | UI resources | nothing | The skin contract, the plain skin, the pieces of the kit |
| `SkinRetro`, new | Skins | `DesignSystem` | The retro skin: its colors, its pictures and its alphabets |
| `FeatureKitGallery`, new | Phone screens | `DesignSystem`, `Localization` | The gallery |
| `Localization`, of E-01 | UI resources | nothing | The texts of the gallery, with an accessor type next to `AboutStrings` |
| The app target `Clam` | Assembly | `DesignSystem`, `SkinRetro` and `FeatureKitGallery` more | It makes the retro skin, sets it at the root and puts the gallery under the stubs. The new icon |

Each new module has a test target. `SkinRetroTests` imports `SkinRetro`
(ADR-0006), and no other target but the app target does. `Tools/ClamChecks`
does not change: its layer table has the three rows already.

### The skin contract

A skin is one value. It gives a value for each name of `skin.md` but two:
`window-equalizer`, which a later release adds, and `pixel`, a rule. A value
is of one of five kinds.

| Kind | What it is |
|---|---|
| Color | One flat color |
| Number | A size or a distance in pixels of the look, a count, a time or a rate |
| Place | A group of two to four numbers: a start, a top, a width, a height. It says where a content stands over a window |
| Picture | A file of flat pixels. A window is a picture, and each other picture stands over a window |
| Alphabet | A font of bitmap letters: one picture with the letters, and the width of each letter |

- A name in code is the name of `skin.md` in camel case: `display-text` is
  `displayText`. The names of a kind are a closed list in `DesignSystem`, so
  the compiler refuses a skin that lacks a value.
- The numbers and the places of `skin.md` are in `DesignSystem`. A skin has
  them when it gives no other (`skin.md`, "A skin from a file").
- **`pixel` is a rule** (architect, 2026-12-19). The contract has no name
  for it, so no skin changes the size of a window. The view that holds a
  window divides its width by `window-width`. Its pieces read the result
  from the SwiftUI environment. A piece outside such a view has the `pixel` of
  the reference phone: 393/275 points.
- A piece reads the skin from the SwiftUI environment. The app target sets it
  at the root of the phone scene.
- A skin also names the look of what iOS draws, dark or light (`kit.html`,
  "What iOS draws"). The app target applies it at the root, so the stubs of
  stage 1 get it too.
- **The plain skin** is the value of the environment when nobody sets one.
  It has system colors, the system font in place of each alphabet, and no
  picture. A piece without a picture draws a plain box and its label as a
  text. This is what `DesignSystem` offers to tests (ADR-0006): the test or
  the preview of a screen needs no concrete skin.
- The app target sets the plain skin only for the argument `-ClamSkin plain`
  of the UI tests.

### The retro skin

- `SkinRetro` gives each color, each picture and each alphabet of `skin.md`.
- Its pictures are an asset catalog of the module. The developer makes each
  from its SVG under `docs/design/graphics/` and changes no pixel. One pixel
  of a file is one pixel of the look.
- An alphabet is its sheet of letters and a table of widths. The gray line
  under a letter of the sheet gives the width.

### The letters

**The letters** are 230 code points. Basic Latin: U+0020 to U+007E. Russian:
U+0401, U+0410 to U+044F and U+0451. Greek: U+0386, U+0388 to U+038A, U+038C,
U+038E to U+03A1 and U+03A3 to U+03CE. The interface is English, so each of
its texts needs Basic Latin only. The alphabets `font-display`, `font-list`
and `font-title` have a picture for each of the 230: the others serve the
titles from the source ("Decisions"). `font-button` has 21 letters only. iOS
draws any other letter of a title in the system font, at the height of its
line.

A text field draws its letters from an alphabet too. So the caret and the
scrolling of iOS do not fit its text by themselves. T4 found the way. A field
of iOS takes the typing and the keyboard and draws nothing. Its insertion
point stays after the last letter: no tap and no menu moves it. The kit draws
the letters, the edge and the caret, which stands after the last letter. The
text and the caret end before the control that clears the text. A text that is
too long moves so that its end stays in the field, as in iOS. A message and a
confirmation break their text at 174 and 150 pixels, as the pages break it:
`skin.md` has no name for these two widths.

### The vibration

`FingerDown` asks a port, a protocol of `DesignSystem`, for the vibration
when a press starts and VoiceOver is off. The real port keeps one
`UIImpactFeedbackGenerator` of style light for a window, made with
`init(style:view:)`. It calls `prepare()` after each impact: at the touch
that call cuts no delay.

### The icon and the first screen

- The source is an SVG under `docs/design/graphics/`. A script under
  `scripts/` renders the PNG files from it. No `make` target runs the script.
- The screen before the first frame is the key `UILaunchScreen` of the
  Info.plist. It takes one color and one picture from the asset catalog of
  the app target, and the page says which.

### The gallery and the assembly

- `FeatureKitGallery` has one view: the boards K1 to K15 and K17 of
  `kit.html`, in their order, with fixed samples. It has no board K16, the
  equalizer window.
- It makes the boards of the letters from the code points of "The letters".
  So no file holds a Russian or a Greek letter.
- Its texts are keys of the String Catalog of `Localization`, in English
  only, as the interface of `v0.1.0` is. Each ticket that adds a text states
  this, against the translation rule of the developer's skill.
- The app target makes the retro skin once, with its other objects (ADR-0002,
  rule 3). Its root is one system scroll view with the defaults of the
  system: the two stubs, then the gallery. With `-ClamRoot k5` the root is
  board K5 alone, at the top and with no scroll view around it, for the UI
  tests that drag its list.
- The spec of the epic that replaces the root says what becomes of the
  gallery. E-15 checks that no build for App Review has it.

### Documents that follow

- `.coderabbit.yaml`, by T2: the fourth instruction gets the sentence of
  ADR-0006. The PNG files get a path filter (spec E-03, "`.coderabbit.yaml`").
  The spec of E-03 gets a line in "History".
- ADR-0001, by T2: a line in "History". The row "Fonts" waited for the font
  of E-05, and the skin has no font file.
- The OVERVIEW, by each ticket that adds a module. The spec of E-01, by T6: a
  line in "History" about the icon.

### Not in E-05

- The main screen itself: E-07 and E-08. The other screens of `v0.1.0`: the
  epics that `E-05-screens.md` names.
- What E-08 builds: previous and next chapter, the readout of the file, the
  volume and the balance ("Decisions"). E-08 also enables the commands of the
  system that skip 30 seconds, for the lock screen and the headset. The
  now-playing part of E-09 disabled them (spec E-09, "The now-playing part of
  `PlayerCore`").
- Later releases ("Decisions"): Russian and Greek, the equalizer, landscape
  and the final icon. Also the height of a row as a setting, and skins from
  presets and from files.
- A skin on the car screen: E-19 (spec E-09, "Decisions").

## Test plan

| No. | Acceptance criterion | Ticket | Proved by |
|---|---|---|---|
| C1 | The index of `docs/design/README.md` has `skin.md` and each page of "The pages" as `approved`. Each page draws the frames of `E-05-screens.md`. `skin.md` names every value that a page uses. | — | The gate: kyukhin's "yes" in "History" of that file |
| C2 | `DesignSystem`, `SkinRetro` and `FeatureKitGallery` are in `Packages/ClamKit` with the imports of "Modules". `make lint` passes, and `Tools/ClamChecks` does not change. `import SkinRetro` in a file of `FeatureKitGallery` or of `DesignSystemTests` fails the build and `make lint`. | T1, T2, T3 | `make lint`. By hand by QA: the two imports, one at a time |
| C3 | The contract has each name of `skin.md` but `window-equalizer` and `pixel`, in camel case. Each number and each place in `DesignSystem` has the value of `skin.md`. The plain skin has system colors, the system font and no picture. | T1, T7 | Unit: `SkinNamesTests`, `SkinValuesTests`, `PlainSkinTests`. T7: `SkinNamesTests` (no name `pixel`), `PixelRuleTests` (the rule, outside a stage and in one). QA reads the names and the values against `skin.md` |
| C4 | The retro skin gives each color the value of `skin.md`. Each picture loads and has the pixels of its SVG under `docs/design/graphics/`. No file comes from outside, and the repository has no font file. No file of `App/` or `Packages/` has "winamp" in its name or in a text for the user. | T2 | Unit: `RetroColorTests`, `RetroPictureTests`, `RetroRepositoryTests`. QA reads the values and the files against `skin.md`, and searches |
| C5 | Each of `font-display`, `font-list` and `font-title` has a picture and a width for each of the 230 code points of "The letters". `font-button` has its 21 letters. A text of the interface has no letter outside Basic Latin. | T2, T3 | Unit: `RetroAlphabetTests`, `RetroTextTests`, `KitGalleryStringsTests` of `LocalizationTests` |
| C6 | The kit draws `window-main` as wide as the screen at 375 points (2 screen pixels for a point) and at 393 and 440 points (3). Each pixel of the file is a block of one color, with each edge where `skin.md` puts it. A row of a list is 90, 141 and 158 screen pixels high there. A list moves by whole screen pixels. | T3, T7, T8 | Unit: `RetroPanelTests`, `RetroTextTests`, `RetroButtonTests` of `SkinRetroTests`, `PixelGridTests`, `KitListTests`. T7, at 375, 393 and 440 points: `RetroPanelTests`, `RetroTextTests`, `RetroButtonTests` and `RetroListTests` of `SkinRetroTests`. Also `PixelGridTests` and `PixelRuleTests`, with the 13 rows of the table of widths and the lit word stereo at screen pixel 1055. T8, at 375, 393 and 440 points: `KitGalleryTests` (`eachBoardFillsTheWidthOfThePhoneAndHasTheHeightThePageGives`). By hand by QA: a screenshot at each width, checked against the rule |
| C7 | The time display gives the digits of the page for each state of its row in "The kit". The scrolling title stands when the text fits and moves when it does not. It stands with Reduce Motion on. The thumb of a list gives its size and its place in screen pixels for a list and its offset. At the widths of C6 it is 49, 77 and 86 screen pixels high. At the start of the list its top is the top of the rows. At the end its bottom is their last screen pixel. The slider gives the share for a place of the finger, and its steps. A field that hides its letters gives one square for each letter. | T4, T5, T7 | Unit: `DesignSystemTests`. T4: `FieldArtTests`. T5: `TimeDisplayTests`, `ScrollingTitleTests`, `SliderArtTests`, `ListMathTests`, `KitListTests`. T7, at 375, 393 and 440 points: `ListMathTests` (`theThumbIs49And77And86ScreenPixelsHigh`, `theThumbStartsAtTheTopOfTheRowsOnEveryPhone`, `theThumbEndsAtTheLastScreenPixelOfTheRowsOnEveryPhone`, `aListOf23RowsScrolledBy3RowsHasTheThumbInProportionToTheNearestScreenPixel`, `theThumbAtHalfOfTheListIsAtHalfOfItsTravel`, `aPlaceOfRowsThatIsNotWholeRowsStillEndsTheThumbAtTheEndOfTheRows`, `theLinesOfTheThumbAreTheSameAtEachPlace`, `theColumnsOfTheThumbStayOnTheGridOfTheWindow`, `theThumbStaysInTheRowsNeverMovesBackAndKeepsItsHeight`, `aListWithNoRowOutOfTheScreenHasNoThumbAtAnyWidth`, `aStageOfWidth0HasNoThumbAndNoDivision`). T8, at 375, 393 and 440 points: `RetroThumbTests` of `SkinRetroTests` (`theThumbAtTheEndOfAListIsAtItsTopAndHasItsHeightAndItsColumns`, `theThumbHasTheSameHeightAndTheSameLinesAtEachPlace`). They draw the thumb of `KitList` at a place of the list. At the end of a list at 393 points the thumb is 77 screen pixels high and its top is 910 |
| C8 | Each control of the gallery has an area of 44 by 44 points or more, or the area that `player.html` gives it. | T3, T4, T5, T7, T8 | UI test: `KitGalleryUITests`. Unit: `ButtonArtTests`, `TaskActionArtTests`, `SliderArtTests`. T7: `PixelRuleTests` (`tap-min` is 33, 31 and 28 pixels, and 33 at 320 points), `TaskActionArtTests` (33 pixels at least). T8, at 375, 393 and 440 points: `SliderAreaTests` and `KitGalleryUITests`. The area of each slider is 44 points or more. It touches no other area and stands inside the screen. By hand by QA: the UI test at each width of C6 |
| C9 | A UI test finds each control of the gallery by its label, with its trait and its state, and it finds no decoration. The accessibility audit of XCUITest finds no element without a description. | T3, T4, T5, T8 | UI test: `KitGalleryUITests` |
| C10 | The gallery has the boards K1 to K15 and K17 of `kit.html`, in their order, in the retro look. Each board fills the width of the screen. | T3, T4, T5, T8 | Unit: `KitGalleryTests` of `FeatureKitGalleryTests`, for the list of samples. T4: `ProgressMarkTests`, `MessageArtTests`, `ConfirmationArtTests`, `TaskWindowArtTests` and `TextWrapTests` of `DesignSystemTests`, for the lamps and the places. T5: `RowArtTests`, `ReadoutTests`, `ProgressMarkTests`. T8: `KitGalleryTests` (`eachBoardFillsTheWidthOfThePhoneAndHasTheHeightThePageGives`, at 375, 393 and 440 points). By hand by QA: screenshots at each width of C6 next to the page |
| C11 | With `-ClamSkin plain` the gallery has the same controls. | T3, T8 | UI test: `KitGalleryUITests` |
| C12 | No file outside the four localization paths holds a Russian or a Greek letter. The texts of the gallery are keys of the String Catalog with an English text each and no other language. | T3, T4, T5 | `make lint`. Unit: `KitGalleryStringsTests` of `LocalizationTests` |
| C13 | The app icon is the one of `app-icon.html`, in its variants, each 1024 by 1024 pixels with no alpha channel. The placeholder of E-01 is gone. The screen before the first frame is as the page says. | T6 | By hand by QA: `sips`, the pictures next to the page |
| C14 | The documents follow, as "Documents that follow" says. | T1, T2, T3, T6, T7, T8, T9 | QA reads them and runs `make lint` |
| C15 | On kyukhin's phone the icon and the gallery are as the pages draw them. | T5, T6, T8 | By hand on the device, kyukhin: the steps below |
| C16 | A button and a row look pressed from the touch of the finger. For a quick tap the look stands as long as the finger is down. The tap is still answered. A finger that goes down on a button and scrolls the gallery ends the look and taps nothing. A disabled button never looks pressed. | T8 | UI test: `KitGalleryUITests` (`testAQuickTapShowsThePressedLookFromTheTouchAndStillAnswersTheTap`, `testAFingerThatScrollsTheGalleryFromAButtonEndsThePressedLookAndTapsNothing`, `testADisabledButtonShowsNoPressedLookAndAnswersNoTap`). Unit: `FingerDownTests` |
| C17 | Each piece asks for one vibration at each touch, or for none, as the rule "The vibration" says. | T9 | Unit: `FingerDownTests` (`aTouchThatBeginsAPressAsksOnceForTheViewThatWasPressed`, `aMoveAScrollAndTheLiftAskNoMore`, `eachNewTouchAsksAgain`, `aTouchOutsideTheAreaAsksNothing`, `withVoiceOverOnATouchAsksNothingAndStillPresses`, `theRecordIsAPortAndCountsTheVibrationsInItsSummary`, `theRealPortAsksNothingOfIOSForAViewThatHasNoWindow`), with a counter as the port. UI test: `KitGalleryUITests` (`testATapOnAButtonARowAndTheCrossAsksForOneVibration`, `testAFingerThatScrollsTheGalleryFromAButtonAsksForOneVibration`, `testAFingerThatScrollsTheListFromARowAsksForOneVibration`, `testADisabledButtonASliderATextFieldAndTheClearControlAskForNoVibration`), by the count in the line of `-ClamPressProbe`. The last test reads the count for each piece after the `reveal` of that piece (`assertNoVibration`). The test of a scroll from a row starts the app with `-ClamRoot k5`. `testTheRootK5IsBoardK5AloneWithItsSevenRowsOnTheScreenAndOneScrollView` proves that this root has board K5 only, its seven rows on the screen and one scroll view. By hand on the device, kyukhin: the steps below |

**The device check, C15.** It needs a TestFlight build, on kyukhin's word.

1. The home screen has the icon of `app-icon.html`.
2. Clam is open next to `kit.html` on the Mac. Each board looks as on the
   page. A window has no black at its sides.
3. Each letter of the boards K12 to K14 reads well.
4. The scrolling title moves as the page says. With Reduce Motion on, it
   stands.
5. Each button answers the finger. Each working slider follows the finger. The text
   field takes a text, and it hides one. The thumb of the list follows the
   list.
6. With VoiceOver on, a swipe reaches each control, and VoiceOver reads its
   label. It reaches no decoration.
7. With Display Zoom at Larger Text, each board fills the width, with nothing
   outside the screen.

**The device check, C17,** on a TestFlight build.

1. Each working button, each row and the cross of K17 vibrate once at the
   touch, not at the lift.
2. A disabled button, a slider, a text field and the button of the stub do
   not.
3. A scroll of the list of K5 from a row vibrates once.
4. With System Haptics off in Settings, no piece vibrates.

### The ticket cut

The tickets, in the order of work. All have the complexity `normal`, and each
ticket has its exact scope. A ticket that adds a piece adds its board to the
gallery.

| Ticket | Makes | May change | Depends on |
|---|---|---|---|
| T1 | `DesignSystem`: the skin contract with the names, the numbers and the places of `skin.md`, and the plain skin | `Packages/ClamKit`, the OVERVIEW | The approved `skin.md` |
| T2 | `SkinRetro`: the colors, the pictures, the alphabets | `Packages/ClamKit`, `scripts/`, `.coderabbit.yaml`, the spec of E-03, ADR-0001, the OVERVIEW | T1 |
| T3 | The kit on the phone: the gallery with the boards of the letters, the skin in the app target, the UI tests. The first pieces: panel, title bar, button | `Packages/ClamKit`, `App/`, `Clam.xcodeproj`, `UITests/`, the OVERVIEW | T2 |
| T4 | The pieces text field, message, confirmation and progress mark, and the task window | `DesignSystem`, `FeatureKitGallery`, `Localization`, `UITests/` | T3 |
| T5 | The pieces time display, scrolling title, slider and list. The device check | The same as T4 | T4. T6 comes before the device check |
| T6 | The icon and the screen before the first frame | `App/`, `scripts/`, the spec of E-01, the OVERVIEW | The approved `app-icon.html` |
| T7 | The `pixel` rule in the kit, with unit tests at 375, 393 and 440 points | `DesignSystem`, the tests of `DesignSystem` and of `SkinRetro`, one line of `FeatureKitGallery`, the OVERVIEW | The approved `skin.md` |
| T8 | The boards of the gallery at the width of the screen. The device check | `FeatureKitGallery`, `UITests/`, two declarations of `DesignSystem`, the OVERVIEW, `CHANGELOG.md` | T7, and the approved `kit.html` |
| T9 | The vibration of a button and a row. The device check | `DesignSystem` and its tests, the probe of `FeatureKitGallery`, `UITests/`, the OVERVIEW, `CHANGELOG.md` | The approved spec |

## Open questions

kyukhin closed the questions of the earlier drafts on 2026-12-12
("Decisions"). The two questions of #172 are closed too, by the
recommendations: see the History line of 2026-12-22.

## History

- 2026-12-11: first draft, and two rounds with the designer's drafts.
- 2026-12-12: the spec follows the final pages and kyukhin's decisions on
  #10. The interface is English only, and `E-05-screens.md` has the frames of
  each page.
- 2026-12-12: approved by kyukhin: "yes", to the gate of the two spec files,
  `skin.md` and the nine pages.
- 2026-12-12: the architect drafted T1 to T6. Small details of the cut: the
  scope of T2 and of T3, T5 after T4, and C7 with T4 and T5 only.
- 2026-12-12: the header names the issues of the tickets #142 to #147.
- 2026-12-12: #142 (T1) built the contract as the protocol `Skin`. The test names of C3
  are in the plan.
- 2026-12-12: #143 (T2) built the retro skin as `RetroSkin`. Its pictures are
  data sets of the catalog: the compiler of image sets changes pixels. The test
  names of C4 and C5 are in the plan.
- 2026-12-14: #144 (T3) built the pieces panel, title bar and button. It also built the
  gallery with the boards K1, K2, K6, K12, K13 and K14, and the skin in the app target.
  The test names of C5, C6, C8 to C12 are in the plan.
- 2026-12-15: #145 (T4) built the pieces text field, message, confirmation and progress mark,
  and the task window. It also built the boards K8 to K11 and K17. The test names of C7 to C10
  are in the plan. "The letters" now says how the text field works. The insertion point of iOS
  stays at the end of the text, as the caret does (QA B1).
- 2026-12-15: #146 (T5) built the time display, the scrolling title, the slider and the list,
  and the boards K3, K4, K5, K7 and K15. The test names of C7, C8 and C10 are in the plan. The
  progress mark lights the nearest lamp, as K5 and L2 draw it. The word `add` starts at 3. On K7 six
  sliders work, and the others are pictures, because their areas of 44 points would touch.
  The list of K5 has 23 rows and comes scrolled by three rows.
- 2026-12-15: #147 (T6) replaced the placeholder icon. `scripts/make-icon.swift`
  makes the PNG files, and its option `--check` is the proof of C13. The picture of the
  first screen is an image set of three scales.
- 2026-12-16: the letters `T`, `*` and `/` have the step 5 in a scrolling title, a number and the
  text of a text field, as `skin.md` says now. K4 and K17 agree with the pages.
- 2026-12-19: all tickets done. The device check of #146 passed. The status is `implemented`.
- 2026-12-19: back to `draft` (#163). kyukhin: "Okay, then let us do A." The
  windows fill the width ("Decisions"). The code has `pixel` at 4/3 points
  until the new tickets.
- 2026-12-19: approved by kyukhin (translated): "1 yes, 2 yes, 3 yes", to the
  three questions of the gate of #163. Question 1: the two spec files of
  E-05, the PRD 1.9, `skin.md` and the six pages that #163 names, as they
  are. Question 2: the Display Zoom default of "Decisions", with areas of 27,
  18.5 and 35 points. Question 3: #163 also changes one test,
  `SkinValuesTests`. Earlier on that day kyukhin wrote "Spec ok." on #163.
- 2026-12-19: the status is `approved`, not `implemented`. The first approval
  was on 2026-12-12. The code has `pixel` at 4/3 points until the new
  tickets, and the last of them sets `implemented`.
- 2026-12-19: the architect drafted T7 and T8 for the width rule, and the header names their issues. Details of T7: a piece outside a view that holds a window has `pixel` at 393/275 points. A content over a picture is on the grid of that picture, as `player.html` draws it. In pixels, `tap-min` is 33 at most.
- 2026-12-19: #166 (T7) built the rule. `pixel` is the environment value that `PixelStage` sets, and no skin gives it. A content counts its pixels from the picture under it. A picture is a bitmap of screen pixels, so each edge is where the rule puts it. `tap-min` is a whole count of pixels, 33 at most, and a tap area has that size. A list takes the height of its rows in points. The test names of C3, C6 and C8 are in the plan.
- 2026-12-20 (kyukhin, translated), on the thumb of a list (#166):
  "1 C, 2 yes". The thumb is one picture that moves by whole screen pixels,
  as a row does (`skin.md`). It counts its rows from its own top, and its
  columns stay on the grid of its window. The change is a note, so the
  status stays `approved`. The architect changed C7: T7 proves the size and
  the place of the thumb in screen pixels.
- 2026-12-20: #166 (T7) built option C of the thumb. `ListThumb.place` gives the size and the top of the thumb in screen pixels, and the view calls it. `ListThumb.screenTop` and `ListThumb.rect` are gone. The thumb counts its rows from its own top and its columns from the grid of the window. The test names of C7 are in the plan.
- 2026-12-20: #167 (T8) built the boards K1 to K15 and K17 at the width of the screen. A board is a `PixelStage` with no width of its own, and the setter of `pixel` is internal to `DesignSystem`. The area of a slider and the thumb of a list are views that a test can reach. The test names of C6 to C8 and C10 are in the plan.
- 2026-12-21: #167 (T8). The device check of kyukhin found that a button looks pressed only after a long touch. The cause is that a scroll view gives its content a touch about 0.15 seconds late. A button and a row now follow the finger from the touch (`FingerDown`). The rule "The pressed look" and the row C16 are new. The look itself is the one of `skin.md`. kyukhin, 2026-12-21: "yes", to the question whether a quick tap must look pressed as the page draws it (recorded on #167: https://github.com/kyukhin/clam/issues/167#issuecomment-7903853130).
- 2026-12-21: all tickets done. #167 (T8) built the boards K1 to K15 and K17 at the width of the screen. The device check of kyukhin passed on build 202612211048. The first build, 202612210606, failed step 5 because of the late pressed look of a button. Step 5 now says "Each working slider follows the finger." This is a follow-up of #146. The status is `implemented`.
- 2026-12-21: back to `draft` (#172). kyukhin, after the device check of #167 (translated): "We also need to add a vibration when a button is pressed." Then "1 yes, 2 yes, 3 yes" to three points of #172. Point 1: at the touch, not at the lift, and none for a slider or a text field. Point 2: the light impact of iOS (`UIImpactFeedbackGenerator`, style light). Point 3: the setting of iOS for haptics, and no switch in Clam in `v0.1.0`. The architect added three parts. A piece gives none with VoiceOver on, because VoiceOver has its own haptics. The cross vibrates. One generator serves a window. New: the rule "The vibration", "The vibration" of "Design", C17 and T9.
- 2026-12-22: approved by kyukhin. He answered "yes and yes" (translated). The two questions were: merge the pull request of #167, and approve the spec of the vibration. Question 1 of #172, a scroll from a row: closed by the recommendation, (a), accepted by default. Question 2, the cross and the clear control: closed by the recommendation, (a), accepted by default. The status is `approved`. The ticket is #172 (T9).
- 2026-12-22: #172 (T9) built the vibration. The generator uses `init(style:view:)` on the `UIWindow` of the pressed piece, one for each window, and `prepare()` runs after each impact. On the simulator `init(style:view:)` accepts a `UIWindow`, and the generator holds it weakly. Apple does not say it, and the simulator plays no vibration, so only the device check of kyukhin proves the real port. The names of the tests are in C17.
- 2026-12-22: all tickets done. The device check of kyukhin passed on build 202612221419. The status is `implemented`.
- 2026-12-26: #178 (T3 of E-07) gave the kit the five tap areas `list-tap-*` and the pattern of
  `scrim`. A button under the list, the search field and its clear control now have the area of
  their place in `skin.md`. Each other tap area stays as it was. On board K8 the second field is
  a picture now, because its area would share points with the area of the first field.
- 2026-12-29: #180 of E-07 made the main screen the root of the app. The kit
  gallery is there only with `-ClamRoot stage1`, and its UI test starts the app
  with that argument. The gallery has no button of the sound check above it,
  so its test counts one button less. `PlaceName` also has the two new
  names `listConfirm` and `aboutConfirm` of `skin.md`. The status stays
  `implemented`.
- 2026-12-30: #190 (T5a of E-07) gave `KitList` the optional argument `onTopRowChange`. The list
  tells its screen the row at its top, one time for each change of it. The look and the tap
  areas do not change, and a list with no call is as it was. With `-ClamPressProbe` the list of
  K5 has the call, and the gallery shows a second line about it. The status stays `implemented`.
- 2026-12-31: #192 (T5b of E-07) changed `TextWrap` of "The kit", the rows Message and
  Confirmation. A word that is wider than a line is now broken from one layout of the word, not
  from a layout of each shorter start. The lines, the look and the tests of E-05 do not change.
  The status stays `implemented`.
- 2026-12-31: #189 made the no-vibration test of the gallery stable (C17, C14). The test read the
  count one time, before the first `reveal`, and compared each piece with it. A `reveal` drags the
  gallery from the left side of the screen. There the area of a button of K6 took the drag as its
  touch. The area of "Back" starts 3 points left of the screen at 440 points. A touch that becomes
  a scroll gives one vibration by the rule "The vibration". So the test counted it for the piece.
  The code is right and the test was wrong. Now each piece has its own count, read after its
  `reveal`. The status stays `implemented`.
- 2027-01-02: #196 made the test of a scroll from a row of K5 stable (C17, C14). In the root
  `stage1` the list of K5 is a scroll view in the system scroll view of the gallery. A slow drag
  from a row goes to one of the two. The place of the touch decides which, to a part of a point.
  On the iPhone Duo type, with the caption of K5 at 175.0 points, the gallery took the drag
  5 of 5 times. The main screen has no scroll view around its list, so no user sees this. There,
  at 466 points, 24 slow drags from a row moved the list by 140 points each. kyukhin (translated)
  answered "1 a" to option (a), a root for the UI tests only. With `-ClamRoot k5` the root is board
  K5 alone, at the top and with no scroll view around it. The board has the same pixels as in the
  gallery. Four UI tests of the list start the app with it. The status stays `implemented`.
