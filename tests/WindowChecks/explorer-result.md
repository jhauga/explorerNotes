# File Explorer checks

Run on 2026-12-27 00:21 by Run-ExplorerChecks.ps1: 25 of 25 passed. No keystrokes or mouse input were simulated. The note file type stays registered for the debug build.

| Area | Check | Result | Detail |
| --- | --- | --- | --- |
| File type | Registered for the debug build, under HKEY_CURRENT_USER | passed | exit code 0 |
| Background | Runs in the background with a tray icon | passed | tray icon entry Windows made: yes |
| Double-click | Opening a note starts its window in the running app | passed | window: 'Groceries' |
| One at a time | Opening the same note again keeps one window | passed | 1 note window(s); in front: True |
| Outside change | Renamed elsewhere: the window follows the new name | passed | window: 'Shopping', title field: 'Shopping' |
| Outside change | Changed elsewhere with no edits here: the note reloads | passed | 'Milk\rEggs\rButter' |
| Outside change | Changed elsewhere while edited here: both versions kept, and the note says where | passed | note: 'Mine', copy: 'Theirs', status: 'Another program changed this note while you were editing it. Your text is saved here, and theirs is in "Shopping (conflict)".' |
| Outside change | Deleted elsewhere: the text stays and the note says so | passed | status: 'The note's file was deleted or moved. Your text is still here, and saving puts it back.' |
| Outside change | The next save puts the file back | passed | exists: True |
| One at a time | Opening another note saves and closes the first | passed | windows: Other |
| Background | Closing the note leaves the app running for the hotkey | passed |  |
| Hotkey | Held while File Explorer is the active window | passed | foreground is the second window: True, its active tab is the second tab: True |
| New note | Lands in the active tab of the active window, and nowhere else | passed | b2\#New Note.xnote |
| New note | Its name is open for typing in that tab | passed | 00:21:00.397 [60328] rename started for #New Note.xnote |
| New note | Typing a title replaces the prefix, and the prefix comes back | passed |  |
| New note | In the other window it lands in that window's active tab; Esc keeps the placeholder with its prefix | passed | a2\#New Note.xnote 00:21:01.382 [60328] created scratch\explorer\a2\#New Note.xnote |
| Hotkey | Released while another program is active, so the keys reach it | passed | in front: a note window |
| Places | A folder that cannot be written to: no file anywhere, and a notification says why | passed | 00:21:05.041 [60328] notice: No note was added. Windows does not allow writing to this note or its folder. |
| Places | This PC: no file anywhere, and a notification says why | passed | tab shows '::{20D04FE0-3AEA-1069-A2D8-08002B30309D}'; 00:21:09.300 [60328] notice: Open a folder first. A note can go in a folder on a drive or a network share, but not in places like This PC or search results. |
| Places | A zip folder: no file anywhere, and a notification says why | passed | tab shows 'archive.zip'; 00:21:13.297 [60328] notice: Zip folders cannot hold a note. Open a normal folder to add one. |
| Places | The zip file is unchanged | passed |  |
| Settings | A change to the settings file is read while the app runs | passed | 00:21:15.221 [60328] settings read: prefix '!', hotkey Ctrl+Shift+Alt+J |
| Settings | The prefix from the settings file is the one taken off a note's name | passed | window: 'Errand' |
| Settings | The hotkey from the settings file is the one held in File Explorer, and the old one is let go | passed | File Explorer in front: True; Ctrl+Shift+Alt+J held: True; Ctrl+Shift+Alt+N free: True |
| Background | --quit ends the running app cleanly | passed | exit code 0 |

Notification settings keys Windows added during the run: none.
