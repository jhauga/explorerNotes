# Log checks

Run on 2026-12-27 14:10 by Run-LogChecks.ps1: 8 of 8 passed, with the debug build, inside Windows Sandbox with the app installed and running there. No window was opened and no keystrokes or mouse input were simulated.

| Check | Result | Detail |
| --- | --- | --- |
| A start line with the version | passed | 2026-12-27 14:10:38.730   2960 info   start: Explorer Note 1.0.0-alpha.0.0.0, commit fa368c5826207cd25fdb66bf7827b285934f6be8, <repository>\src\ExplorerNote.App\bin\Debug\net11.0-windows10.0.26100.0\win-x64\ExplorerNote.exe, arguments '--background' |
| A stop line with the version, written before the app ends | passed | exit code 0; 2026-12-27 14:10:39.090   2960 info   stop: Explorer Note 1.0.0-alpha.0.0.0 |
| An error in a timer is logged with its stack, and the app carries on | passed | logged: True; stack: True; still running a second later: True; quit cleanly: True; 2026-12-27 14:10:40.036   6024 ERROR  error in the fault check timer, the app carries on: System.InvalidOperationException: Forced error in a timer. |
| An error in a pipe is logged with its stack, and the app carries on | passed | logged: True; stack: True; still running a second later: True; quit cleanly: True; 2026-12-27 14:10:42.450   3728 ERROR  error in a pipe command, the app carries on: System.InvalidOperationException: Forced error in a pipe command. |
| An error in a watcher is logged with its stack, and the app carries on | passed | logged: True; stack: True; still running a second later: True; quit cleanly: True; 2026-12-27 14:10:44.917   5544 ERROR  error in the fault check watcher, the app carries on: System.InvalidOperationException: Forced error in a file watcher. |
| An error in a message is logged with its stack, and the app carries on | passed | logged: True; stack: True; still running a second later: True; quit cleanly: True; 2026-12-27 14:10:47.392   2896 ERROR  error in a message of the hidden window, the app carries on: System.InvalidOperationException: Forced error in a window message. |
| The installed copy runs again, if it ran before | passed | it ran before: True |
| No crash report was made for Windows to send | passed | 0 new |
