# The skin: the look as named values

> Status: approved. kyukhin approved it on 2026-12-12, and the note of `line-step` on 2026-12-16. kyukhin approved the windows that fill the width of the screen on 2026-12-19. kyukhin approved the rule of `scrim` and the five places `list-tap-*` on 2026-12-24. kyukhin approved the two places `list-confirm` and `about-confirm`, with their paragraphs, on 2026-12-29.

This file gives each value of the look a name. The values here are the retro
skin, the look of `v0.1.0` (PRD M13). It is the look of
`screens/player-demo.html`, the study that kyukhin approved on 2026-12-11. A
page uses a color name as a CSS custom property: `display-text` is
`--display-text`. The UI kit uses the same name in camel case: `displayText`
(spec of E-05, "The skin contract"). Another skin gives each name another
value.

A value is a color, a number, a place, a picture or an alphabet. A name says
what the value is for. No page and no screen has a value without a name.

## The windows and the pixel of the look

The screen is two windows of the study: the main window, and under it the
list window. Each window is a picture of flat pixels, pixel for pixel as the
study draws it. A state changes only the content over a picture: a text, a
time, a thumb, a lamp, the rows.

One pixel of the look is `pixel`: the width of the screen divided by
`window-width`. So each window fills the width of the screen on each phone.
The kit makes each picture larger with hard edges. It draws no soft edge, no
round corner, no shadow and no smooth change of color.

`pixel` is not a whole count of screen pixels. So the kit moves each edge
to the nearest screen pixel. A picture counts its pixels from its own top
left pixel. A part of a picture counts its pixels from the top left pixel of
the whole picture. So a part has the same screen pixels as it has in the
whole picture. A content that stands over a picture counts its pixels from
the top left pixel of that picture, not from its own top left pixel. So an
edge of a content is on the same screen pixel as the edge of the picture
under it. Edge `n` of a picture is `n` times `pixel` from that pixel, moved
to the nearest screen pixel. So a pixel of the look is a whole count of
screen pixels. That count is one more or one less than the count of the
pixel next to it. No screen pixel has a color between two colors of a
picture.

An example: a screen of 393 points has 1179 screen pixels, so `pixel` is
4.2873 screen pixels. The main window starts at screen pixel 0. The lit word
stereo stands at 241 of the main window, and its top line starts 5 pixels
later. So that line starts at edge 246 of the window. 246 times 4.2873 is
1054.67, so the line starts at screen pixel 1055. It does not start at 1054,
which is 1033 for the 241 pixels plus 21 for the 5 pixels.

A row of a list is a picture for this rule: it counts its pixels from its
own top left pixel. So each row has the same height in screen pixels, and
each row draws a letter in the same way. A list moves by whole screen pixels.

The thumb of a list moves with the rows, so it moves by whole screen pixels
too. From side to side it stands on the grid of its window. From top to
bottom it is a picture for this rule: it counts its pixels from its own top
pixel. So the thumb has the same height and the same lines at each place.
At the start of the list its top is the top of the rows. At the end of the
list its bottom is the last screen pixel of the rows. Between the two it
moves in proportion to the list, to the nearest screen pixel. An example: on
a screen of 393 points a list of 7 rows is 987 screen pixels high. The thumb
is 77 screen pixels high. So the top of the thumb moves from screen pixel 0
of the rows to screen pixel 910.

A message, a confirmation and a task window are pictures for this rule too.

`scrim` is a pattern of squares behind a confirmation. It covers the whole
screen, with the two insets of iOS. A square is one `pixel`: it is not one
screen pixel. The pattern counts its squares from the top left pixel of the
screen, and each edge follows the rule of a picture. The square in column `c`
and row `r`, each counted from 0, has the color `scrim` when `c` plus `r` is
an even number. Through each other square, the user sees the screen behind
it. An example: a
screen of 393 by 852 points has 275 columns and 597 rows of squares, and the
screen cuts the last row. There a square is 4 or 5 screen pixels wide and
high.

