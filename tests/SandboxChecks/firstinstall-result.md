# Sandbox check: FirstInstall

Run on 2026-12-27 14:07 by Start-SandboxCheck.ps1 -Check FirstInstall: 11 of 11 passed, inside Windows Sandbox (test level 1). 

| Time | Area | Check | Result | Detail |
| --- | --- | --- | --- | --- |
| 14:05:30.646 | Sandbox | Who the checks run as | recorded | account WDAGUtilityAccount; member of Administrators: True; integrity level: high, elevated; Windows 10.0.26100.0; PowerShell 5.1.26100.10248 |
| 14:05:31.767 | Sandbox | Smart App Control turned off inside the Sandbox | recorded | before: Smart App Control state: 1; enforced policies: ; latest refusals:  |
| 14:05:58.851 | Install | A terminal in the app folder runs .\ExplorerNote.exe --install | passed | Open in Terminal is in the Sandbox: False (Windows Terminal is not installed there). Windows PowerShell started in the app folder ran the command |
| 14:06:02.795 | Install | The install message | passed | events typed: none, the terminal ran the command; after 3953 ms: OK / Explorer Note is installed and running. In a File Explorer folder, press Ctrl+Shift+Alt+N to add a note. |
| 14:06:02.892 | Install | The installed app runs | passed | process 7812; file type opens with: "C:\Users\WDAGUtilityAccount\AppData\Local\Programs\ExplorerNote\ExplorerNote.exe" "%1" |
| 14:07:03.126 | R5 case 1 | New top-level windows in the minute after the install | recorded | 1: 14:06:03.497 0x3024A ConsoleWindowClass of powershell 'Administrator: Windows PowerShell 5.1', command line: "C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe" -NoExit -NoProfile -Command .\ExplorerNote.exe --install  |
| 14:07:06.691 | R5 case 3 | Hotkey in the new window | passed | brought to the front: True; sent 8; note: #New Note.xnote; rename box: True; app held the keys before: True; same app process: True; front: 0x202C6 CabinetWClass of explorer; log: 14:07:05.899 info   hotkey pressed, active window 0x202C6 CabinetWClass of explorer / 14:07:06.438 info   hotkey: created C:\Scratch\first\new1\#New Note.xnote / 14:07:06.464 detail rename started for #New Note.xnote, 22 ms after it was created, 564 ms after the press |
| 14:07:07.490 | R5 case 3 | Hotkey in the first window open before the install | passed | brought to the front: True; sent 8; note: #New Note.xnote; rename box: True; app held the keys before: True; same app process: True; front: 0x50044 CabinetWClass of explorer; log: 14:07:07.272 info   hotkey pressed, active window 0x50044 CabinetWClass of explorer / 14:07:07.288 info   hotkey: created C:\Scratch\first\old1\#New Note.xnote / 14:07:07.321 detail rename started for #New Note.xnote, 32 ms after it was created, 49 ms after the press |
| 14:07:08.350 | R5 case 3 | Hotkey in the second window open before the install | passed | brought to the front: True; sent 8; note: #New Note.xnote; rename box: True; app held the keys before: True; same app process: True; front: 0x202FC CabinetWClass of explorer; log: 14:07:08.066 info   hotkey pressed, active window 0x202FC CabinetWClass of explorer / 14:07:08.084 info   hotkey: created C:\Scratch\first\old2\#New Note.xnote / 14:07:08.142 detail rename started for #New Note.xnote, 57 ms after it was created, 76 ms after the press |
| 14:07:09.222 | R5 case 3 | Hotkey in the new window again | passed | brought to the front: True; sent 8; note: #New Note (2).xnote; rename box: True; app held the keys before: True; same app process: True; front: 0x202C6 CabinetWClass of explorer; log: 14:07:08.935 info   hotkey pressed, active window 0x202C6 CabinetWClass of explorer / 14:07:08.951 info   hotkey: created C:\Scratch\first\new1\#New Note (2).xnote / 14:07:09.015 detail rename started for #New Note (2).xnote, 64 ms after it was created, 80 ms after the press |
| 14:07:12.159 | R5 case 1 | A note double-clicked after the install | passed | events taken: 5; note window: True; front: 0xC04FC WinUIDesktopWin32WindowClass of ExplorerNote 'First' |
| 14:07:27.176 | R5 case 1 | New top-level windows in the 15 seconds after a note was double-clicked | recorded | 2: 14:07:12.237 0xC04FC WinUIDesktopWin32WindowClass of ExplorerNote 'First', command line: "C:\Users\WDAGUtilityAccount\AppData\Local\Programs\ExplorerNote\ExplorerNote.exe" --background / 14:07:12.268 0x10524 Windows.UI.Core.CoreWindow of TextInputHost 'Windows Input Experience', command line: "C:\Windows\SystemApps\MicrosoftWindows.Client.CBS_cw5n1h2txyewy\TextInputHost.exe" -ServerName:InputApp.AppXk0k6mrh4r2q0ct33a9wgbez0x7v9cz5y.mca |
| 14:07:28.128 | R5 case 3 | Hotkey in the new window after the note closed | passed | sent 8; note: #New Note (3).xnote; rename box: True; app held the keys before: True; same app process: True; front: 0x202C6 CabinetWClass of explorer; log: 14:07:27.842 info   hotkey pressed, active window 0x202C6 CabinetWClass of explorer / 14:07:27.857 info   hotkey: created C:\Scratch\first\new1\#New Note (3).xnote / 14:07:27.923 detail rename started for #New Note (3).xnote, 65 ms after it was created, 81 ms after the press |
| 14:07:28.233 | Lead 1 | Every change of the active window has its event in the app's log | passed | changes seen by the poll: 12; active window lines in the app's log: 8; changes with no log line within a second: 0, of which 0 right after this script's own switch and 0 otherwise:  |
| 14:07:28.253 | Setup | Errors in the app's log | passed | 0 error lines |

On the host:

- 14:05:12 Windows Sandbox started with 20261227-140512-FirstInstall\sandbox.wsb
- 14:05:12 Active window on the host: another program's window
- 14:05:12 Sandbox process started: WindowsSandboxRemoteSession (66672)
- 14:05:13 Sandbox process started: WindowsSandboxServer (19316)
- 14:05:34 asked 'minimized'; Sandbox window found: True; minimized: True; active window on the host: another program's window
- 14:07:28 The inside script finished after 136 seconds
- 14:07:48 The Sandbox closed by itself
