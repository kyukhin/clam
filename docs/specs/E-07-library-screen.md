# E-07: Library screen

> Status: approved by kyukhin 2026-12-24 · Milestone: v0.1.0 · Epic: #12 · Tickets: #175 (T0), #176 (T1), #177 (T2), #178 (T3), #179 (T4), #180 (T5), #190 (T5a), #192 (T5b), #181 (T6) · Updated: 2026-12-31

Read first: `docs/architecture/OVERVIEW.md`. `docs/design/README.md`,
`docs/design/skin.md` and the page `docs/design/screens/library.html`. The
spec of E-05 and `E-05-screens.md`: the kit, the main screen and the frames
L1 to L17. `CONTRACTS.md`, ADR-0002 and ADR-0004. PRD M2, M3, §8, §9 and §10.

## Why

Stage 2 of `v0.1.0`, "Retro shell", puts the real screens on the phone, on
the fake source. E-05 made the look and the kit. E-07 builds the list window
of the main screen: the books of the library and the chapters of a book.
E-08 builds the main window after it.

E-07 covers the list of PRD M2. A book has its title, its count of chapters
and its progress. The list has the order by the last listening, the search
by title and the removal. E-07 also covers the order switch of PRD M3, and
scenario S10 gets its list. The link, the preview and the "downloaded" mark
of M2 are E-11 and E-18.

The North Star of PRD §3: "An audio player for your own content on
different backends, in the old style." So the library knows a book by its
key of the source contract, and it names no kind of storage.

## Behavior

### On the phone after E-07

| What | Was | Now |
|---|---|---|
| The app | The two stubs of stage 1 and the kit gallery, in one scroll view | The main screen of the spec of E-05: the main window, and under it the list window |
| The main window | None | Its picture with nothing over it, as board K1 of `kit.html` draws it and a note of `library.html` says. No part answers a touch, and VoiceOver reads none. E-08 builds the window |
| The list window | None | As this spec says |
| The stub of E-01 and the kit gallery | On the phone | Only with the argument `-ClamRoot stage1`, for the UI tests |
| The sound check of E-02 | On the phone | Gone (spec E-02, "Decisions", 2026-11-30) |

The app is portrait only. The list window fills the height under the main
window. It ends at the keyboard while the keyboard is on the screen
(`library.html`, "The layout").

### The level "books"

The list has one level on the screen at a time. The first level is the books.

| State | Frame | When | The place of the rows holds |
|---|---|---|---|
| Loading | L1 | The library reads its books | A message with the busy mark |
| Listed | L2, L13a, L17 | The library has a book | One row for each book |
| None | L19 | The library has no book | A message with the text only. From E-11 it is L3, with its action |
| Failed | L4 | The library cannot read its books | A message with the reason, and the action "Try again", which reads again |
| Search with rows | L5, L13b | The search field has a text, and a title has it | The rows of those books |
| Search with no row | L6 | No title has the text | A message with the text only |
| Remove | L7a, L7b, L20a, L20b | REM is on | The rows, and then the confirmation |

A row of a book holds its title, the count of its chapters, its progress in
percent and the progress mark. The row of the book in the player is marked.

- **Order.** The book with the latest time is first. The time of a book is
  the time of its last listening. A book with no listening has the time when
  it came into the library. Books with the same time keep the order in which
  they came.