A confirmation stands in the window of the action that brings it, at a place
of that window: `list-confirm` or `about-confirm`. Its start is 27 pixels
after the start of the window. So it is in the middle of the width, and the
odd pixel goes after it. Its top left pixel is on a whole screen pixel: the
kit moves each distance of the place to the nearest screen pixel.

The confirmation of a removal counts its top from the end of the rows. So it
moves with the bottom of the list window, and its two actions stay near the
thumb on each phone. An example: on a screen of 393 by 852 points the rows
end at screen pixel 2291. 138 times `pixel` is 592 screen pixels, so the top
of the confirmation is screen pixel 1699. `screens/library.html` gives the
numbers of two other phones.

The table gives `pixel` for each width of an iPhone that the app is for.
The list of the phones and Display Zoom are from the memory of the designer.

| Width, points | iPhone | Screen pixels for a point | `pixel`, points | The 275 columns, in screen pixels | A row, in screen pixels and in points |
|---|---|---|---|---|---|
| 375 | SE of the 2nd and 3rd generation | 2 | 1.364 | 75 of 2, 200 of 3 | 90: 45 |
| 375 | 11 Pro, 12 mini, 13 mini | 3 | 1.364 | 250 of 4, 25 of 5 | 135: 45 |
| 390 | 12, 12 Pro, 13, 13 Pro, 14, 16e | 3 | 1.418 | 205 of 4, 70 of 5 | 140: 46.67 |
| 393 | 14 Pro, 15, 15 Pro, 16 | 3 | 1.429 | 196 of 4, 79 of 5 | 141: 47 |
| 402 | 16 Pro, 17, 17 Pro | 3 | 1.462 | 169 of 4, 106 of 5 | 145: 48.33 |
| 414 | 11 | 2 | 1.505 | 272 of 3, 3 of 4 | 99: 49.5 |
| 414 | 11 Pro Max | 3 | 1.505 | 133 of 4, 142 of 5 | 149: 49.67 |
| 420 | Air | 3 | 1.527 | 115 of 4, 160 of 5 | 151: 50.33 |
| 428 | 12 Pro Max, 13 Pro Max, 14 Plus | 3 | 1.556 | 91 of 4, 184 of 5 | 154: 51.33 |
| 430 | 14 Pro Max, 15 Plus, 15 Pro Max, 16 Plus | 3 | 1.564 | 85 of 4, 190 of 5 | 155: 51.67 |
| 440 | 16 Pro Max, 17 Pro Max | 3 | 1.600 | 55 of 4, 220 of 5 | 158: 52.67 |
| 320 | SE in Display Zoom | 2 | 1.164 | 185 of 2, 90 of 3 | 77: 38.5 |
| 320 | A phone of 375, 390 or 393 points in Display Zoom | 3 | 1.164 | 140 of 3, 135 of 4 | 115: 38.33 |

The study has a third window, the equalizer window. It is a later release:
no screen has it. `screens/kit.html` draws it, and `window-equalizer` is its
picture. `screens/player.html` lists each part of the screen as a function
or as a decoration.

A task window is a window that the study does not have: sign in, add a book,
About. Its top, its face and its bottom are parts of the main window of the
study, with another title. It stands in the place of the list window and is
as high as its content.

## A skin from a file

On 2026-12-11 kyukhin asked for skins from presets, and later possibly from
files of the user. Such a skin gives a value for each name of "Colors". It
gives a file for each name of "Pictures", with the same count of pixels. It gives a
number only where its value is not the value of this file. It names its font
from the fonts that the app has: a skin file brings no font and no code. The
kit has no shape that only this look needs.

## The phones

The spec of E-05 names the phones. A skin does not change these numbers. The
app is portrait only.

