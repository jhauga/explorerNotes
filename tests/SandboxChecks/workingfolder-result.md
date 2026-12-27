# Sandbox check: WorkingFolder

Run on 2026-12-27 13:46 by Start-SandboxCheck.ps1 -Check WorkingFolder: 3 of 3 passed, inside Windows Sandbox (test level 1). 

| Time | Area | Check | Result | Detail |
| --- | --- | --- | --- | --- |
| 13:45:48.589 | Sandbox | Who the checks run as | recorded | account WDAGUtilityAccount; member of Administrators: True; integrity level: high, elevated; Windows 10.0.26100.0; PowerShell 5.1.26100.10248 |
| 13:45:49.605 | Sandbox | Smart App Control turned off inside the Sandbox | recorded | before: Smart App Control state: 1; enforced policies: ; latest refusals:  |
| 13:46:02.541 | Install | The installed app does not work in the folder it was installed from, so that folder can be deleted | passed | process 7960 C:\Users\WDAGUtilityAccount\AppData\Local\Programs\ExplorerNote\ExplorerNote.exe, working in 'C:\Users\WDAGUtilityAccount\AppData\Local\Programs\ExplorerNote\'; the terminal has ended: True; the app folder: deleted |
| 13:46:17.153 | Double-click | The app, started by a double-clicked note, does not work in the note's folder, so that folder can be renamed | passed | note opened: True; process 6640 C:\Users\WDAGUtilityAccount\AppData\Local\Programs\ExplorerNote\ExplorerNote.exe, working in 'C:\Users\WDAGUtilityAccount\AppData\Local\Programs\ExplorerNote\'; the note's folder: renamed |
| 13:46:17.185 | Setup | No error line in the log | passed | 0 error lines |

On the host:

- 13:45:30 Windows Sandbox started with 20261227-134530-WorkingFolder\sandbox.wsb
- 13:45:30 Active window on the host: another program's window
- 13:45:30 Sandbox process started: WindowsSandboxRemoteSession (69964)
- 13:45:31 Sandbox process started: WindowsSandboxServer (76140)
- 13:45:52 asked 'minimized'; Sandbox window found: True; minimized: True; active window on the host: another program's window
- 13:46:17 The inside script finished after 47 seconds
- 13:46:36 The Sandbox closed by itself
