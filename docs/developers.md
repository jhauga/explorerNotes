# For developers

Explorer Note is a WinUI 3 app in C#, built to become a PowerToys module later: its build settings are copied from PowerToys, and each part a module would replace sits behind an interface.

## Layout

| Folder | What it holds |
| --- | --- |
| `src/ExplorerNote.Core` | Note names, files and sorting. No window, hotkey or registry code |
| `src/ExplorerNote.App` | The app: the sticky note window, the hotkey, the tray icon, the settings, the installer and the File Explorer integration |
| `tests/ExplorerNote.Core.Tests` | Unit tests for the Core library |
| `tests/ExplorerNote.App.Tests` | Unit tests for the rules that decide when the app holds the hotkey, and for the thread that calls into File Explorer |
| `tests/WindowChecks` | PowerShell scripts that drive the real app without simulated input, and their latest results |
| `tests/SandboxChecks` | Checks with real keys and clicks, run inside Windows Sandbox, and their latest results |
| `experiments` | The measurements behind the design, each with its result |

## Build and test

The .NET SDK is pinned in `global.json` to 11.0.101, as in PowerToys. In the repository's folder:

```powershell
dotnet build ExplorerNote.slnx
dotnet test --solution ExplorerNote.slnx
```

The window and Sandbox checks open windows, and some of them replace an installed copy of the app. Read [Build and test](https://github.com/jhauga/explorerNotes#build-and-test) and [Sandbox checks](https://github.com/jhauga/explorerNotes#sandbox-checks) in the README before running them.

## Command line

| Argument | What it does |
| --- | --- |
| a note's path | Opens the note, in the running copy if there is one |
| none, or `--background` | Runs in the background with the hotkey and the tray icon |
| `--new-note` | Does what the hotkey does, in the File Explorer window used last |
| `--quit` | Ends the running copy |
| `--install`, `--uninstall` | Installs or removes the app for the current user. `--quiet` skips the messages; `--keep-settings` or `--remove-settings` answers uninstall's question ahead |
| `--register`, `--unregister` | Registers or removes the note file type for the program as it is, for development |

## Versions

Until the first release, versions take the form `1.0.0-alpha.<major>.<minor>.<patch>` and only the last three numbers move. Each version's changes are in the [changelog](https://github.com/jhauga/explorerNotes/blob/main/CHANGELOG.md), and what is planned is in the [roadmap](https://github.com/jhauga/explorerNotes/blob/main/TODO.md).
