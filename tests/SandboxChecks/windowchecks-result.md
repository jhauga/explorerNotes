# Sandbox check: WindowChecks

Run on 2026-12-27 14:11 by Start-SandboxCheck.ps1 -Check WindowChecks: 6 of 9 passed, inside Windows Sandbox (test level 1). 

| Time | Area | Check | Result | Detail |
| --- | --- | --- | --- | --- |
| 14:08:29.014 | Sandbox | Who the checks run as | recorded | account WDAGUtilityAccount; member of Administrators: True; integrity level: high, elevated; Windows 10.0.26100.0; PowerShell 5.1.26100.10248 |
| 14:08:30.093 | Sandbox | Smart App Control turned off inside the Sandbox | recorded | before: Smart App Control state: 1; enforced policies: ; latest refusals:  |
| 14:08:37.751 | Setup | The app is installed and running, and owns the note file type | passed | file type: "%LOCALAPPDATA%\Programs\ExplorerNote\ExplorerNote.exe" "%1" |
| 14:09:24.063 | Checks | Run-WindowChecks | FAILED | 26 of 27 passed, in 29 s; FAILED  Open: The cursor is in the body when the note opens focused: '1' |
| 14:09:27.112 | Installed copy | After Run-WindowChecks | passed | running: %LOCALAPPDATA%\Programs\ExplorerNote\ExplorerNote.exe; file type: "%LOCALAPPDATA%\Programs\ExplorerNote\ExplorerNote.exe" "%1"; settings byte for byte: True |
| 14:09:40.677 | Checks | Run-MotionChecks | FAILED | 19 of 20 passed, in 14 s; FAILED  Frames while dragging with effects: 60 a second, no long frame 82 frames, average 29.87 ms, 95th percentile 32.46 ms, worst 50.54 ms, 4 over 33.4 ms |
| 14:09:43.684 | Installed copy | After Run-MotionChecks | passed | running: %LOCALAPPDATA%\Programs\ExplorerNote\ExplorerNote.exe; file type: "%LOCALAPPDATA%\Programs\ExplorerNote\ExplorerNote.exe" "%1"; settings byte for byte: True |
| 14:10:32.211 | Checks | Run-ExplorerChecks | FAILED | 24 of 25 passed, in 49 s; FAILED  Hotkey: Held while File Explorer is the active window foreground is the second window: False, its active tab is the second tab: True |
| 14:10:35.227 | Installed copy | After Run-ExplorerChecks | passed | running: %LOCALAPPDATA%\Programs\ExplorerNote\ExplorerNote.exe; file type: "%LOCALAPPDATA%\Programs\ExplorerNote\ExplorerNote.exe" "%1"; settings byte for byte: True |
| 14:10:49.420 | Checks | Run-LogChecks | passed | 8 of 8 passed, in 14 s |
| 14:10:52.420 | Installed copy | After Run-LogChecks | passed | running: %LOCALAPPDATA%\Programs\ExplorerNote\ExplorerNote.exe; file type: "%LOCALAPPDATA%\Programs\ExplorerNote\ExplorerNote.exe" "%1"; settings byte for byte: True |

On the host:

- 14:08:10 Windows Sandbox started with 20261227-140810-WindowChecks\sandbox.wsb
- 14:08:11 Active window on the host: a window of the Sandbox
- 14:08:11 Sandbox process started: WindowsSandboxRemoteSession (68716)
- 14:08:11 Active window on the host: another program's window
- 14:08:11 Sandbox process started: WindowsSandboxServer (66924)
- 14:08:38 asked 'minimized'; Sandbox window found: True; minimized: True; active window on the host: another program's window
- 14:10:52 The inside script finished after 162 seconds
- 14:11:12 The Sandbox closed by itself