|  | Reference phone | Smallest phone |
|---|---|---|
| Model | iPhone 16 | iPhone SE, 2nd generation |
| Screen, points | 393 by 852 | 375 by 667 |
| Screen pixels for a point | 3 | 2 |
| Top inset of iOS, points | 59 | 20 |
| Bottom inset of iOS, points | 34 | 0 |
| Keyboard of iOS, points high | 336 | 260 |
| `pixel`, points | 393/275: 1.429 | 375/275: 1.364 |
| Screen at each side of a window, points | 0 | 0 |
| Top of the main window, points under the top of the screen | 59: the top inset | 20: the top inset |
| Bottom of the list window, points over the bottom of the screen | 34: the bottom inset | 0 |

A window is `window-width` pixels wide and fills the width of the screen
on each phone. The main window starts at the top inset of iOS. The screen
over it and under the list window is `screen-back`. The list window stands
under the main window and goes down to the bottom inset. The rows of the list
take the spare height: that height is a count of screen pixels, not of
pixels of the look. While the keyboard is on the screen, the list window ends
at the keyboard.

The widest phone is the iPhone 16 Pro Max: 440 by 956 points, at 3 screen
pixels for a point. Its insets are 62 points at the top and 34 points at the
bottom, from the memory of the designer.

## Colors

A value is `#rrggbb`. Each color is flat. The look has one value for each
name: it does not follow the light or dark setting of iOS. A picture has the
colors of its file, and those colors have no name.

| Name | Value | Used for |
|---|---|---|
| `screen-back` | `#000000` | The screen over the main window and under the list window |
| `frame-face` | `#292940` | The flat face of the frame at the sides of a list |
| `frame-light` | `#6a6a7a` | The lit lines of that frame |
| `frame-dark` | `#1d1d2d` | The dark lines of that frame |
| `display-back` | `#000000` | The back of a list, of the title line, of a small box |
| `display-edge-light` | `#717186` | The lit line after and under a small box that the kit draws |
| `display-edge-dark` | `#222235` | The dark line over and before that box |
| `display-text` | `#00e200` | A lit text: the title line, a number, a row, a message, the text of a field |
| `display-text-dim` | `#00a000` | The second text of a row, the prompt of a field |
| `display-text-marked` | `#ffffff` | The texts of the marked row, and the first line of a task window |
| `display-text-warn` | `#e8a81c` | A line that says what is wrong, and the mark of a book that the source no longer has |
| `row-bar` | `#0000c6` | The bar behind the marked row, and behind a row under the finger |
| `time-text` | `#00f800` | The digits of the time display |
| `time-colon` | `#03f605` | The colon of the time display |
| `time-text-dim` | `#00a000` | The dashes of a time display with no time |
| `sign` | `#00e800` | The sign before the time |
| `lamp-play-on` | `#00e800` | The first lamp before the time, while the book plays |
| `lamp-play-off` | `#0a3c14` | That lamp, not lit |
| `lamp-busy-on` | `#f02000` | The second lamp before the time, while Clam loads or waits |
| `lamp-busy-off` | `#4e0f00` | That lamp, not lit |
| `lamp-on` | `#00e800` | A lit lamp of the progress mark, and of the busy mark of a message |
| `lamp-off` | `#0a3c14` | A lamp that is not lit |
| `spectrum-peak` | `#969696` | The line over a bar of the spectrum |
| `field-edge-focus` | `#00e200` | The edge of a text field with the keyboard |
| `button-face` | `#bdced6` | The face of a button |
| `button-face-pressed` | `#a9bac4` | The face of a button under the finger |
| `button-edge` | `#adb5c6` | The outer line of a button, and the line before its shade |
| `button-light` | `#efffff` | The lit line of a button |
| `button-shade` | `#7b8494` | The shade line of a button |
| `button-dark` | `#4a5a6b` | The dark line of a button |
| `button-corner` | `#8494a5` | The corner pixels of a button |
| `button-corner-dark` | `#526373` | The dark corner pixels of a button |
| `button-text` | `#2f374d` | The text of a button |
| `button-text-disabled` | `#7b8494` | The text and the picture of a disabled button |
| `list-button-face` | `#bfcdd3` | The face of a button under the list, behind a new text |
| `danger-face` | `#b03a28` | The face of the button of an action that removes something |
| `danger-edge` | `#e08c7c` | The outer line of that button |
| `danger-light` | `#ffd0c4` | The lit line of that button |
| `danger-shade` | `#7c2416` | The shade line of that button |
| `danger-dark` | `#4c120a` | The dark line of that button |
| `danger-text` | `#ffffff` | The text of that button |
| `confirm-face` | `#31314d` | The face of a confirmation |
| `confirm-edge-light` | `#6a6a7a` | The lit line around a confirmation |
| `confirm-edge-dark` | `#0c0c18` | The dark line around a confirmation |
| `confirm-title` | `#ffffff` | The title of a confirmation |
| `confirm-text` | `#d4d4d9` | The text of a confirmation |
| `scrim` | `#000000` | Each second square of the pattern behind a confirmation. A square is one `pixel` |

