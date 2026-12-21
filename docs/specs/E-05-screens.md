# E-05: the screens of v0.1.0

> Status: implemented (approved by kyukhin 2026-12-19, first approval: 2026-12-12) · Milestone: v0.1.0 · Epic: #10 · Tickets: #142 (T1), #143 (T2), #144 (T3), #145 (T4), #146 (T5), #147 (T6), #166 (T7), #167 (T8) · Updated: 2026-12-21

This file is a part of the spec `E-05-retro-design-and-ui-kit.md`, and
kyukhin approves the two together. Read that spec first.

On 2026-12-12 kyukhin answered that the designer draws every phone screen of
`v0.1.0` now. `v0.1.0` covers PRD M1 to M6 and M11 to M14. This file names
each screen and each frame of its page: what the screen holds and what it
does. How it looks is the designer's. The interface is English only.

The spec of the epic that builds a screen owns its behavior. When that spec
changes a state, the designer draws the state again, and kyukhin approves it.
The words of a page are samples: the specs of E-10, E-11 and E-14 write the
texts of their windows.

## The main screen

The spec says what its two windows hold. In each frame they fill the width of
the screen.

Frames of `library.html`: 17 states in 19 frames, because L7 and L13 have two
frames each. The main window is in P4 in each.

| No. | State of the list window |
|---|---|
| L1 | Books, loading |
| L2 | Books, listed: 12 rows or more, one marked, one with a title longer than its place, progress 0, 37 and 100 percent |
| L3 | Books, none: a message of two or three sentences and one action. The text is E-14's |
| L4 | Books, failed: a message with the reason, and an action that tries again. No network is this state with another reason |
| L5 | Search: a text, rows and the keyboard |
| L6 | Search: a text and no row |
| L7 | Remove: REM is on, and the confirmation |
| L8 | Chapters, loading |
| L9 | Chapters, in the order of the source: one marked, one with a title longer than its place |
| L10 | Chapters, by file name |
| L11 | Chapters of a book of one file: one row |
| L12 | Chapters, failed |
| L13 | L2 and L5 at 375 by 667 points |
| L14 | The way to add a book: the button ADD under the finger (E-11) |
| L15 | A book that the source no longer has: its row has a mark, and its progress stays (E-11, E-12, PRD §10) |
| L16 | The session ended: the books stay, and a tap on a chapter brings the sign-in window (E-10, PRD §9) |
| L17 | L2 at 440 by 956 points |

Frames of `player.html`: 13 states. The list window is in L2 in each.

| No. | State of the main window |
|---|---|
| P1 | No book yet |
| P2 | Loading: from the tap to the first sound |
| P3 | Playing: chapter 3 of 80, a title longer than its place, a file of two channels |
| P4 | Paused |
| P5 | The slider under the finger |
| P6 | Failed: a message with the reason |
| P7 | Waiting for the network (PRD §10) |
| P8 | The end of the book |
| P9 | Playing at 11:02:05 in a file of 12 hours and one channel |
| P10 | P3 at 375 by 667 points |
| P11 | After the app opens: the last book stands at its place, paused, and play continues it (E-13, PRD M6) |
| P12 | The way to About: a tap on the shell in the corner (E-14) |
| P13 | P3 at 440 by 956 points |

## The task windows

Sign in, add a book and About are task windows of the kit. A task window
stands in the place of the list window, and the main window stays and works.
The action that leaves closes it, and so does the square with the cross in
its title ("Decisions" of the spec). That square answers a tap on 33 by 33
pixels and has the label "Close". The squares of the main window and of the
list window stay decorations.

