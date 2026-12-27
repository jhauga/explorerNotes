# Sandbox check: Versions

Run on 2026-12-27 13:47 by Start-SandboxCheck.ps1 -Check Versions: 7 of 7 passed, inside Windows Sandbox (test level 1). 

| Time | Area | Check | Result | Detail |
| --- | --- | --- | --- | --- |
| 13:47:10.531 | Sandbox | Who the checks run as | recorded | account WDAGUtilityAccount; member of Administrators: True; integrity level: high, elevated; Windows 10.0.26100.0; PowerShell 5.1.26100.10248 |
| 13:47:11.682 | Sandbox | Smart App Control turned off inside the Sandbox | recorded | before: Smart App Control state: 1; enforced policies: ; latest refusals:  |
| 13:47:15.729 | Setup | Installed with --install --quiet, and running | passed |  |
| 13:47:24.032 | Version | The installed program's product version | passed | product version '1.0.0-alpha.0.0.0'; file version '1.0.0.0'; the numeric file version Windows keeps: 1.0.0.0 |
| 13:47:24.048 | Version | The Installed apps entry | passed | DisplayName 'Explorer Note', DisplayVersion '1.0.0-alpha.0.0.0' |
| 13:47:26.591 | Version | The Settings app's Installed apps page | passed | shows '1.0.0-alpha.0.0.0' with: Explorer Note / 1.0.0-alpha.0.0.0 / 12/27/2026 / More options |
| 13:47:27.042 | Version | About, from the tray menu | passed | event 0x7B: posted True, a menu True; menu: About chosen with the arrow keys; menu items: ; all elements: ; About says: OK / Explorer Note 1.0.0-alpha.0.0.0  Sticky notes in File Explorer. In a folder, press Ctrl+Shift+Alt+N to add a note, then type its title. |
| 13:47:27.067 | Version | The log's start line: the version, and the commit on its own | passed | 13:47:16.060 info   start: Explorer Note 1.0.0-alpha.0.0.0, commit fa368c5826207cd25fdb66bf7827b285934f6be8, C:\Users\WDAGUtilityAccount\AppData\Local\Programs\ExplorerNote\ExplorerNote.exe, arguments '--background' |
| 13:47:27.083 | Setup | No error line in the log | passed | 0 error lines |

On the host:

- 13:46:51 Windows Sandbox started with 20261227-134651-Versions\sandbox.wsb
- 13:46:51 Active window on the host: another program's window
- 13:46:51 Sandbox process started: WindowsSandboxRemoteSession (57896)
- 13:46:52 Sandbox process started: WindowsSandboxServer (51724)
- 13:47:16 asked 'minimized'; Sandbox window found: True; minimized: True; active window on the host: another program's window
- 13:47:27 The inside script finished after 36 seconds
- 13:47:46 The Sandbox closed by itself