Each text has a contrast of 5.9 to 1 or more with its back. The lowest is
`button-text` on `button-face-pressed`. The one exception is `button-text-disabled` on
`button-face`: 2.3 to 1.

## Alphabets

The skin has no font file and no font of iOS. It has four alphabets of
bitmap letters, drawn by us. The interface is English only. The Russian and
the Greek letters serve the titles of books from the source. The first three
alphabets have the 230 letters of the
spec of E-05, "The letters". Where the study has a letter, the alphabet has
that letter of the study. One pixel of a letter is one `pixel`.

| Name | Source | Rows | Used for |
|---|---|---|---|
| `font-display` | `graphics/letters-display.svg` | 7: 6 and one row under the line | The title line, a number, a text field, a button with a text |
| `font-list` | `graphics/letters-list.svg` | 9: 7 and two rows under the line | A row, a message, the text of a confirmation |
| `font-title` | `graphics/letters-title.svg` | 7 | The title of a confirmation |
| `font-button` | `graphics/letters-button.svg` | 5 | A new text on a button under the list. It has 21 letters, in the order of its sheet: `A B C E F H I K L M O P Q R S T U i a d m`. The sheet has one line, and a cell is 6 pixels wide. The letters `a`, `d` and `m` are the wide A, D and M of the study. The kit writes `add`, `REm`, `BACK` and `SORT` |

The first three sources have the letters in the order of "The letters", 23
in a line. A cell is 8 pixels wide, and 10 pixels in `letters-title`. The
gray line under a letter gives its width. The step to the next letter is
that width and 1 pixel. In `font-list` a letter of one column, and the
space, have a step of 3 pixels. A scrolling title, a number and the text of
a text field have the step `line-step`.

A button, a scrolling title and the prompt of a text field write their text
in capital letters. A text field writes its text as the user typed it.

## Numbers

The unit is `pixel`, but where the table gives another unit.