- **Progress.** The listening gives a share from 0 to 1 for each book ("The
  listening"). The row writes whole percent, down. A share over 0 is 1
  percent at least, and only the share 1 is 100 percent.
- **A tap on a row** brings the chapters of that book.

### Search

- The list follows the text at each change of the text. It then stands at
  its first row.
- A title is in the list when it has each word of the text, at any place. A
  capital letter and a small letter are the same letter. A letter with an
  accent mark is the same as the letter without it.
- A text of spaces only is no search. While the state is Loading, None or
  Failed, a text changes nothing.
- The search does not change the order of the rows.
- The return key of the keyboard sends the keyboard away, and so does a
  scroll of the list. The text and its rows stay.
- The clear control removes the text, and each book is in the list again.

### Removal

A removal has three steps (spec E-05): a tap on REM, a tap on a book and an
answer to the confirmation.

- A tap on REM sets it on. The keyboard goes away. The black box shows "Tap
  a book" and takes no typing. The list keeps its rows, also the rows of a
  search.
- While REM is on, a tap on a book brings the confirmation of L7b with the
  title of that book. A second tap on REM sets it off.
- While the confirmation is on the screen, nothing behind it answers a
  touch, and the keyboard is not on the screen.
- "Remove" takes the book out of the library, and its row goes. "Cancel"
  changes nothing. Each answer sets REM off.
- A removal changes nothing in the source, and it calls no method of the
  source (PRD M2).
- For VoiceOver a row of a book has the action "Remove". It brings the
  confirmation with no tap on REM. If the search field has the keyboard at
  that time, the keyboard goes away. The text of the search stays, and the
  keyboard does not come back after the answer.

### The level "chapters"

| State | Frame | When | The place of the rows holds |
|---|---|---|---|
| Loading | L8 | The library asks the source for the chapters | A message with the busy mark |
| Listed | L9, L10, L11 | The book has a chapter | One row for each chapter |
| None | L18 | The source lists no audio for the book | A message with the text only |
| Failed | L12 | The source did not give the chapters | A message with the reason, and the action "Try again", which asks again |

A row of a chapter holds its number, its title and its duration. The number
is the place of the row in the order on the screen, from 1. The duration is
minutes and seconds, with hours from one hour: `21:07`, `12:00:00`. A
chapter with no duration from the source has no end text. The row of the
chapter in the player is marked.

- **The bottom of the window.** Buttons 1 and 3 are BACK and SORT. The black
  box has the title of the book. REM is a decoration there.
- **The first time.** The library asks the source when the user first opens
  a book in a run of the app. After the source gave the chapters, the rows
  come at once.
- **Order.** The chapters stand in the order of the source (MS-17). With
  SORT on, they stand by file name. The library keeps the choice for each
  book. E-08 plays the chapters in the same order.
- **By file name.** A number in a name compares by its value, so `2.mp3` is
  before `10.mp3`. Capital and small letters are the same. A chapter with no
  file name takes its title. Chapters with the same name keep the order of
  the source.
- **BACK** returns to the books: the same rows at the same place, with the
  text of the search.
- **A tap on a chapter** goes to the player. Until E-08 it changes nothing.
- When the book in the player opens, the list stands so that the marked row
  is on the screen.

### The listening

Three facts of a row come from the listening, not from the library. They are
the progress of a book, the time of its last listening, and the book and the
chapter in the player. E-08 gives the first real facts, and E-13 keeps them
after the app stops. Until E-08 each book has 0 percent, no row is marked,
and the books keep the order of the test catalog.

### Controls and tap areas

`library.html` lists each part of the window as a function or a decoration,
as the window is in `v0.1.0`. Where the page and this spec differ, this spec
says what E-07 builds. E-07 builds each function of the list window but one:
the button ADD is a decoration until E-11, as frame L19 says. Until then ADD
answers no tap, and VoiceOver does not read it. The small box with a time is
empty until E-08 gives it a time.

Each control answers a tap on 44 by 44 points or more (spec E-05, "Tap
targets"). The page gives the area of each control ("Not in a picture: tap
targets"). Its two drawings show the areas in the bottom of the window.
`skin.md`, "Places", gives them as five places: `list-tap-button-1`,
`list-tap-button-2`, `list-tap-button-3`, `list-tap-field` and
`list-tap-clear`. Until E-11 `list-tap-button-1` is the area of BACK only.
Two areas that are on the screen at the same time share no point (#12).

### VoiceOver

The labels, the traits and the states are those of `library.html`, "Not in a
picture: VoiceOver". One element is not in that table. When the black box is
no search field, VoiceOver reads it as a text. On the level of the chapters
that text is the whole title of the book.

### Texts

The words of the page are samples. These are the texts of E-07, in English
only, each in letters of Basic Latin. The kit writes a button, the prompt
and a line in the black box in capital letters. The text of a search stays
as the user typed it.

| Where | Text |
|---|---|
| The prompt of the search field | `Search` |
| L1 | `Loading the books...` |
| L19 | `No book is here yet.` |
| L4 | `Cannot read the list of books.` and the reason |
| L6 | `No book has "[text]" in its title.` |
| The black box while REM is on | `Tap a book` |
| L7b | The title `Remove the book?`. The text `[title] leaves Clam. Nothing changes in the source.` The actions `Cancel` and `Remove` |
| L8 | `Loading the chapters...` |
| L18 | `This book has no chapter.` |
| L12 | `Cannot read the chapters.` and the reason |
| The action of L4 and L12 | `Try again` |
| The reason | For the error `network`: `No network.` For each other error: `The source did not answer.` |
| The second text of a book | `1 chapter`, `[n] chapters` |
| The end text of a book | `[n]%` |
| A label of VoiceOver | The words of the table of the page |

### With no network

Nothing changes: the library is on the phone, and the fake source needs no
network.

### Decisions

| Date | Who | Decision |
|---|---|---|
| 2026-11-27 | kyukhin | "we must assume that at some point the library becomes large". PRD §10 gives the numbers for 3,000 books |
| 2026-12-12 | kyukhin | "yes", to the spec of E-05 and its pages. They hold the functions of the list window, the removal in three steps and the frames L1 to L16. L17 came on 2026-12-19, with #163 |
| 2026-12-20 | architect, on #12 | The areas of a text field and of its clear control touch no other area on a screen. A UI test proves it at 375, 393 and 440 points |
| 2026-12-24 | kyukhin | The gate of this spec and of its pages. For the spec: decisions 1, 2 and 3 of the list below. For the pages: the tap areas of the two drawings, the rule of `scrim`, and the frames L18 and L19. The main window before E-08 has a note and no frame. "History" has kyukhin's words |
| 2026-12-29 | kyukhin | "1 yes, 2 yes, 3 yes" (translated), to the designer's rule for the place of the confirmation. The three are the place `list-confirm` with the frames L20a and L20b and the drawing C1, the growth of a long text upward, and the place `about-confirm` |

Decisions of the architect, which kyukhin approves with this spec:

1. The main screen replaces the root of stage 1. `FeatureSoundCheck` leaves
   the repository, as the spec of E-02 says. The stub of E-01 and the
   gallery leave the phone. They stay behind an argument, because their UI
   tests still run. TestFlight shows the version and the build until the
   About window of E-14 does. The spec of E-14 says what becomes of the
   stub.
2. Until E-08 the main window is its picture only. It is board K1 of
   `kit.html`, so E-07 builds no part of the window of E-08.
3. The books are in memory until E-11. So each start of the app has the 14
   test books again, and a book forgets its order switch.
4. The list gets the facts of the listening from outside ("The listening
   facts"). So E-08 and E-13 give them with no change of `FeatureLibrary`.
5. The rules of "Order", "Progress", "Search" and "By file name".
6. The library asks the source for the chapters of a book one time in a run
   of the app, and again only after a failure. E-11 says how the library
   follows a change in the source.
7. ADD is a decoration until E-11, because a control must do something.
   Until then the message for no book is L19, which has no action.
8. The texts of "Texts", the 12 new test books ("The test books") and the
   argument `-ClamFake` ("The assembly").

## Design

### Modules

All in `Packages/ClamKit` but the app target. The layers are ADR-0002, and
each new module fits a row of its table. So no ADR is necessary, and
`Tools/ClamChecks` does not change.

| Module | Layer | Imports from the project | Holds |
|---|---|---|---|
| `LibraryCore`, new | Core | `SourceAPI` | The books, the chapters, their order and the search |
| `FeatureLibrary`, new | Phone screens | `LibraryCore`, `SourceAPI`, `DesignSystem`, `Localization` | The list window and its model |
| `DesignSystem` | UI resources | nothing | Three things that the kit lacks ("The kit") |
| `Localization` | UI resources | nothing | The texts of the window, with the accessor type `LibraryStrings`. The texts of the sound check go |
| `SourceFake` | Sources | `SourceAPI` | 12 more books in the standard catalog |
| `FeatureSoundCheck` | — | — | Gone |
| The app target `Clam` | Assembly | `LibraryCore` and `FeatureLibrary` more, `FeatureSoundCheck` no more | The library, the root of the phone and the two arguments |

Each new module has a test target, and both use `SourceFake` (ADR-0002,
rule 1).

### The library

`LibraryCore` imports Foundation and `SourceAPI` only.

| Name | What it is |
|---|---|
| `Book` | A value: the `SourceID`, the collection as the source gave it, the order of the chapters and the time when the book came. The `CollectionKey` is its identity (ID-2) |
| `Library` | An actor. The app target gives it the sources, as values of `MediaSource`. It holds the books |
| `ListeningFacts` | A value: the facts of "The listening facts" |
| `Shelf` | A function with no state. It makes the rows of the level "books" from the books, the facts and the text of the search |

A chapter is the `MediaTrack` of the contract. `LibraryCore` adds no type
for it.

What `Library` does:

- It reads its books. At the first read in a run it takes each collection
  that a source lists (`collections()`, MS-14). A source that does not list
  its collections gives no book. A failure of that call is the failure of
  the read, and the next read asks again. E-11 replaces the listing with the
  link of PRD M2.
- It removes a book.
- It gives the books, and a stream that tells each change of them.
- It gives the chapters of a book in the order of that book. The first call
  for a book in a run asks the source (`tracks(in:)`), and the library keeps
  the chapters.
- It sets the order of the chapters of a book.
- A failure is a value with the `SourceError` in it. E-11 adds the failure
  of the storage of the phone.

The books are in memory ("Decisions", 3). Each method of `Library` is `async`
and gives values. So the SQLite file of ADR-0004 can replace the memory with
no change of a caller. The spec of E-11 designs that file and the SQLite
module that ADR-0004 names. ADR-0004 named E-07 for the files of the
library, so it gets a line in "History".

`Shelf` is in the Core layer because the car screen of E-19 needs the same
list of books (PRD M10, ADR-0002, rule 3).

### The listening facts

`ListeningFacts` holds three things. It holds the `CollectionKey` and the
`TrackKey` in the player, or none. For a `CollectionKey` it holds a share
from 0 to 1 and the time of the last listening.

- The model gets a stream of these values from the app target. Until E-08
  the stream has one value: no book in the player and no fact for a book.
- From E-08 the stream comes from `ListeningCore`, which may import
  `LibraryCore` (ADR-0002). `FeatureLibrary` never imports `PositionStore`
  (PS-5).
- E-08 and E-13 say how a position becomes a share.
- The model reports a tap on a chapter to the app target, with the book and
  the `MediaTrack`. Until E-08 the app target does nothing with it.

Each fact has a key of the contract. No fact has a place in a list or a
title (invariant 3, ID-3).

### The screen

`FeatureLibrary` has the model `LibraryModel`, on the main actor, and two
views of it: `LibraryWindow` and `LibraryConfirmation`.

- The model has the states of the two tables of "Behavior". It also has the
  text of the search, the state of REM and the book of the confirmation. It
  gets the `Library`, the stream of facts and the report of a tap.
- `LibraryWindow` is the list window. It has pieces of the kit only, and it
  sets no color, no letter and no size of its own.
- `LibraryConfirmation` is the confirmation of L7b over its pattern. The
  root puts it over the whole screen, as the rule of `scrim` says. The
  confirmation stands at the place `list-confirm` of `skin.md`, and
  `LibraryLayout` has the sums of that place.
- The list builds a row when the row comes on the screen, so the model
  gives a row by its place.
- The texts are keys of the String Catalog of `Localization`, in English
  only. Each ticket that adds a text states this, against the translation
  rule of the developer's skill.

### The kit

`DesignSystem` gets three things. None is a new piece. The first two are each
from `skin.md`.

- The pattern behind a confirmation, by the rule of `scrim`. A square of the
  pattern is one pixel of the look, and the pattern covers the whole screen.
- The five places `list-tap-*` and the two places `list-confirm` and
  `about-confirm`, as names of the skin contract. A button under the list,
  the search field and its clear control get their tap areas from the five.
  `LibraryConfirmation` reads `list-confirm`. In E-07 nothing reads
  `about-confirm`, the place of frame B3 of `about.html`.
- The call that tells the row at the top of a list. `KitList` has the new
  argument `onTopRowChange: ((Int) -> Void)? = nil`. The row is the first row
  that shows, from 0, also when only a part of it shows. The list calls one
  time for each change of that row. A list that comes on the screen at
  `initialRow` over 0 tells the row that it settles on. That row is `initialRow`, or
  the last row that can be at the top when `initialRow` is past it. No call comes while nothing scrolls the
  list, a tap on a row included. The call draws nothing, and a list with no call
  is as it was. #181 needs it for BACK, and `FeatureLibrary` does not use it
  before #181. With the argument `-ClamPressProbe` the list of K5 of the gallery
  has the call. A second probe line holds the last row and the count of calls.

The kit has the line of text in the black box, for L7a and L9. It is the
scrolling title at its place `listBox`.

### The test books

The standard catalog of `SourceFake` gets 12 books after its two, so the
list has 14 rows, as L2 has. "Sound check" and "Twelve hours" stay first and
do not change, because the car scene of E-09 lists them in this order.

| Book | Chapters | For |
|---|---|---|
| `Jules Verne - Twenty Thousand Leagues Under the Sea` | 80. In the source, chapter 5 is before chapter 4, and chapter 10 before chapter 9. The file names start with the number of the chapter | A title longer than its place. L9 and L10 |
| One book | 135 | A long list of chapters |
| Ten books | 12 to 39 each | L2 |
| "Twelve hours", of E-02 | 1 | L11 |

Each title is the title of a book in the public domain, as in L2, in
letters of Basic Latin. The ticket lists the titles. The chapters of a book
differ in length. A content is frames of the test sound, so the repository
gets no new file.

### The assembly

- The app target makes the `Library` over the fake source.
- With the argument `-ClamFake` and one word, the app target makes the fake
  source for one state. Two states are no book, and a book with no
  chapter. Four are a listing of books or of chapters that waits, or that
  fails one time with `network`. Only a UI test gives the argument, for L1,
  L4, L8, L12, L18 and L19. Without it the app target sets no control of
  the fake source, as the spec of E-02 says.
- The root of the phone is the main screen. It has the top inset, the
  picture of the main window and the list window, as `library.html`, "The
  layout", says. Over them it has `LibraryConfirmation`. The root has this
  code, because a `Feature…` module does not import another one (ADR-0002,
  rule 3).
- With the argument `-ClamRoot stage1` the root is the scroll view of stage
  1, without the sound check.
- The car scene does not change: it lists the fake source itself. E-19 puts
  the library on the car screen.

### Documents that follow

- The OVERVIEW: the modules, the diagram, the screens and the two arguments.
- `CHANGELOG.md`: the list window.
- The specs of E-01, E-02, E-05 and E-09: a line in "History" each. They
  tell of the root, the sound check, the two arguments, the gallery, the
  tap areas of the kit and the 14 test books.
- ADR-0004: a line in "History" for the files of the library.

### Not in E-07

- The main window, the sound and a tap on a chapter: E-08.
- A position, the real progress and what a removal does to a position: E-13
  (ADR-0004, "Not decided here"). The removal of the book in the player:
  E-08.
- ADD, the add-a-book window and the file of the library: E-11. A book that
  the source no longer has (L15), and a change in the source: E-11 and E-12.
- The end of the session (L16): E-10. The text of L3: E-14. The "downloaded"
  mark: E-18.
- A book with no count of chapters from the source: E-11.
- The check of 3,000 books on the phone: E-20. A tree of books and music:
  #164.

## Test plan

| No. | Acceptance criterion | Ticket | Proved by |
|---|---|---|---|
| C1 | `LibraryCore` and `FeatureLibrary` are in `Packages/ClamKit` with the imports of "Modules". `FeatureSoundCheck` is gone. `make lint` passes, and `Tools/ClamChecks` does not change. `import SourceFake` in a file of `LibraryCore` or of `FeatureLibrary` fails the build and `make lint`. | T1, T4, T5 | `make lint`. By hand by QA: the two imports, one at a time |
| C2 | The standard catalog has the 14 books of "The test books", with "Sound check" and "Twelve hours" first. The contract suite passes. | T2 | Unit: `SourceFakeTests`. T2: `FakeTestBooksTests` and `theStandardCatalogListsSoundCheckFirst` of `FakeSourceTests`. The contract suite is `FakeContractTests` |
| C3 | The library takes each collection that its sources list, one time in a run. A failed listing fails the read, and the next read asks again. A removal calls no method of a source. Two sources give their books to one library. | T1 | Unit: `LibraryReadTests` of `LibraryCoreTests`, on two fake sources |
| C4 | `Shelf` gives the books by the rules of "Order" and "Search". For 3,000 books it gives the rows in 1 second, and the rows of a search in 0.5 seconds (PRD §10). | T1 | Unit: `ShelfTests` and `ShelfSpeedTests` of `LibraryCoreTests`, on a catalog that the test makes |
| C5 | The first call for the chapters of a book in a run asks the source. After the source gave them, no later call asks. A failed listing fails the call, and the next call asks again. The order follows "Order" and "By file name". The library keeps the choice for each book. | T1 | Unit: `LibraryChapterTests` of `LibraryCoreTests` |
| C6 | The model has each state of the two tables of "Behavior", from the answers of the library. "Try again" reads again. The removal follows "Removal". BACK returns to the same rows and the same place. | T4 | Unit: `LibraryModelBooksTests`, `LibraryModelRemovalTests` and `LibraryModelChapterTests` of `FeatureLibraryTests`, with the gate and the failures of `SourceFake` |
| C7 | For facts that the test gives, a row of a book has its percent and its place by the last listening. The row of the book in the player is marked, and so is the row of its chapter. A row of a chapter has its number and its duration. | T4 | Unit: `LibraryModelRowTests` of `FeatureLibraryTests` |
| C8 | The texts are those of "Texts". Each is a key of the String Catalog with an English text and no other language, in letters of Basic Latin. | T4 | Unit: `LibraryStringsTests` of `LocalizationTests` |
| C9 | In the app a UI test finds each control of the list window by its label, with its trait and its state. It does so in the retro skin and in the plain skin. It finds no decoration, ADD included, and no part of the main window. The accessibility audit of XCUITest finds no element without a description. | T5, T6 | UI test: `LibraryUITests`, with `testEachControlHasItsLabelItsTraitAndItsStateInTheRetroSkin`, `testEachControlHasItsLabelItsTraitAndItsStateInThePlainSkin`, `testNoDecorationAndNoPartOfTheMainWindowIsAnElementThatTheUserCanFind` and `testTheAccessibilityAuditFindsNoElementWithoutADescription` |
| C10 | In the app: a text in the search field leaves the rows that have it. REM, a book and "Remove" take the row away. A tap on the book of 80 chapters shows them. SORT changes rows 4, 5, 9 and 10, and BACK returns to the books. In the gallery, the list of K5 tells the row at its top. It tells 3 when it comes on the screen at row 3. After a slow drag the last row that it told is the row at the top. It makes one call at most for each row that passed the top. No call comes while nothing scrolls the list, a tap on a row included. This holds in the retro skin and in the plain skin. A list with no call is as it was. The message of L6 has one word of 2,000 letters and no space. It makes 2,000 layouts or fewer. Each line of a broken word has the most letters that fit. A letter that is wider than a line has a line of its own. A letter of two code points is whole in one line. | T5, T5a, T5b, T6 | UI test: `LibraryUITests`, with `testATextInTheSearchFieldLeavesTheRowsThatHaveItAndClearBringsEachBookBack`, `testRemABookAndRemoveTakeTheRowAwayAndCancelChangesNothing` and `testTheRemovalFollowsTheSearchAndTheConfirmationNamesTheBook`. T5a: `KitGalleryUITests`, with `testTheListOfK5TellsTheRowAtItsTopInTheRetroSkin` and `testTheListOfK5TellsTheRowAtItsTopInThePlainSkin`. Unit: `TopRowTellingTests` of `DesignSystemTests`, because a render has no scroll view. T5b: `TextWrapLongWordTests` of `DesignSystemTests`, with `aWordOf2000LettersMakesAtMost2000Layouts`, `theLettersAreAsTheOldLoopMadeThemForWordsOf1To300Letters`, `theLettersOfASentenceWithLongWordsAreAsTheOldLoopMadeThem`, `eachLineOfABrokenWordHasTheMostLettersThatFit`, `aLetterWiderThanTheLimitHasALineOfItsOwn` and `aLetterOfTwoCodePointsIsWholeInOneLine`. The tests of `TextWrapTests`, `MessageArtTests` and `ConfirmationArtTests` keep their values |
| C11 | The widths of the screen are 375, 393 and 440 points. At each, a control in the bottom of the list window has the area of its place `list-tap-*`, to the screen pixel. Each other control has an area of 44 by 44 points or more. Two areas that are on the screen at the same time share no point, with the keyboard and without it. | T0, T3, T5, T6 | Unit: `DesignSystemTests`, with `ButtonAreaTests` and `FieldAreaTests`. UI test: `LibraryUITests`, with `testRemAndTheClearControlHaveTheAreasOfTheirPlaces`, `testTheSearchFieldAnswersATapOnItsAreaAndNotOutsideIt`, `testTwoAreasThatAreOnTheScreenTogetherShareNoPoint` and `testEachOtherControlHas44PointsOrMore`. By hand by QA: the test at each width |
| C12 | The frames are L1, L2, L4 to L13, L17 to L19, L20a and L20b. The window is as they draw it, at 375, 393 and 440 points. The pattern behind the confirmation follows the rule of `scrim`. The confirmation stands at the place `list-confirm`, to the screen pixel. | T3, T5, T6 | Unit: `DesignSystemTests`, for the pattern, with `ScrimPatternTests`. Unit: `LibraryLayoutTests` of `FeatureLibraryTests`, for the sums of the window and of `list-confirm`. For the place, the tests have the three tops of the table of the page. They also have a text of four lines, and rows less than 138 pixels high. UI test: `LibraryUITests`, with `testTheListWindowEndsAtTheKeyboardWhileItIsOnTheScreen`, `testTheScreenshotsOfTheFrames` `testTheConfirmationStandsAtItsPlace`, which finds the confirmation at its place, to the screen pixel, and `testTheTappedRowKeepsTheBarOfARowUnderTheFingerWhileTheConfirmationIsOnTheScreen`. By hand by QA: the screenshots of `LibraryUITests`, each next to its frame. The screenshot of the confirmation goes next to L20a at 375 points, L7b at 393 and L20b at 440 |
| C13 | The root of the phone is the main screen. With `-ClamRoot stage1` it is the stub of E-01 and the gallery, and their UI tests pass. Each word of `-ClamFake` gives its state. After a failure, "Try again" brings the rows. | T5, T6 | UI tests: `LibraryUITests`, with `testTheRootIsTheMainScreenWithTheBooksOfTheLibrary`, `testTheWordNoBookGivesTheMessageOfAnEmptyLibraryWithNoAction`, `testTheWordBooksWaitGivesTheMessageOfALibraryThatReads` and `testTheWordBooksFailGivesTheReasonAndTryAgainBringsTheRows`. Also `AboutScreenUITests` and `KitGalleryUITests`, which start the app with `-ClamRoot stage1` |
| C14 | The documents follow, as "Documents that follow" says. | T1 to T6 | QA reads them and runs `make lint` |
| C15 | On kyukhin's phone the list window is as the page draws it, and it works. | T6 | By hand on the device, kyukhin: the steps below |

**The device check, C15.** It needs a TestFlight build, on kyukhin's word.

1. Clam opens with the two windows, next to `library.html` on the Mac. The
   list has 14 books, each with its count and 0 percent. No window has black
   at its sides.
2. The list scrolls, and the thumb follows it.
3. The text `sea` leaves the rows with that word, and the window ends at the
   keyboard. The text `zzz` gives the message. The clear control brings each
   book again.
4. REM shows "TAP A BOOK". A tap on a book and "Cancel" change nothing. REM,
   a book and "Remove" take the book out of the list.
5. A tap on the book of 80 chapters shows them. SORT changes rows 4, 5, 9
   and 10. BACK returns to the same place of the list.
6. "Twelve hours" has one row with `12:00:00`.
7. With VoiceOver on, a swipe reaches each control and each row, and no
   decoration. A row of a book has the action "Remove". With the keyboard on
   the screen, that action brings the confirmation, and the keyboard goes
   away. While the confirmation is on the screen, a swipe reaches its title,
   its text and its two actions, and nothing behind it.
8. After the app starts again, the list has 14 books.

## Open questions

None. The gate of 2026-12-24 closed the three questions of the draft:
decisions 1, 2 and 3 of "Decisions", and "History".

## History

- 2026-12-22: first draft.
- 2026-12-24: the text has the answers of the designer of 2026-12-22: the
  frames L18 and L19, the five places `list-tap-*` and the rule of `scrim`.
  The kit gets two things, not three: it has the line of the black box
  since #146. `LibraryConfirmation` and a sixth state of `-ClamFake`, for
  L18, are new. The cut is T0 to T6.
- 2026-12-24: approved by kyukhin. He answered (translated): "1 a, 2 a, 3 a, 4 a, 5 yes, 6 yes, 7 yes". Questions 1 to 3 are the decisions 1, 2 and 3 above. Questions 4 to 7 are the pages. They are the tap areas, the rule of `scrim`, the frames L18 and L19, and the note for the main window before E-08. The pages are `approved`. The tickets are #175 to #181.
- 2026-12-24: the review of PR #182 found two gaps. C5, "The first time",
  decision 6 and "The library" now allow "Try again" of L12. Step 3 of C15
  has a new order. No behavior changed.
- 2026-12-26: T2 (#177) built the 14 books. The plan row C2 names its tests.
  The OVERVIEW names the 14 books, and the specs of E-02 and E-09 have a line
  in "History" each (C14). The spec of E-09 also names the limit of rows of
  CarPlay in its row "Books listed".
- 2026-12-26: #178 (T3) built the five tap areas and the pattern of `scrim`. A button under
  the list, the search field and its clear control take their areas from the places
  `list-tap-*`. The pattern is the view `KitScrim`. The test names of C11 and C12 are in the
  plan. The places of REM and SORT meet at 4 pixels. The two controls are never on the
  screen together, as the two drawings of the page show.
- 2026-12-26: #176 adds the names of the tests of C3, C4 and C5. "The
  library" now says that a source that does not list its collections gives
  no book. The library does not call `collections()` of that source, because
  MS-14 makes the call fail. No behavior changed. The ticket did not name
  this sentence. The architect approved it on 2026-12-26 as a small detail
  (rule 4 of `docs/specs/README.md`), and the spec stays `approved`.
- 2026-12-28: #179 (T4) names the tests of C6 and C7. "Texts" has no text for
  the number of a chapter row and for a duration in words, so #179 adds two.
  The number is `[n].`, as board K5 of `kit.html` shows it. A duration in words
  has hours from one hour, as the end text has them:
  `12 hours 0 minutes 0 seconds`. A count has no mark between groups of digits.
  The model keeps the chapters that the library gave, so the rows of a book
  come at once when it opens again.
- 2026-12-28: the architect approved the details of the line above as small
  details (rule 4 of `docs/specs/README.md`), and the spec stays `approved`.
  The frames L9 to L11 of `library.html` show the number with its dot. The
  words of a duration keep the form of the page, `42 minutes 10 seconds`.
- 2026-12-28: the architect also approved four small details of the model of
  #179. A text that the user types in Loading, None or Failed stays in the
  field, and it becomes the search when the books come. On the level "books",
  a tap on REM sets it on or off also while the place of the rows holds a
  message. The message of a failure is one text: its sentence, a space and
  the reason, as L12 shows it. A place of the list is a row, so BACK puts the
  same row at the top of the list.
- 2026-12-29: #180 (T5) names the tests of C9 to C13. Three details came up.
  First, the page drew the confirmation of L7b for one phone only. The view
  first put it at the same share of the screen height. The designer then gave
  the place `list-confirm`, and the view follows it. Second, REM is a word of the letter
  sheet of the look. The view holds it as a literal, not as a key of the
  String Catalog. Its label for VoiceOver is a key. Third, the list of the
  kit has no call that tells which row is at the top, so the view does not
  call `listScrolled(toRow:)`. After a search the view puts the list at the
  place of the model. #181 needs that call for BACK. The architect has to
  approve these details as small details (rule 4 of `docs/specs/README.md`).
- 2026-12-29: the architect approved the second and the third detail of the
  line above as small details (rule 4 of `docs/specs/README.md`), and the
  spec stays `approved`. The first detail is a look, so the designer draws
  its rule and kyukhin approves it. BACK and SORT of #181 are words of the
  same sheet (`skin.md`, "Alphabets"), so they are literals too. The spec of
  E-06 says what a translation does with these words. For the third detail,
  `KitList` gets a call that tells the row at its top. A new ticket before
  #181 adds the call and changes "The kit". The call adds no look.
- 2026-12-29: the architect also approved three small details of #180. For
  VoiceOver the confirmation is one modal element. Apple's documentation of
  the trait `isModal` says that an assistive technology then ignores each
  sibling element that is not modal. The model does nothing behind the
  confirmation (#179). No UI test can show what VoiceOver reads, and none
  can read the action "Remove" of a row. Nobody checked the two on a phone.
  Step 7 of C15 checks the action. The architect adds the check of the
  confirmation to that step before #181 starts. In the plain skin, which
  only the UI tests use, an empty search field gives its prompt as its value.
- 2026-12-29: the designer gave the rule for the first detail of #180, and
  kyukhin approved it ("Decisions", 2026-12-29). The confirmation stands at
  the place `list-confirm` of `skin.md`. The frames L20a and L20b draw it at
  375 and 440 points. The table of the level "books" and C12 name the two
  frames. "The screen" and C12 name the place, and C12 has a unit test and a
  UI test for it. #180 keeps the two numbers of the place in
  `LibraryLayout`, because it does not change the kit. The new ticket before
  #181 makes the place a name of the skin contract.
- 2026-12-29: the architect approved one more small detail of #180 (rule 4
  of `docs/specs/README.md`), and the spec stays `approved`. The action
  "Remove" of VoiceOver can bring the confirmation while the search field
  has the keyboard. The keyboard then goes away, as "Removal" now says. The
  pattern covers the whole screen (rule of `scrim`), and iOS draws the
  keyboard over the app. The field takes no typing behind the confirmation
  (#179), and no frame has a confirmation with the keyboard. The view sends
  the keyboard away, and REM stays off on that path (#179). No UI test can
  do that action, so step 7 of C15 checks it. Step 7 also checks that
  VoiceOver reads only the confirmation, as the architect said above.
- 2026-12-29: #180 built the place `list-confirm` and the keyboard rule. The
  view counts the lines of the text from the height that the kit gives the
  picture, because the kit does not tell the count. The confirmation has no
  opacity until that height is read. `testTheKeyboardGoesAwayWhenRemIsTappedAndDoesNotComeBack`
  proves the keyboard rule on the path of a tap on REM. The view also sends
  the keyboard away when the confirmation comes with no tap, but no test can
  do the action "Remove" of VoiceOver. QA reads that from the code.
- 2026-12-29: the architect changed a ruling. The line of this date about
  the rule of the designer left the two numbers of `list-confirm` in
  `LibraryLayout`. But the skin contract has each name of `skin.md` but two
  (spec E-05, C3), and `SkinNamesTests` and `SkinValuesTests` compare the
  contract with that file. So the names of a place come in the commit that
  brings its rows. #180 adds `listConfirm` and `aboutConfirm` to
  `PlaceName`, with the numbers of `skin.md`, and `SkinNamesTests` counts 44
  places. #180 changes no other file of `DesignSystem`. `LibraryConfirmation`
  reads `list-confirm` from the skin, and `FeatureLibrary` holds no copy of
  its two numbers. #190 does not get the place. No module, no boundary and
  no dependency changes, so the spec stays `approved`.
- 2026-12-29: the architect approved one more small detail of #180 (rule 4
  of `docs/specs/README.md`), and the spec stays `approved`. It is the
  reading of the height, which the line of #180 above tells of. For the
  count of lines, the view uses the height of the picture and two numbers of
  `skin.md`, `confirm-height` and `confirm-line`.
  `testTheConfirmationStandsAtItsPlace` proves the place for three lines of
  text and for more. #184 has a line about a kit that tells the count.
- 2026-12-29: QA returned #180 with two findings. First, frames L7b, L20a and
  L20b draw the tapped row with the bar of a row under the finger. The view now
  gives that row to `held` of `KitList` while its confirmation is on the
  screen, and the bar goes away with "Cancel" and with "Remove". Second, the
  UI test of the place now takes the width of the picture as the edge of 220
  pixels, as the kit draws it. At 466 points the difference of two edges is one
  screen pixel more. No behavior of the spec changed.
- 2026-12-30: #190 (T5a) built the call of "The kit". `KitList` tells the row at its top with
  `onTopRowChange`. The scroll view reports the offset 0 once before the list appears. Then the
  list scrolls to `initialRow`. So the list does not tell a report that comes before it appears.
  The gallery has the second probe line. The test names of C10 are in the plan.
- 2026-12-30: the review of #190 found that a list with fewer rows than its place holds cannot
  scroll to `initialRow`, so it stays at row 0. The call now tells the row that the list settles
  on, not `initialRow`. C10 has a unit test for it, because the gallery has no short list.
- 2026-12-31: #192 (T5b) changed `TextWrap`, which breaks a word that is wider than a line. It
  makes one layout of the word. The start and the end of each letter come from that layout. So
  the work grows with the length of the word and not with its cube. The lines do not change. A
  long search text no longer stalls the screen. The tests of C10 are in the plan.
