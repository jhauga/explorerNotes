# Sandbox check: RenameProbe

Run on 2026-12-27 11:25 by Start-SandboxCheck.ps1 -Check RenameProbe: 39 of 41 passed, inside Windows Sandbox (test level 1). 

| Time | Area | Check | Result | Detail |
| --- | --- | --- | --- | --- |
| 11:21:37.147 | Sandbox | Who the checks run as | recorded | account WDAGUtilityAccount; member of Administrators: True; integrity level: high, elevated; Windows 10.0.26100.0; PowerShell 5.1.26100.10248 |
| 11:21:38.380 | Sandbox | Smart App Control turned off inside the Sandbox | recorded | before: Smart App Control state: 1; enforced policies: ; latest refusals:  |
| 11:21:42.230 | Setup | The app is installed, so notes have their type | passed |  |
| 11:21:43.004 | Setup | Then asked to quit, so File Explorer renames alone | passed |  |
| 11:22:00.548 | Box | Folder window, try 1 | passed | class Edit, parent CtrlNotifySink, grandparent DirectUIHWND; text '#New Note'; selection 0-9; EM_SETSEL(1, -1) answered: True, selection after: 1-9; typed 'Kept 1': named #Kept 1: True; a dialog: False; files: #Kept 1.xnote |
| 11:22:31.158 | Box | Folder window, try 2 | FAILED | the rename box did not open |
| 11:22:35.377 | Box | Folder window, try 3 | FAILED | class Edit, parent CtrlNotifySink, grandparent DirectUIHWND; text ''; selection 0-0; EM_SETSEL(1, -1) answered: False, selection after: 0-0; typed 'Kept 3': named #Kept 3: False; a dialog: False; files: #New Note.xnote |
| 11:22:37.363 | Taken | File Explorer's own rename onto a taken name, prefix kept by the selection | recorded | a dialog: True (Do you want to rename "#New Note.xnote" to "#Taken (2).xnote"? / There is already a file with the same name in this location. / Yes / No); files after: #New Note.xnote, #Taken.xnote |
| 11:22:38.990 | Taken | File Explorer's own rename onto a taken name, whole name typed with its prefix | recorded | a dialog: True (Do you want to rename "#New Note.xnote" to "#Taken (2).xnote"? / There is already a file with the same name in this location. / Yes / No); files after: #New Note.xnote, #Taken.xnote |
| 11:22:41.395 | Timing | Second rename 0 ms after File Explorer's was seen, try 1 | passed | seen by this script 79 ms after Enter; moved: True; listed as #T0-1 2 s later: False; from Enter: +31 ms renamed #New Note.xnote -> T0-1.xnote / +79 ms box gone / +79 ms renamed T0-1.xnote -> #T0-1.xnote |
| 11:22:44.383 | Timing | Second rename 0 ms after File Explorer's was seen, try 2 | passed | seen by this script 63 ms after Enter; moved: True; listed as #T0-2 2 s later: False; from Enter: +21 ms renamed #New Note.xnote -> T0-2.xnote / +63 ms renamed T0-2.xnote -> #T0-2.xnote / +79 ms box gone |
| 11:22:50.647 | Timing | Second rename 0 ms after File Explorer's was seen, try 3 | passed | seen by this script 3032 ms after Enter; moved: False; listed as #T0-3 2 s later: False; from Enter: +0 ms box gone |
| 11:22:52.913 | Timing | Second rename 0 ms after File Explorer's was seen, try 4 | passed | seen by this script 64 ms after Enter; moved: True; listed as #T0-4 2 s later: False; from Enter: +18 ms renamed #New Note.xnote -> T0-4.xnote / +63 ms box gone / +63 ms renamed T0-4.xnote -> #T0-4.xnote |
| 11:22:59.202 | Timing | Second rename 0 ms after File Explorer's was seen, try 5 | passed | seen by this script 3049 ms after Enter; moved: False; listed as #T0-5 2 s later: False; from Enter: +15 ms box gone |
| 11:23:01.531 | Timing | Second rename 25 ms after File Explorer's was seen, try 1 | passed | seen by this script 63 ms after Enter; moved: True; listed as #T25-1 2 s later: False; from Enter: +52 ms renamed #New Note.xnote -> T25-1.xnote / +95 ms box gone / +97 ms renamed T25-1.xnote -> #T25-1.xnote |
| 11:23:07.792 | Timing | Second rename 25 ms after File Explorer's was seen, try 2 | passed | seen by this script 3038 ms after Enter; moved: False; listed as #T25-2 2 s later: False; from Enter: +15 ms box gone |
| 11:23:10.093 | Timing | Second rename 25 ms after File Explorer's was seen, try 3 | passed | seen by this script 63 ms after Enter; moved: True; listed as #T25-3 2 s later: False; from Enter: +47 ms renamed #New Note.xnote -> T25-3.xnote / +79 ms box gone / +95 ms renamed T25-3.xnote -> #T25-3.xnote |
| 11:23:16.348 | Timing | Second rename 25 ms after File Explorer's was seen, try 4 | passed | seen by this script 3032 ms after Enter; moved: False; listed as #T25-4 2 s later: False; from Enter: +15 ms box gone |
| 11:23:18.679 | Timing | Second rename 25 ms after File Explorer's was seen, try 5 | passed | seen by this script 63 ms after Enter; moved: True; listed as #T25-5 2 s later: False; from Enter: +46 ms renamed #New Note.xnote -> T25-5.xnote / +93 ms renamed T25-5.xnote -> #T25-5.xnote / +93 ms box gone |
| 11:23:25.009 | Timing | Second rename 50 ms after File Explorer's was seen, try 1 | passed | seen by this script 3066 ms after Enter; moved: False; listed as #T50-1 2 s later: False; from Enter: +12 ms box gone |
| 11:23:27.324 | Timing | Second rename 50 ms after File Explorer's was seen, try 2 | passed | seen by this script 63 ms after Enter; moved: True; listed as #T50-2 2 s later: False; from Enter: +47 ms renamed #New Note.xnote -> T50-2.xnote / +94 ms box gone / +126 ms renamed T50-2.xnote -> #T50-2.xnote |
| 11:23:33.621 | Timing | Second rename 50 ms after File Explorer's was seen, try 3 | passed | seen by this script 3057 ms after Enter; moved: False; listed as #T50-3 2 s later: False; from Enter: +10 ms box gone |
| 11:23:36.017 | Timing | Second rename 50 ms after File Explorer's was seen, try 4 | passed | seen by this script 127 ms after Enter; moved: True; listed as #T50-4 2 s later: False; from Enter: +63 ms renamed #New Note.xnote -> T50-4.xnote / +95 ms box gone / +190 ms renamed T50-4.xnote -> #T50-4.xnote |
| 11:23:42.299 | Timing | Second rename 50 ms after File Explorer's was seen, try 5 | passed | seen by this script 3031 ms after Enter; moved: False; listed as #T50-5 2 s later: False; from Enter: +15 ms box gone |
| 11:23:44.736 | Timing | Second rename 100 ms after File Explorer's was seen, try 1 | passed | seen by this script 63 ms after Enter; moved: True; listed as #T100-1 2 s later: False; from Enter: +47 ms renamed #New Note.xnote -> T100-1.xnote / +78 ms box gone / +174 ms renamed T100-1.xnote -> #T100-1.xnote |
| 11:23:51.127 | Timing | Second rename 100 ms after File Explorer's was seen, try 2 | passed | seen by this script 3065 ms after Enter; moved: False; listed as #T100-2 2 s later: False; from Enter: +15 ms box gone |
| 11:23:53.485 | Timing | Second rename 100 ms after File Explorer's was seen, try 3 | passed | seen by this script 62 ms after Enter; moved: True; listed as #T100-3 2 s later: False; from Enter: +47 ms renamed #New Note.xnote -> T100-3.xnote / +110 ms box gone / +172 ms renamed T100-3.xnote -> #T100-3.xnote |
| 11:23:59.866 | Timing | Second rename 100 ms after File Explorer's was seen, try 4 | passed | seen by this script 3042 ms after Enter; moved: False; listed as #T100-4 2 s later: False; from Enter: +6 ms box gone |
| 11:24:02.307 | Timing | Second rename 100 ms after File Explorer's was seen, try 5 | passed | seen by this script 64 ms after Enter; moved: True; listed as #T100-5 2 s later: False; from Enter: +31 ms renamed #New Note.xnote -> T100-5.xnote / +65 ms box gone / +174 ms renamed T100-5.xnote -> #T100-5.xnote |
| 11:24:08.770 | Timing | Second rename 200 ms after File Explorer's was seen, try 1 | passed | seen by this script 3024 ms after Enter; moved: False; listed as #T200-1 2 s later: False; from Enter: +16 ms box gone |
| 11:24:11.247 | Timing | Second rename 200 ms after File Explorer's was seen, try 2 | passed | seen by this script 63 ms after Enter; moved: True; listed as #T200-2 2 s later: False; from Enter: +19 ms renamed #New Note.xnote -> T200-2.xnote / +63 ms box gone / +271 ms renamed T200-2.xnote -> #T200-2.xnote |
| 11:24:17.724 | Timing | Second rename 200 ms after File Explorer's was seen, try 3 | passed | seen by this script 3055 ms after Enter; moved: False; listed as #T200-3 2 s later: False; from Enter: +4 ms box gone |
| 11:24:20.220 | Timing | Second rename 200 ms after File Explorer's was seen, try 4 | passed | seen by this script 64 ms after Enter; moved: True; listed as #T200-4 2 s later: False; from Enter: +27 ms renamed #New Note.xnote -> T200-4.xnote / +63 ms box gone / +270 ms renamed T200-4.xnote -> #T200-4.xnote |
| 11:24:26.736 | Timing | Second rename 200 ms after File Explorer's was seen, try 5 | passed | seen by this script 3040 ms after Enter; moved: False; listed as #T200-5 2 s later: False; from Enter: +15 ms box gone |
| 11:24:29.469 | Timing | Second rename 400 ms after File Explorer's was seen, try 1 | passed | seen by this script 62 ms after Enter; moved: True; listed as #T400-1 2 s later: False; from Enter: +46 ms renamed #New Note.xnote -> T400-1.xnote / +94 ms box gone / +477 ms renamed T400-1.xnote -> #T400-1.xnote |
| 11:24:36.157 | Timing | Second rename 400 ms after File Explorer's was seen, try 2 | passed | seen by this script 3032 ms after Enter; moved: False; listed as #T400-2 2 s later: False; from Enter: +16 ms box gone |
| 11:24:38.900 | Timing | Second rename 400 ms after File Explorer's was seen, try 3 | passed | seen by this script 123 ms after Enter; moved: True; listed as #T400-3 2 s later: False; from Enter: +62 ms renamed #New Note.xnote -> T400-3.xnote / +107 ms box gone / +537 ms renamed T400-3.xnote -> #T400-3.xnote |
| 11:24:45.528 | Timing | Second rename 400 ms after File Explorer's was seen, try 4 | passed | seen by this script 3020 ms after Enter; moved: False; listed as #T400-4 2 s later: False; from Enter: +17 ms box gone |
| 11:24:48.273 | Timing | Second rename 400 ms after File Explorer's was seen, try 5 | passed | seen by this script 62 ms after Enter; moved: True; listed as #T400-5 2 s later: False; from Enter: +33 ms renamed #New Note.xnote -> T400-5.xnote / +77 ms box gone / +476 ms renamed T400-5.xnote -> #T400-5.xnote |
| 11:24:55.353 | Timing | Second rename 800 ms after File Explorer's was seen, try 1 | passed | seen by this script 3059 ms after Enter; moved: False; listed as #T800-1 2 s later: False; from Enter: +16 ms box gone |
| 11:24:58.450 | Timing | Second rename 800 ms after File Explorer's was seen, try 2 | passed | seen by this script 63 ms after Enter; moved: True; listed as #T800-2 2 s later: False; from Enter: +47 ms renamed #New Note.xnote -> T800-2.xnote / +79 ms box gone / +879 ms renamed T800-2.xnote -> #T800-2.xnote |
| 11:25:05.569 | Timing | Second rename 800 ms after File Explorer's was seen, try 3 | passed | seen by this script 3048 ms after Enter; moved: False; listed as #T800-3 2 s later: False; from Enter: +15 ms box gone |
| 11:25:08.652 | Timing | Second rename 800 ms after File Explorer's was seen, try 4 | passed | seen by this script 64 ms after Enter; moved: True; listed as #T800-4 2 s later: False; from Enter: +48 ms renamed #New Note.xnote -> T800-4.xnote / +79 ms box gone / +879 ms renamed T800-4.xnote -> #T800-4.xnote |
| 11:25:15.769 | Timing | Second rename 800 ms after File Explorer's was seen, try 5 | passed | seen by this script 3068 ms after Enter; moved: False; listed as #T800-5 2 s later: False; from Enter: +15 ms box gone |
| 11:25:15.785 | Timing | Summary | recorded | 0 ms: the message in 0 of 5; 25 ms: the message in 0 of 5; 50 ms: the message in 0 of 5; 100 ms: the message in 0 of 5; 200 ms: the message in 0 of 5; 400 ms: the message in 0 of 5; 800 ms: the message in 0 of 5 |
| 11:25:21.611 | Box | The desktop | passed | class Edit, parent SysListView32, grandparent SHELLDLL_DefView; text '#New Note'; selection 0-9 |

On the host:

- 11:21:18 Windows Sandbox started with 20261227-112118-RenameProbe\sandbox.wsb
- 11:21:18 Active window on the host: a window of the Sandbox
- 11:21:18 Sandbox process started: WindowsSandboxRemoteSession (43088)
- 11:21:18 Active window on the host: another program's window
- 11:21:18 Sandbox process started: WindowsSandboxServer (61912)
- 11:21:43 asked 'minimized'; Sandbox window found: True; minimized: True; active window on the host: another program's window
- 11:25:21 The inside script finished after 244 seconds
- 11:25:41 The Sandbox closed by itself