| Name | Value | Used for |
|---|---|---|
| `pixel` | screen width / `window-width` | One pixel of the look: one pixel of the study. It is a rule, and no skin gives it. It is 1.429 pt on the reference phone and 1.364 pt on the smallest phone |
| `tap-min` | 44 pt | The width and the height of a tap target where the study has the space. The kit makes it a whole count of pixels, up: 31 on the reference phone and 33 on the smallest phone. A place of 33 pixels in this file stays 33 pixels |
| `window-width` | 275 | The width of each window, and the count of pixels of the look in the width of the screen |
| `window-height` | 116 | The height of the main window |
| `list-top-height` | 20 | The height of the top of the list window |
| `list-bottom-height` | 38 | The height of the bottom of the list window |
| `row-height` | 33 | The height of a row: 47 points on the reference phone and 45 points on the smallest phone. It is the one value for that height. A later release lets the user set it. The other end is the compact list of the study: 13 pixels |
| `row-lines` | 2 | The most lines of text in a row: a book has two, a chapter one. A compact list has one |
| `row-text-left` | 2 | The space before the first text of a row |
| `row-text-right` | 3 | The space after the end text and after the progress mark of a row |
| `row-gap` | 6 | The space between the title of a row and its end text |
| `row-number-gap` | 3 | The space between the number of a row and its title |
| `row-title-top` | 5 | The top of the title in a row with a second text or a progress mark |
| `row-second-top` | 18 | The top of the second text of a row: 13 pixels under the title, as the lines of the study |
| `row-single-top` | 12 | The top of the title in a row with one line |
| `row-progress-top` | 20 | The top of the progress mark of a row |
| `line-step` | 5 | The step of a letter in a scrolling title, in a number and in a text field. A letter wider than 4 pixels has its width and 1 pixel. The letters `T`, `*` and `/` are exceptions. Each is 5 pixels wide and has the step 5, as in the study. So each touches the letter after it |
| `line-letters` | 31 | The count of letters in the title line |
| `field-letters` | 18 | The count of letters in the black box under the list. 16 with the control that clears the text |
| `digit-step` | 12 | The distance from a digit of the time to the digit after it |
| `colon-step` | 6 | The width that a colon takes between two digits. The colon starts 1 pixel before it |
| `digit-narrow-step` | 9 | The same distance in a time with hours |
| `colon-narrow-step` | 5 | The same width in a time with hours |
| `spectrum-bars` | 19 | The count of bars of the spectrum |
| `spectrum-step` | 4 | The distance from a bar to the bar after it |
| `lamp-size` | 3 | The width and the height of a lamp before the time, and of a lamp of the busy mark of a message |
| `lamp-gap` | 2 | The space between the two lamps of the busy mark of a message |
| `busy-step` | 0.4 s | The time that a lamp of a busy mark is lit |
| `progress-lamps` | 10 | The count of lamps of the progress mark |
| `progress-lamp-width` | 3 | The width of a lamp of the progress mark |
| `progress-lamp-height` | 5 | The height of that lamp |
| `progress-lamp-step` | 4 | The distance from that lamp to the lamp after it |
| `message-padding-side` | 5 | The space before a message in a list |
| `message-padding-top` | 6 | The space over a message in a list |
| `message-line` | 13 | The distance from a line of a message to the line after it |
| `message-gap` | 5 | The space between the text of a message and its action |
| `button-height` | 17 | The height of a button with a text |
| `button-padding-side` | 6 | The space before and after the text of that button |
| `press-shift` | 1 | The distance that a text or a picture moves, right and down, on a pressed button |
| `confirm-width` | 220 | The width of a confirmation |
| `confirm-height` | 78 | The height of a confirmation with three lines of text |
| `confirm-line` | 11 | The distance from a line of its text to the line after it |
| `confirm-button-width` | 96 | The width of each of its two buttons |
| `level-travel` | 50 | The distance that the thumb of a small slider moves |
| `slider-travel` | 218 | The distance that the thumb of the long slider moves |
| `scroll-rate` | 4 /s | The count of steps of a scrolling title in a second. A step is one letter |
| `scroll-pause` | 2 s | The time that a scrolling title stands at its start |

## Places

A place is a start, a top, a width and a height, in this order. A place of
two numbers is a start and a top. The main window counts them from the top
left pixel of `window-main`.

