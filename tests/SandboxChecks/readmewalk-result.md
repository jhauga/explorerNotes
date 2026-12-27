# Sandbox check: ReadmeWalk

Run on 2026-12-27 13:45 by Start-SandboxCheck.ps1 -Check ReadmeWalk: 11 of 11 passed, inside Windows Sandbox (test level 1). 

| Time | Area | Check | Result | Detail |
| --- | --- | --- | --- | --- |
| 13:44:11.764 | Sandbox | Who the checks run as | recorded | account WDAGUtilityAccount; member of Administrators: True; integrity level: high, elevated; Windows 10.0.26100.0; PowerShell 5.1.26100.10248 |
| 13:44:12.776 | Sandbox | Smart App Control turned off inside the Sandbox | recorded | before: Smart App Control state: 1; enforced policies: ; latest refusals:  |
| 13:44:12.776 | Download | Clone from GitHub | recorded | not walked: the Sandbox runs with networking off, and has no git |
| 13:44:12.776 | Build | Build the app folder | recorded | not walked: the Sandbox has no .NET SDK and no network for its packages; the published app folder stands in for artifacts\ExplorerNote |
| 13:44:29.247 | Install | Steps 1 and 2: the app folder, a right-click on an empty spot, Open in Terminal | recorded | clicked at 1447,425; menu: View, Sort by, Group by, New, Properties, Show more options, System; Windows Terminal installed: False |
| 13:44:30.873 | Install | Without Open in Terminal: 'powershell' typed into File Explorer's address bar opens it in the app folder | passed | a console opened: 0x4030A ConsoleWindowClass of powershell 'Windows PowerShell 5.1', working in 'C:\App\' |
| 13:44:35.810 | Install | Step 3: the command, and 'A message says Explorer Note is installed and running', a tray icon | passed | run by Windows PowerShell started in the app folder; message: 'OK / Explorer Note is installed and running. In a File Explorer folder, press Ctrl+Shift+Alt+N to add a note. / Explorer Note / System Menu Bar / System / Close'; running from the installed folder: True; log: 13:44:34.179 info   tray icon added: True |
| 13:44:35.813 | Install | 'Its files are in %LOCALAPPDATA%\Programs\ExplorerNote' | passed |  |
| 13:44:36.993 | Install | 'you can delete the folder you installed from' | passed | no console was open; deleted after the console closed: True, after 0 s; last error: ; processes holding it: ; the app still running: True |
| 13:44:43.703 | Add a note | Steps 1 and 2: a folder, the keys; 'A note named #New Note appears, with its name selected' | passed | note: #New Note.xnote; the name box shows '#New Note', selected: 0-9 |
| 13:44:47.795 | Add a note | Step 3: 'Groceries' and Enter; 'The note is now named #Groceries', near the top | passed | files: #Groceries.xnote, apple.txt, Budget.txt, Zebra.txt; listed as #Groceries: True; a dialog: False; the list, top to bottom: apple.txt, Budget.txt, Zebra.txt, #Groceries; after a refresh: #Groceries, apple.txt, Budget.txt, Zebra.txt |
| 13:44:50.109 | Add a note | 'If you press Esc instead, the note keeps the name #New Note' | passed | note: #New Note.xnote; files: #Groceries.xnote, #New Note.xnote, apple.txt, Budget.txt, Zebra.txt |
| 13:44:53.281 | Write in a note | Step 1: a double-click; 'The sticky note opens near the mouse pointer, with ... the cursor ready below it' | passed | shown: True; the front window: True; the double-click point inside the note: True; the field with the cursor: 'Note text' |
| 13:44:55.294 | Write in a note | Step 2: typing; 'Explorer Note saves a second after you stop typing' | passed | read from the file two seconds after the last key |
| 13:44:55.404 | Write in a note | Step 3: a click outside; 'The note saves and closes' | passed | clicked at 1407,739; closed: True |
| 13:44:55.404 | Setup | No error line in the log | passed | 0 error lines |

On the host:

- 13:43:54 Windows Sandbox started with 20261227-134354-ReadmeWalk\sandbox.wsb
- 13:43:54 Active window on the host: another program's window
- 13:43:55 Sandbox process started: WindowsSandboxRemoteSession (59648)
- 13:43:55 Sandbox process started: WindowsSandboxServer (45584)
- 13:44:15 asked 'minimized'; Sandbox window found: True; minimized: True; active window on the host: another program's window
- 13:44:55 The inside script finished after 61 seconds
- 13:45:15 The Sandbox closed by itself
