# Explorer Note

Explorer Note puts sticky notes in Windows File Explorer, right in the folders they are about.

## What it does

A note is a small file with a sticky note icon. You add one to the folder you are looking at with a key combination, give it a title, and open it with a double-click. It opens as a small yellow sticky note instead of in an editor: the title in bold on top, then your text.

For example, in a project folder you could press the keys, type `Groceries`, and write a short list. The note shows up near the top of the folder as `#Groceries`, and its text is plain text that any text editor can read.

## Before you start

- Windows 11, version 22H2 or newer.
- About 250 MB of free disk space. The app carries its own copy of the parts of Windows and .NET it needs, so nothing else has to be installed.
- No administrator rights. Explorer Note installs for your user account only.
- The `ExplorerNote` app folder. If someone gave it to you, go to [Install](#install). If you have this project's files instead, see [Build the app folder](#build-the-app-folder) first.

## Download and Install

### Download

Clone from GitHub:

```bash
git clone https://github.com/jhauga/explorerNotes.git
```

### Install

1. Open the `ExplorerNote` app folder in File Explorer.
2. Right-click an empty spot in the folder and choose **Open in Terminal**.
3. Type this and press Enter:

   ```powershell
   .\ExplorerNote.exe --install
   ```

   A message says Explorer Note is installed and running. A sticky note icon appears in the notification area, the group of small icons next to the clock. It may be inside the arrow that shows hidden icons.

Explorer Note now starts each time you sign in to Windows. Its files are in `%LOCALAPPDATA%\Programs\ExplorerNote`, and you can delete the folder you installed from.

### Build the app folder

You need the .NET SDK, version 11.0.101, and this project's files. In a terminal in the project's folder, run:

```powershell
dotnet publish src\ExplorerNote.App\ExplorerNote.App.csproj -c Release -r win-x64 --self-contained true -o artifacts\ExplorerNote
```

The app folder is `artifacts\ExplorerNote`. Continue with [Install](#install).

### Uninstall

1. Open **Settings**, then **Apps**, then **Installed apps**.
2. Find **Explorer Note**, select the three dots next to it, and choose **Uninstall**.
3. Choose whether to keep your settings, in case you install it again.

   A message confirms it is removed and names the program's folder.

4. Delete that folder: `%LOCALAPPDATA%\Programs\ExplorerNote`. Explorer Note cannot delete it itself, because it runs from there while uninstalling.

Your notes stay where they are. Afterward they show their file extension, `.xnote`, and a plain icon. To read one, right-click it, choose **Open with**, then **Notepad**.

You can also uninstall from a terminal in the program's folder with `.\ExplorerNote.exe --uninstall`.

## Use it

### Add a note

1. Open any folder in File Explorer.
2. Press **Ctrl+Shift+Alt+N**.

   A note named `#New Note` appears, with its name selected.

3. Type a title, such as `Groceries`, and press Enter.

   The note is now named `#Groceries`. The `#` at the start sorts notes near the top of the folder, above most other files, when it is sorted by name. If you press Esc instead, the note keeps the name `#New Note`.

You can also right-click an empty spot in a folder and choose **New**, then **Explorer Note**. A note added this way is named `New Explorer Note`, without the `#`.

### Write in a note

1. Double-click the note.

   The sticky note opens near the mouse pointer, with the title in bold and the cursor ready below it.

2. Type your text.

   Explorer Note saves a second after you stop typing.

3. Click anywhere outside the note, or press Esc.

   The note saves and closes.

Other things you can do in an open note:

- Change the title at the top. The file is renamed when you move to the text or close the note.
- Move the note by dragging its edge, around the text. Resize it with the corner at the bottom right.
- Press Ctrl+S to save at once.
- Press Up on the first line of the text to go back to the title, and Enter in the title to go to the text.

### The notification area icon

Select the sticky note icon next to the clock for a menu:

- **New note here** adds a note in the File Explorer window you used last.
- **Open settings file** opens the settings in a text editor.
- **About** shows the version and the key combination.
- **Quit** closes Explorer Note until you sign in again or open a note.

### Settings

The settings are in a small text file, `%LOCALAPPDATA%\ExplorerNote\settings.json`. Open it from the icon's menu, change a value, and save. Explorer Note uses the change right away.

```json
{
  "prefix": "#",
  "hotkey": "Ctrl+Shift+Alt+N",
  "startWithWindows": true
}
```

- `prefix` is what new note names start with. It can be empty, or up to 16 characters that Windows allows in file names.
- `hotkey` is the key combination. It needs at least one of Ctrl, Alt or Win, plus a letter, a digit or F1 to F24, joined with `+`.
- `startWithWindows` is read when you install. To change it later, change it here and install again.

## What it does not do

- Only one note is open at a time. Opening a second note saves and closes the first.
- The key combination works only while File Explorer or the desktop is the active window. In every other program, the keys reach that program as usual, including in the Open and Save windows of other programs.
- Notes cannot go in places that are not real folders, such as This PC, search results or a zip folder. A notification says so.
- Notes are not synced or backed up by Explorer Note. A note in a OneDrive folder is synced by OneDrive like any other file.

## If something goes wrong

**The key combination does nothing.** Explorer Note may not be running. Double-click any note to start it, or look for its icon next to the clock. If another program already uses the combination, a notification says so; choose another `hotkey` in the settings.

**A notification says "Open a folder first."** The window shows a place that cannot hold files, such as This PC. Open a folder on a drive and try again.

**A note says "Not saved" and will not close.** Windows does not allow writing in that folder, or the note is marked read-only. Your text is still in the note. Fix the folder or the file, and the note saves. To close it anyway, select **Copy the text and close**, then paste the text somewhere safe.

**A note says another program changed it.** Both versions are kept: yours in the note, the other one in a note with `(conflict)` in its name, next to it.

## For Developers

The design, the decisions behind it and the record of every check are in `PLAN.md`.

### Layout

- `src/ExplorerNote.Core`: note names, files and sorting. No window, hotkey or registry code.
- `src/ExplorerNote.App`: the WinUI 3 app. `Window/` holds the sticky note window, `Hotkey/`, `Tray/`, `Settings/` and `Registration/` the parts a PowerToys module would replace, each behind an interface, and `Shell/` the File Explorer integration.
- `tests/ExplorerNote.Core.Tests`: MSTest unit tests for the Core library.
- `tests/WindowChecks`: PowerShell scripts that drive the real app without simulated input, and their latest results.
- `assets`: `note.ico` and `Make-Icon.ps1`, which draws it.

### Build and test

The SDK is pinned in `global.json` to 11.0.101, as in PowerToys.

```powershell
dotnet build ExplorerNote.slnx
dotnet test --solution ExplorerNote.slnx
powershell -NoProfile -ExecutionPolicy Bypass -File tests\WindowChecks\Run-WindowChecks.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File tests\WindowChecks\Run-MotionChecks.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File tests\WindowChecks\Run-ExplorerChecks.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File tests\WindowChecks\Run-InstallChecks.ps1
```

The window, motion and Explorer checks open windows on the screen for up to a minute each. `Run-MotionChecks.ps1` turns Windows' animation setting off and on for a few seconds, in memory only, and restores it. `Run-InstallChecks.ps1` needs the published app folder from [Build the app folder](#build-the-app-folder).

### Command line

| Argument | What it does |
| --- | --- |
| a note's path | Opens the note, in the running copy if there is one |
| none, or `--background` | Runs in the background with the hotkey and the tray icon |
| `--new-note` | Does what the hotkey does, in the File Explorer window used last |
| `--quit` | Ends the running copy |
| `--install`, `--uninstall` | Installs or removes the app for the current user. `--quiet` skips the messages; `--keep-settings` or `--remove-settings` answers uninstall's question ahead |
| `--register`, `--unregister` | Registers or removes the note file type for the program as it is, for development |

Debug builds also take `--motion-check <folder> <note>`, used by `Run-MotionChecks.ps1`, write `debug.log` and `crash.log` beside the program, and ignore clicks outside a note when `EXPLORERNOTE_CHECKS=1` is set, which the check scripts do.