| Name | Value | Used for |
|---|---|---|
| `main-lamp-play` | 24, 28, 3, 3 | The first lamp before the time |
| `main-lamp-busy` | 24, 34, 3, 3 | The second lamp |
| `main-sign` | 30, 28 | The sign before the time |
| `main-time` | 99, 26 | The time: the pixel after its last digit, and its top |
| `main-spectrum` | 24, 43, 75, 16 | The spectrum |
| `main-line` | 111, 27 | The first letter of the title line |
| `main-number-1` | 111, 43 | The bit rate in kbps, of 3 digits. A shorter number ends at the same place |
| `main-number-2` | 156, 43 | The sample rate in kHz, of 2 digits. A shorter number ends at the same place |
| `main-word-mono` | 217, 41 | The word mono, lit or not lit |
| `main-word-stereo` | 241, 41 | The word stereo, lit or not lit |
| `main-volume` | 107, 58 | The thumb of the orange slider at 0 |
| `main-balance` | 177, 58 | The thumb of the green slider at its start. Its middle is 12 pixels after it, and it moves 24 pixels |
| `main-slider` | 17, 72 | The thumb of the long slider at 0 |
| `main-buttons` | 16, 88, 22, 17 | The first button under the slider. The step to the next button is 23 pixels. The buttons 1, 2, 3 and 5 are previous chapter, play, pause and next chapter |
| `main-button-picture` | 6, 4 | The picture of a button, from the start and the top of the button. The picture of the third button starts at 5 |

The list window counts them from the top left pixel of `window-list-top`,
but where the table gives another top.

| Name | Value | Used for |
|---|---|---|
| `list-rows` | 11, 20, 245 | The rows: their start, their top and their width |
| `list-bar` | 12, 244 | The bar of a row: its start and its width |
| `list-thumb` | 260, 20 | The thumb of the list at its highest place. At its lowest place its bottom is the end of the rows |
| `list-buttons` | 14, 8, 22, 18 | The first button under the list, from the top of `window-list-bottom`. The step to the next button is 29 pixels |
| `list-button-text` | 3, 6 | A new text on a button, from the start and the top of the button. A word stands in the middle of the 22 pixels, and an odd pixel goes after it: `BACK` and `SORT` start at 3, `REm` at 4. The one exception is `add`, which starts at 3, as ADD in the picture of the window. On a pressed button each start is 1 pixel later |
| `list-button-back` | 2, 4, 17, 9 | The part of a button that the kit fills with `list-button-face` behind a new text |
| `list-field` | 130, 8, 92, 10 | The black box, from the same top |
| `list-field-text` | 132, 10 | The first letter of its text |
| `list-field-clear` | 216, 10 | The control that clears the text |
| `list-field-edge` | 129, 7, 94, 12 | The lit edge of the box with the keyboard: a line of 1 pixel |
| `list-time` | 198, 23 | The minutes in the small box. The colon is at 207 and the seconds at 211 |
| `list-confirm` | 27, -138 | The confirmation of a removal, from the top of `window-list-bottom`. Its top is 138 pixels over the end of the rows, and 60 pixels of the rows are under it. Each line of text over three puts the top `confirm-line` pixels higher, so the actions stay at their place. If the rows are not as high as that distance, the top of the confirmation is the top of the rows |
| `list-tap-button-1` | 7, 0, 33, 33 | The tap area of the first button under the list, from the top of `window-list-bottom`: ADD, and BACK on the level of the chapters. It ends where `list-tap-button-2` starts |
| `list-tap-button-2` | 40, 0, 33, 33 | The tap area of the second button, REM. It starts with the bar before the button: 3 pixels of the picture |
| `list-tap-button-3` | 69, 0, 33, 33 | The tap area of the third button, SORT. It starts with the bar before the button |
| `list-tap-field` | 130, 0, 92, 33 | The tap area of the black box while it is a search field. While the control that clears the text is on the screen, the area ends where `list-tap-clear` starts: it is 72 pixels wide |
| `list-tap-clear` | 202, 0, 33, 33 | The tap area of the control that clears the text. Its middle, from side to side, is the middle of its picture |

The last five places are the tap areas of the bottom of the list window.
Each counts its top from the top of `window-list-bottom`, and each is 33
pixels high. So no area goes into a row, and each area stays 33 pixels on
each phone, as `tap-min` says. Two areas that are on the screen at the same
time share no pixel.