| Window and page | Built by | Holds | Does |
|---|---|---|---|
| Sign in, `sign-in.html` | E-10 (PRD M1, §9) | One step at a time, as the source asks for it: the phone number, the code from Telegram, the two-step password. A step has two lines of text, and a third line for the busy mark or for what is wrong. It has one text field, and the actions "Cancel" and "Next". The field of the password hides its letters. The number and the code take the keyboard of digits | It comes when a function needs the account: the user adds a book with no session, or the session ended. It also comes from the About window. After the last step it goes |
| Add a book, `add-book.html` | E-11 (PRD M2) | A text field for the link, and an action that looks the link up. Then the preview: the title of the book and the count of its chapters, with the actions "Add" and "Cancel" | It comes from the button ADD, and from the action of the message of an empty list (L3). After "Add" it goes, and the book is the first row of the list. It changes nothing in the source |
| About, `about.html` | E-14 (PRD M12), E-10 | The name of the app. The four promises of PRD §3. The version and the build. A row with the address of the repository. The account: signed in or not, with the action "Sign in" or "Sign out" | It comes from the shell in the corner of the main window. A tap on the row opens the repository in the browser of iOS. "Sign out" asks for a confirmation, and the books stay in the list (PRD §9) |

| Page | States |
|---|---|
| `sign-in.html`: 13 states in 14 frames | Each of the three steps: empty, with a text, busy (S1 to S9). A wrong value: the third line names the field, and the step stays (S10). A wait that the source asks for (S11). No network (S12). After the session ended (S13). S5 at 375 by 667 points (S14) |
| `add-book.html`: 10 states in 11 frames | Empty (A1). With a link (A2). Busy (A3). The preview (A4). The link is not recognized (A5). The account has no access to the book (A6). No audio is behind the link (A7). The book is in the list already (A8). A wait that the source asks for (A9). No network (A10). A2 at 375 by 667 points (A11) |
| `about.html`: 3 states in 4 frames | Signed in (B1). Not signed in (B2). The confirmation of "Sign out" (B3). B1 at 375 by 667 points (B4) |

## The lock screen

`lock-screen.html` draws one square picture, and E-08 gives it to iOS (PRD
M5). The picture is the same for each book ("Decisions" of the spec). iOS
draws the rest of the lock screen: the title of the chapter, the title of the
book and four buttons. The buttons are play, pause, back 30 seconds and
forward 30 seconds.

The page has sketches of that screen only, because iOS decides its sizes and
they are not known. So the developer of the ticket of E-08 for the lock
screen checks at which sizes iOS draws the picture.

## Not a screen of v0.1.0

- Settings: `v0.1.0` has nothing that the user sets.
- The first run: it is the state L3 of `library.html`, with the text of E-14.
- The sleep timer (E-16), bookmarks (E-17), the download (E-18) and the car
  screen (E-19): later releases.
- How App Review signs in: not known (PRD §9). The ADR before E-10 says
  whether it needs a screen.
- The keyboard and the browser: iOS draws them.

## History

- 2026-12-12: first draft, after kyukhin's answer to question 4 of the spec.
- 2026-12-12: the designer drew each page. This file names each frame, and
  the frames of the main screen moved here from the spec.
- 2026-12-12: approved by kyukhin: "yes", to the gate of the two spec files,
  `skin.md` and the nine pages.
- 2026-12-12: the header names the issues of the tickets #142 to #147.
- 2026-12-19: all tickets done. The device check of #146 passed. The status is `implemented`.
- 2026-12-19: back to `draft` with the spec (#163). The windows fill the
  width of each frame. L17 and P13 are new: the designer asked for these two
  frames at 440 points, accepted by default. The square with the cross has 33
  by 33 pixels.
- 2026-12-19: approved by kyukhin (translated) with the spec: "1 yes, 2 yes,
  3 yes", to the three questions of the gate of #163. "History" of the spec
  has the questions. The status is `approved`, not `implemented`: the code
  has `pixel` at 4/3 points until the new tickets.
- 2026-12-19: the header names the issues of the tickets #166 and #167.
- 2026-12-21: kyukhin approved the frames L17 and P13 on 2026-12-19, with the pages: "1 yes". The words "accepted by default" of the line of 2026-12-19 were true only before that answer. All tickets done. The status is `implemented`.
