# Sandbox check: Probe

Run on 2026-12-27 02:40 by Start-SandboxCheck.ps1 -Check Probe: 13 of 14 passed, inside Windows Sandbox (test level 1). 

| Time | Area | Check | Result | Detail |
| --- | --- | --- | --- | --- |
| 02:39:09.916 | Sandbox | Who the checks run as | recorded | account WDAGUtilityAccount; member of Administrators: True; integrity level: high, elevated; Windows 10.0.26100.0; PowerShell 5.1.26100.10248 |
| 02:39:13.224 | Sandbox | Windows refused to start the app; what application control says | recorded | This command cannot be run due to the error: An Application Control policy has blocked this file. Smart App Control state: 1; enforced policies: ; latest refusals:  |
| 02:39:13.430 | Sandbox | With Smart App Control off in the Sandbox, the app starts | passed | Smart App Control state: 0; enforced policies: ; latest refusals:  |
| 02:39:14.000 | App | The release build writes a start line with its version | passed | info   start: Explorer Note 0.1.0+13e13f59552762ae584b52ab6e3cc935d4e01661, C:\App\ExplorerNote.exe, arguments '--background' |
| 02:39:19.255 | front | The host put the Sandbox window in this state | passed | host: asked 'front'; Sandbox window found: True; minimized: False; active window on the host: the Sandbox window |
| 02:39:21.055 | front | A hotkey registered from a script fires on keys sent with SendInput | passed | registered: True (error 0); events taken by SendInput: 8, 8, 8; fired 3 of 3; active window: none |
| 02:39:25.115 | front | Keys typed into File Explorer's rename box rename the file | passed | File Explorer in front: True; rename box opened: True; files: probe name.txt |
| 02:39:29.442 | front | The app's hotkey, pressed with File Explorer in front, makes a note with its name open | passed | events taken: 8; note made: True; rename box: True; log: info   hotkey pressed, active window 0x30054 CabinetWClass of explorer / info   hotkey: created C:\Scratch\note-front\#New Note.xnote |
| 02:39:34.674 | minimized | The host put the Sandbox window in this state | passed | host: asked 'minimized'; Sandbox window found: True; minimized: True; active window on the host: the Sandbox window |
| 02:39:36.446 | minimized | A hotkey registered from a script fires on keys sent with SendInput | passed | registered: True (error 0); events taken by SendInput: 8, 8, 8; fired 3 of 3; active window: 0x100D8 Progman of explorer |
| 02:39:39.151 | minimized | Keys typed into File Explorer's rename box rename the file | passed | File Explorer in front: True; rename box opened: True; files: probe name.txt |
| 02:39:42.737 | minimized | The app's hotkey, pressed with File Explorer in front, makes a note with its name open | passed | events taken: 8; note made: True; rename box: True; log: info   hotkey pressed, active window 0x8031A CabinetWClass of explorer / info   hotkey: created C:\Scratch\note-minimized\#New Note.xnote |
| 02:39:47.977 | behind | The host put the Sandbox window in this state | FAILED | host: asked 'behind'; Sandbox window found: True; minimized: False; active window on the host: the Sandbox window |
| 02:39:49.727 | behind | A hotkey registered from a script fires on keys sent with SendInput | passed | registered: True (error 0); events taken by SendInput: 8, 8, 8; fired 3 of 3; active window: 0x100D8 Progman of explorer |
| 02:39:52.439 | behind | Keys typed into File Explorer's rename box rename the file | passed | File Explorer in front: True; rename box opened: True; files: probe name.txt |
| 02:39:56.048 | behind | The app's hotkey, pressed with File Explorer in front, makes a note with its name open | passed | events taken: 8; note made: True; rename box: True; log: info   hotkey pressed, active window 0x303AC CabinetWClass of explorer / info   hotkey: created C:\Scratch\note-behind\#New Note.xnote |

On the host:

- 02:38:47 Windows Sandbox started with 20261227-023847-Probe\sandbox.wsb
- 02:38:47 Active window on the host: a window of the Sandbox
- 02:38:47 Sandbox process started: WindowsSandboxRemoteSession (57752)
- 02:38:47 Active window on the host: another program's window
- 02:38:47 Sandbox process started: WindowsSandboxServer (30856)
- 02:39:14 asked 'front'; Sandbox window found: True; minimized: False; active window on the host: the Sandbox window
- 02:39:15 Active window on the host: the Sandbox window
- 02:39:30 asked 'minimized'; Sandbox window found: True; minimized: True; active window on the host: the Sandbox window
- 02:39:43 asked 'behind'; Sandbox window found: True; minimized: False; active window on the host: the Sandbox window
- 02:39:56 asked 'front'; Sandbox window found: True; minimized: False; active window on the host: the Sandbox window
- 02:40:02 The inside script finished after 76 seconds
- 02:40:21 The Sandbox closed by itself