A task window counts them from the top left pixel of its top picture.

| Name | Value | Used for |
|---|---|---|
| `task-height` | 138 | The height of the sign-in window and of the add-a-book window. The About window is 210 pixels high |
| `task-top-height` | 22 | The height of the top of a task window |
| `task-bottom-height` | 10 | The height of its bottom |
| `task-close` | 242, 0, 33, 33 | The area of the square with the cross, which closes a task window. Its picture is a part of the top, at 265, 4 |
| `task-panel` | 11, 24, 253, 46 | The black panel with three lines. In the About window it is 142 pixels high |
| `task-line` | 16, 29 | The first line of the panel. The step to the next line is 13 pixels |
| `task-busy` | 16, 58 | The busy mark of the third line. Its text starts 9 pixels after the start of the mark |
| `task-field` | 11, 76, 253, 12 | The text field |
| `task-field-text` | 15, 79 | The first letter of its text. A hidden letter is a square of 3 pixels, 2 pixels lower, at a step of 5 pixels |
| `task-field-clear` | 255, 79 | The control that clears the text |
| `task-buttons` | 11, 107 | The action that leaves. The action that goes on ends at 264. A button is 33 pixels wide at least |
| `about-row` | 12, 111, 251, 33 | The row of the repository. Its text has the top 123 |
| `about-account` | 16, 149 | The account line |
| `about-buttons` | 11, 176 | The two actions of the About window |
| `about-confirm` | 27, 89 | The confirmation of Sign out, as frame B3 of `screens/about.html` draws it |

## Pictures

A picture is an SVG file `graphics/[name].svg`, drawn by us. One pixel of
its file is one `pixel`. `screens/kit.html` draws each picture. The first
nine are windows: four of the study, and five parts of a task window. The
kit draws each other picture over a window. The title of the list window is "PLAYLIST", and the title of the
equalizer window is "EQUALIZER". A picture of one color gets its color from the kit. A digit gets
`time-text`, the colon gets `time-colon`, and a sign gets `sign`.
`icon-clear` gets `display-text`. Each other picture keeps the colors of its
file. A disabled button draws each pixel of its picture in
`button-text-disabled`, over `button-face`.

