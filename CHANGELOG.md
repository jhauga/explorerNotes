# Changelog

All notable changes to Explorer Note are recorded here. Versions follow [Semantic Versioning](https://semver.org/). Until the first release, versions take the form `1.0.0-alpha.<major>.<minor>.<patch>` and only the last three numbers move.

## [1.0.0-alpha.0.0.1] - 2026-12-31

### Added

- `install.ps1`, which builds Explorer Note from its source and installs it in one step. It first stops with the reason on a computer that cannot take it: not Windows 11 22H2 or newer, Smart App Control on, or the pinned .NET SDK missing.
- `install.sh`, which runs that script from Git Bash, MSYS2, Cygwin or WSL, and says on macOS and Linux that there is no version for them.

## [1.0.0-alpha.0.0.0] - 2026-12-27

### Added

- A note file type, `.xnote`, registered for the current user: a plain UTF-8 text file with a sticky note icon and its extension hidden, shown in File Explorer's preview pane by Windows' own text previewer.
- Ctrl+Shift+Alt+N, while File Explorer or the desktop is the active window, adds a note named `#New Note` to the folder in the active tab and opens its name for a title. The `#` comes back after the title is typed, and a name already taken gets ` (2)`. In every other program the keys reach that program.
- **New > Explorer Note** in File Explorer's right-click menu.
- A sticky note window, opened by double-clicking a note: the title in bold, then the text. It opens in front of other windows, near the mouse pointer, saves a second after typing stops, and closes on Esc or on a click outside while it is the active window. It moves by its edge, resizes by its corner, never maximizes, and lifts and tilts while dragged unless Windows' animation effects are off. It has its own taskbar button with the sticky note icon.
- One note open at a time: opening another saves and closes the first.
- Saving that never loses text: every save goes through a temporary file, no other file is ever overwritten, and a note renamed, changed or deleted by another program while it is open keeps the text typed in it. When both changed it, the other version is kept beside it in a note with `(conflict)` in its name.
- A notification when a press cannot add a note, such as in This PC, a zip folder or a read-only folder, or when File Explorer does not answer.
- Settings in `%LOCALAPPDATA%\ExplorerNote\settings.json`: the prefix, the key combination, starting with Windows, and a detailed log, read again whenever the file changes.
- A notification area icon with **New note here**, **Open settings file**, **About** and **Quit**.
- A log of what the app did, in `%LOCALAPPDATA%\ExplorerNote\explorer-note.log`. It never holds a note's text.
- Installing and uninstalling for the current user, with no administrator rights: `--install`, `--uninstall`, and an entry in Installed apps. Uninstalling leaves every note where it is, as plain text.
- Command-line options: a note's path, `--background`, `--new-note` and `--quit`.
