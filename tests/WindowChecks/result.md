# Window checks

Run on 2026-12-27 14:12 by Run-WindowChecks.ps1: 27 of 27 passed. No keystrokes or mouse input were simulated.

| Area | Check | Result | Detail |
| --- | --- | --- | --- |
| Open | Title field shows the file name without prefix or extension | passed | 'Groceries' |
| Open | Body field shows the file text | passed | 'Milk\rEggs' |
| Open | Screen reader names come from the resource file | passed | 'Note title', 'Note text' |
| Open | The cursor is in the body when the note opens | passed | focused: 'NoteBody' |
| Open | Window is the 280 pixel paper plus a 40 pixel margin each side | passed | 322,460 450x450 at 120 dpi, expected 450x450 |
| Open | No caption, sizing border or maximize box | passed | style 0x14000000 |
| Open | Shown in the taskbar and Alt+Tab, not a tool window | passed | extended style 0x00000000 |
| Open | The window has its icon, big and small | passed | big: True, small: True |
| Open | Paper color for the light app mode | passed | #FFF5B8, expected #FFF5B8 |
| Maximize | System maximize command, as the window menu's Maximize sends | passed | 322,460 450x450 |
| Maximize | Double-click on a title bar | passed | 322,460 450x450 |
| Maximize | No title bar anywhere to double-click or drag: hit test never answers caption (2) | passed | code 1: 225 |
| Maximize | Direct maximize by another program (ShowWindow) | passed | 322,460 450x450 |
| Maximize | Resize to the left half of the screen, the size Win+Left snapping would give | passed | 0,0 450x450 |
| Maximize | Moved against the top-left screen edge | passed | -40,-40 450x450 |
| Autosave | Text set, left 1.6 seconds, process ended: text is on disk with CRLF | passed | 'Milk\r\nEggs\r\nBread' |
| Read-only folder | Autosave fails, note stays open and shows why | passed | 'Not saved. Windows does not allow writing to this note or its folder.' |
| Read-only folder | The offer to copy the text and close appears | passed |  |
| Read-only folder | The note on disk is unchanged | passed | 'Before' |
| Read-only folder | Closing is refused while the text cannot be saved | passed |  |
| Read-only folder | Once the folder can be written again, closing saves, and the app then ends cleanly | passed | exit code 0, 'After' |
| Rename | Leaving the title renames the file, colon cleaned, prefix and extension kept | passed | #NOTE - text.xnote / #Shopping.xnote |
| Rename | The title shows the cleaned name | passed | 'NOTE - text' |
| Rename | A title another note holds is refused with the reason | passed | 'Title not changed. Something named "#Shopping" is already in this folder.' |
| Rename | Both files are untouched | passed | #NOTE - text.xnote / #Shopping.xnote |
| Rename | Closing is refused while the title cannot be applied | passed |  |
| Rename | With the title put back, the note closes, and the app then ends cleanly | passed | exit code 0 |

## For a person to try

These need real keys or a real mouse. Open a note with `Open-TestNote.ps1`, then:

1. Press Win+Up. The note does not grow to fill the screen.
2. Press Win+Left, then Win+Right. The note keeps its size and does not fill half the screen.
3. Press Win+Z. No snap layouts menu appears for the note.
4. Double-click the paper's edge, outside the text. Nothing changes size.
5. Drag the note by its edge to the top of the screen, then to the left and right edges, and let go there. It moves, keeps its size, and stays open.
6. Type a line, wait two seconds, then end ExplorerNote.exe in Task Manager. Open the note in Notepad: the line is there.
7. Press Esc. The note saves and closes.
8. Open it again and click the desktop or another window. The note saves and closes, and the click still reaches what was clicked.
9. Open it again and press Alt+Tab to another window. The note stays open, and Alt+Tab brings it back.
10. Right-click in the text. The menu opens and the note stays open.
11. In the title, press Enter or the down arrow: the cursor moves to the text. On the first line of the text, press the up arrow: it moves back to the title.
12. Copy two lines of text from anywhere and paste them into the title. Only the first line goes in.
13. Drag the corner grip at the bottom right. The note grows and shrinks, but not below 200 by 160 or above 600 by 600.