| Name | Pixels | Used for |
|---|---|---|
| `window-main` | 275 by 116 | The main window, with nothing that a state changes |
| `window-equalizer` | 275 by 116 | The equalizer window of the study. A later release: no screen has it |
| `window-list-top` | 275 by 20 | The top of the list window |
| `window-list-bottom` | 275 by 38 | The bottom of the list window, with nothing that a state changes |
| `window-sign-in-top` | 275 by 22 | The top of the sign-in window: the top of the main window with another title |
| `window-add-book-top` | 275 by 22 | The top of the add-a-book window |
| `window-about-top` | 275 by 22 | The top of the About window |
| `window-task-body` | 275 by 1 | One row of the face of the main window. The kit repeats it down the body of a task window |
| `window-task-bottom` | 275 by 10 | The bottom of a task window: the last 10 rows of the main window |
| `spectrum-bar` | 3 by 16 | A bar of the spectrum. The kit draws its lower rows, as many as the bar is high |
| `digit-0` | 9 by 13 | The digit 0 of the time display |
| `digit-1` | 9 by 13 | The digit 1 of the time display |
| `digit-2` | 9 by 13 | The digit 2 of the time display |
| `digit-3` | 9 by 13 | The digit 3 of the time display |
| `digit-4` | 9 by 13 | The digit 4 of the time display |
| `digit-5` | 9 by 13 | The digit 5 of the time display |
| `digit-6` | 9 by 13 | The digit 6 of the time display |
| `digit-7` | 9 by 13 | The digit 7 of the time display |
| `digit-8` | 9 by 13 | The digit 8 of the time display |
| `digit-9` | 9 by 13 | The digit 9 of the time display |
| `digit-colon` | 3 by 13 | The colon of the time display |
| `digit-minus` | 9 by 13 | The minus sign of the time display, and a dash of a time display with no time |
| `digit-narrow-0` | 7 by 13 | The digit 0 of a time with hours |
| `digit-narrow-1` | 7 by 13 | The digit 1 of a time with hours |
| `digit-narrow-2` | 7 by 13 | The digit 2 of a time with hours |
| `digit-narrow-3` | 7 by 13 | The digit 3 of a time with hours |
| `digit-narrow-4` | 7 by 13 | The digit 4 of a time with hours |
| `digit-narrow-5` | 7 by 13 | The digit 5 of a time with hours |
| `digit-narrow-6` | 7 by 13 | The digit 6 of a time with hours |
| `digit-narrow-7` | 7 by 13 | The digit 7 of a time with hours |
| `digit-narrow-8` | 7 by 13 | The digit 8 of a time with hours |
| `digit-narrow-9` | 7 by 13 | The digit 9 of a time with hours |
| `digit-narrow-colon` | 2 by 13 | The colon of a time with hours |
| `digit-narrow-minus` | 7 by 13 | The minus sign of a time with hours |
| `sign-play` | 5 by 9 | The sign before the time while the book plays |
| `sign-pause` | 5 by 9 | The sign before the time while the book is paused |
| `icon-clear` | 5 by 5 | The control that clears a text field |
| `icon-previous` | 12 by 10 | The picture of the first button of the main window, previous chapter, on a pressed button |
| `icon-play` | 11 by 10 | The picture of the second button, on a pressed button |
| `icon-pause` | 11 by 10 | The picture of the third button, on a pressed button |
| `icon-next` | 11 by 10 | The picture of the fifth button, next chapter, on a pressed button |
| `thumb-level` | 14 by 11 | The thumb of a small slider |
| `thumb-level-held` | 14 by 11 | That thumb under the finger |
| `thumb-level-disabled` | 14 by 11 | That thumb of a disabled slider |
| `thumb-slider` | 28 by 10 | The thumb of the long slider |
| `thumb-slider-held` | 28 by 10 | That thumb under the finger |
| `thumb-slider-disabled` | 28 by 10 | That thumb of a disabled slider |
| `thumb-list` | 8 by 18 | The thumb of the scroll bar of a list |
| `word-mono-on` | 24 by 12 | The word mono, lit: the file that plays has one channel |
| `word-mono-off` | 24 by 12 | The word mono, not lit |
| `word-stereo-on` | 27 by 12 | The word stereo, lit: the file that plays has two channels |
| `word-stereo-off` | 27 by 12 | The word stereo, not lit |

## The icon, the first screen and the lock screen

These values are not a part of the skin contract. iOS reads the icon and the
first screen from the app target (spec of E-05, "Decisions"). The icon is a
placeholder, accepted by kyukhin on 2026-12-12. The final icon comes later.
`screens/app-icon.html` draws them. The pictures are
`graphics/app-icon.svg`, `graphics/app-icon-dark.svg`,
`graphics/app-icon-tinted.svg` and `graphics/launch-mark.svg`.
`screens/lock-screen.html` draws `graphics/lock-picture.svg`, the square
picture of a book that iOS has on the lock screen, and gives its values.

These pictures do not follow `pixel`. iOS draws them at its own sizes:
the shell of the first screen is 120 by 100 points on each phone.

| Name | Value | Used for |
|---|---|---|
| `icon-shell` | `#c9a64a` | The shell |
| `icon-pearl` | `#f4eac7` | The pearl |
| `icon-well` | `#000000` | The sunken square of the app icon |
| `icon-edge-light` | `#717186` | The lit line after and under that square |
| `icon-edge-dark` | `#0c0c18` | The dark line over and before that square |
| `launch-back` | `#000000` | The color of the screen before the first frame |
