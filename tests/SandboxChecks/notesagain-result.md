# Sandbox check: NotesAgain

Run on 2026-12-27 11:07 by Start-SandboxCheck.ps1 -Check NotesAgain: 17 of 29 passed, inside Windows Sandbox (test level 1). 

| Time | Area | Check | Result | Detail |
| --- | --- | --- | --- | --- |
| 11:04:38.800 | Sandbox | Who the checks run as | recorded | account WDAGUtilityAccount; member of Administrators: True; integrity level: high, elevated; Windows 10.0.26100.0; PowerShell 5.1.26100.10248 |
| 11:04:40.098 | Sandbox | Smart App Control turned off inside the Sandbox | recorded | before: Smart App Control state: 1; enforced policies: ; latest refusals:  |
| 11:04:43.799 | Setup | The app is installed with --install --quiet and runs | passed |  |
| 11:04:55.117 | R4 | Try 1 | FAILED | Rename message shown: True (MainInstructionIcon / The file or folder does not exist. / OK); final name #Title 1: True; File Explorer's rename 14.7217 ms after Enter; the app's rename 0 ms after File Explorer's; renames seen: 11:04:54.093/#New Note.xnote/Title 1.xnote ; 11:04:54.093/Title 1.xnote/#Title 1.xnote; log: 11:04:53.672 detail rename started for #New Note.xnote, 1052 ms after it was created / 11:04:54.102 detail renamed to Title 1.xnote, prefix: #Title 1.xnote |
| 11:04:57.068 | R4 | Try 2 | FAILED | Rename message shown: True (MainInstructionIcon / The file or folder does not exist. / OK); final name #Title 2: True; File Explorer's rename -0.46 ms after Enter; the app's rename 0 ms after File Explorer's; renames seen: 11:04:56.574/#New Note.xnote/Title 2.xnote ; 11:04:56.574/Title 2.xnote/#Title 2.xnote; log: 11:04:56.195 detail rename started for #New Note.xnote, 1041 ms after it was created / 11:04:56.585 detail renamed to Title 2.xnote, prefix: #Title 2.xnote |
| 11:05:00.386 | R4 | Try 3 | FAILED | no rename box: sent 8; note: #New Note.xnote; rename box: False; app held the keys before: True; same app process: True; front: 0x30040 CabinetWClass of explorer; log: 11:04:57.079 info   hotkey pressed, active window 0x30040 CabinetWClass of explorer / 11:04:57.091 info   hotkey: created C:\Scratch\notes\r4\#New Note.xnote / 11:04:57.771 info   hotkey released, active window 0x60276 / 11:04:57.824 info   hotkey Ctrl+Shift+Alt+N registered, active window 0x30040 / 11:05:00.106 info   notice: The note is in the folder. Select it and press F2 to give it a title. (taken by Windows: True) |
| 11:05:02.657 | R4 | Try 4 | FAILED | Rename message shown: True (MainInstructionIcon / The file or folder does not exist. / OK); final name #Title 4: True; File Explorer's rename 7.7976 ms after Enter; the app's rename 1 ms after File Explorer's; renames seen: 11:05:02.146/#New Note (2).xnote/Title 4.xnote ; 11:05:02.147/Title 4.xnote/#Title 4.xnote; log: 11:05:01.751 detail rename started for #New Note (2).xnote, 1329 ms after it was created / 11:05:02.147 detail renamed to Title 4.xnote, prefix: #Title 4.xnote |
| 11:05:05.933 | R4 | Try 5 | FAILED | no rename box: sent 8; note: #New Note (2).xnote; rename box: False; app held the keys before: True; same app process: True; front: 0x30040 CabinetWClass of explorer; log: 11:05:02.669 info   hotkey pressed, active window 0x30040 CabinetWClass of explorer / 11:05:02.681 info   hotkey: created C:\Scratch\notes\r4\#New Note (2).xnote / 11:05:05.743 info   notice: The note is in the folder. Select it and press F2 to give it a title. (taken by Windows: True) |
| 11:05:05.937 | R4 | Summary | FAILED | the Rename message appeared in 3 of 5 tries |
| 11:05:15.544 | R5 case 4 | Delete a note closed, try 1 | FAILED | gone after Delete: False; back 2 seconds after the note closed: True |
| 11:05:23.352 | R5 case 4 | Delete a note closed, try 2 | FAILED | gone after Delete: False; back 2 seconds after the note closed: True |
| 11:05:31.080 | R5 case 4 | Delete a note closed, try 3 | FAILED | gone after Delete: False; back 2 seconds after the note closed: True |
| 11:05:38.732 | R5 case 4 | Delete a note closed, try 4 | FAILED | gone after Delete: False; back 2 seconds after the note closed: True |
| 11:05:46.500 | R5 case 4 | Delete a note closed, try 5 | FAILED | gone after Delete: False; back 2 seconds after the note closed: True |
| 11:05:54.186 | R5 case 4 | Delete a note front, try 1 | passed | note opened: True; after a click on File Explorer, note closed: True; gone after Delete: True; back 2 seconds after the note closed: False |
| 11:06:01.441 | R5 case 4 | Delete a note front, try 2 | passed | note opened: True; after a click on File Explorer, note closed: True; gone after Delete: True; back 2 seconds after the note closed: False |
| 11:06:08.361 | R5 case 4 | Delete a note front, try 3 | passed | note opened: True; after a click on File Explorer, note closed: True; gone after Delete: True; back 2 seconds after the note closed: False |
| 11:06:15.560 | R5 case 4 | Delete a note front, try 4 | passed | note opened: True; after a click on File Explorer, note closed: True; gone after Delete: True; back 2 seconds after the note closed: False |
| 11:06:22.762 | R5 case 4 | Delete a note front, try 5 | passed | note opened: True; after a click on File Explorer, note closed: True; gone after Delete: True; back 2 seconds after the note closed: False |
| 11:06:29.653 | R5 case 4 | Delete a note behind, try 1 | passed | note opened: True; note still open behind File Explorer: True; after a click elsewhere, note closed: True; gone after Delete: True; back 2 seconds after the note closed: False |
| 11:06:36.889 | R5 case 4 | Delete a note behind, try 2 | passed | note opened: True; note still open behind File Explorer: True; after a click elsewhere, note closed: True; gone after Delete: True; back 2 seconds after the note closed: False |
| 11:06:44.061 | R5 case 4 | Delete a note behind, try 3 | passed | note opened: True; note still open behind File Explorer: True; after a click elsewhere, note closed: True; gone after Delete: True; back 2 seconds after the note closed: False |
| 11:06:51.212 | R5 case 4 | Delete a note behind, try 4 | passed | note opened: True; note still open behind File Explorer: True; after a click elsewhere, note closed: True; gone after Delete: True; back 2 seconds after the note closed: False |
| 11:06:58.324 | R5 case 4 | Delete a note behind, try 5 | passed | note opened: True; note still open behind File Explorer: True; after a click elsewhere, note closed: True; gone after Delete: True; back 2 seconds after the note closed: False |
| 11:06:58.340 | R5 case 4 | Summary | FAILED | notes that came back after being deleted: closed 5, open in front 0, open behind 0, of 5 each |
| 11:07:00.313 | R7 | Summary with the app running | passed | the note was the active window in 0 of 0 |
| 11:07:00.317 | R7 | Summary with the app not running | passed | the note was the active window in 0 of 0 |
| 11:07:00.321 | R5 after R7 | The hotkey in File Explorer right after a double-clicked note stayed behind it | passed | 0 presses, 0 made no note |
| 11:07:00.328 | R9 | Summary | passed | the note closed when its taskbar button was clicked in 0 of 5 tries |
| 11:07:00.480 | Lead 1 | Every change of the active window has its event in the app's log | passed | changes seen by the poll: 22; active window lines in the app's log: 16; changes with no log line within a second: 6, of which 6 right after this script's own switch and 0 otherwise: 11:05:50.195 0x20394 WinUIDesktopWin32WindowClass 7800 (after this script's own switch) / 11:05:50.259 0x402E0 CabinetWClass 7412 (after this script's own switch) / 11:05:57.449 0x24038E WinUIDesktopWin32WindowClass 7800 (after this script's own switch) / 11:05:57.512 0x402E0 CabinetWClass 7412 (after this script's own switch) / 11:06:11.548 0x503CA WinUIDesktopWin32WindowClass 7800 (after this script's own switch) / 11:06:11.611 0x402E0 CabinetWClass 7412 (after this script's own switch) |
| 11:07:00.489 | Setup | Errors in the app's log | passed | 0 error lines; app process at the end: 7800 |

On the host:

- 11:04:20 Windows Sandbox started with 20261227-110420-NotesAgain\sandbox.wsb
- 11:04:20 Active window on the host: another program's window
- 11:04:21 Sandbox process started: WindowsSandboxRemoteSession (65264)
- 11:04:21 Sandbox process started: WindowsSandboxServer (66128)
- 11:04:44 asked 'minimized'; Sandbox window found: True; minimized: True; active window on the host: another program's window
- 11:07:00 The inside script finished after 160 seconds
- 11:07:20 The Sandbox closed by itself
