# Explorer Note

`Ctrl + click` to [read the docs](https://jhauga.github.io/explorerNotes/).

Explorer Note puts sticky notes in Windows File Explorer, right in the folders they are about.

## What it does

A note is a small file with a sticky note icon. You add one to the folder you are looking at with a key combination, give it a title, and open it with a double-click. It opens as a small yellow sticky note instead of in an editor: the title in bold on top, then your text.

For example, in a project folder you could press the keys, type `Groceries`, and write a short list. The note shows up near the top of the folder as `#Groceries`, and its text is plain text that any text editor can read.

## Before you start

- Windows 11, version 22H2 or newer.
- About 250 MB of free disk space. The app carries its own copy of the parts of Windows and .NET it needs, so running it needs nothing else installed.
- No administrator rights. Explorer Note installs for your user account only.
- The `ExplorerNote` app folder. If someone gave it to you, go to [Install](#install). If you get this project from GitHub instead, you get its source files, the code the app is made from, and you build the app folder from them first. That needs two more tools, Git and the .NET SDK, and an internet connection; start at [Download](#download).

## Download and Install

### Download

Clone from GitHub:

```bash
git clone https://github.com/jhauga/explorerNotes.git
```

This needs Git, a free tool for copying projects like this one, from [git-scm.com](https://git-scm.com). The command makes a folder named `explorerNotes` with the project's source files in it. They are not the app itself: next, [run the install script](#install-with-the-script), which builds the app and installs it.

### Install with the script

You need what [Build the app folder](#build-the-app-folder) lists, and Smart App Control, a Windows security feature, off: the app is not signed. In a terminal in the `explorerNotes` folder, run:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File install.ps1
```

In Git Bash, MSYS2, Cygwin or WSL, run `sh install.sh` instead. From WSL, the `explorerNotes` folder must be on a Windows drive, such as under `/mnt/c`. Explorer Note has no macOS or Linux version.

The script stops with the reason if this computer cannot take the app. Add `-Quiet` to skip the app's messages. To do the two steps yourself, [build the app folder](#build-the-app-folder), then [install](#install) it.

### Install

1. Open the `ExplorerNote` app folder in File Explorer.
2. Right-click an empty spot in the folder, such as to the right of the file names, and choose **Open in Terminal**.

   If the menu has no **Open in Terminal**, select the address bar at the top of the File Explorer window instead, type `powershell`, and press Enter. Windows PowerShell opens, already in the app folder.
3. Type this and press Enter:

   ```powershell
   .\ExplorerNote.exe --install
   ```

   A message says Explorer Note is installed and running, and names the key combination. Select **OK**. A sticky note icon appears in the notification area, the group of small icons next to the clock. It may be inside the arrow that shows hidden icons.

Explorer Note now starts each time you sign in to Windows. Its files are in `%LOCALAPPDATA%\Programs\ExplorerNote`, and you can delete the folder you installed from once you close the terminal, which is still working in it.

### Build the app folder

You need:

- The project's source files, from [Download](#download).
- The .NET SDK, Microsoft's free kit for building .NET apps, version 11.0.101 exactly: the project refuses to build with any other version. Get it from [dotnet.microsoft.com](https://dotnet.microsoft.com/download).
- An internet connection the first time, to download the packages the app is built with, such as the Windows App SDK.

In a terminal in the `explorerNotes` folder, run:

```powershell
dotnet publish src\ExplorerNote.App\ExplorerNote.App.csproj -c Release -r win-x64 --self-contained true -o artifacts\ExplorerNote
```

The app folder is `artifacts\ExplorerNote`, inside the `explorerNotes` folder. Continue with [Install](#install).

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

   The note is now named `#Groceries`. Your typing replaces the whole name, `#` included, and Explorer Note adds the `#` back a moment after you press Enter. If a note of that name is already there, the new one gets ` (2)` at the end. If you press Esc instead, the note keeps the name `#New Note`.

The `#` at the start sorts notes near the top of the folder, above most other files, when it is sorted by name. File Explorer lists a note you just added at the bottom until you refresh the folder with F5 or open it again.

You can also right-click an empty spot in a folder and choose **New**, then **Explorer Note**. A note added this way is named `New Explorer Note`, without the `#`.

### Write in a note

1. Double-click the note.

   The sticky note opens in front of your other windows, near the mouse pointer, with the title in bold and the cursor ready below it. While it is open, it has its own sticky note button on the taskbar and in Alt+Tab, so you can find it again if it ends up behind another window.

2. Type your text.

   Explorer Note saves a second after you stop typing.

3. Click anywhere outside the note, or press Esc.

   The note saves and closes.

A click outside closes the note only while the note is the active window, the one you are typing in. If you have switched to another window, the note stays open behind it, and clicks elsewhere leave it open. Select its button on the taskbar, or use Alt+Tab, to bring it back to the front.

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
  "startWithWindows": true,
  "detailedLog": false
}
```

- `prefix` is what new note names start with. It can be empty, or up to 16 characters that Windows allows in file names.
- `hotkey` is the key combination. It needs at least one of Ctrl, Alt or Win, plus a letter, a digit or F1 to F24, joined with `+`.
- `startWithWindows` is read when you install. To change it later, change it here and install again.
- `detailedLog` set to `true` makes the log below record every step, not just the main events. Leave it `false` unless you are tracking down a problem. If your settings file has no such line, it counts as `false`.

### The log

Explorer Note keeps a record of what it did, in `%LOCALAPPDATA%\ExplorerNote\explorer-note.log`. It says when Explorer Note started and stopped, what happened each time you pressed the key combination, and any error. It never holds what you wrote in a note, but it does hold the names of your notes and of the folders they are in. It stays small: when it grows past about 1 MB, the older part moves to `explorer-note.old.log`. Uninstalling deletes both.

To have it record every step, for example while you track down a problem, set `detailedLog` to `true` in the [settings](#settings). Set it back to `false` afterward.

## What it does not do

- Only one note is open at a time. Opening a second note saves and closes the first.
- The key combination works only while File Explorer or the desktop is the active window. In every other program, the keys reach that program as usual, including in the Open and Save windows of other programs.
- Notes cannot go in places that are not real folders, such as This PC, search results or a zip folder. A notification says so.
- Notes are not synced or backed up by Explorer Note. A note in a OneDrive folder is synced by OneDrive like any other file.

## If something goes wrong

**The key combination does nothing.** Go through these in order:

1. Select a File Explorer window, or the desktop, so it is the active window, and press the keys again. In any other window the keys go to that program instead, on purpose.
2. Look for the sticky note icon next to the clock, or inside the arrow that shows hidden icons. If it is not there, Explorer Note is not running. Double-click any note to start it.
3. Check your notifications. When a press in File Explorer adds no note, Explorer Note sends a notification that says why, such as "Open a folder first". While Windows' Do Not Disturb is on, notifications do not pop up; they wait in the notification center, which opens when you select the clock. If another program already uses the combination, a notification says so too; choose another `hotkey` in the [settings](#settings).
4. Open the [log](#the-log) and look at its last lines. Each press adds a line with `hotkey pressed` and the window that was active, then a line saying which note it made or why it made none. If a press added no line at all, Explorer Note did not receive the keys.

**A notification says "File Explorer did not answer".** File Explorer was busy, so no note was added. Wait a moment and press the keys again.

**A notification says "Open a folder first."** The window shows a place that cannot hold files, such as This PC. Open a folder on a drive and try again.

**A note says "Not saved" and will not close.** Windows does not allow writing in that folder, or the note is marked read-only. Your text is still in the note. Fix the folder or the file, and the note saves. To close it anyway, select **Copy the text and close**, then paste the text somewhere safe.

**A note says another program changed it.** Both versions are kept: yours in the note, the other one in a note with `(conflict)` in its name, next to it.

## For Developers

### Layout

- `src/ExplorerNote.Core`: note names, files and sorting. No window, hotkey or registry code.
- `src/ExplorerNote.App`: the WinUI 3 app. `Window/` holds the sticky note window, `Hotkey/`, `Tray/`, `Settings/` and `Registration/` the parts a PowerToys module would replace, each behind an interface, and `Shell/` the File Explorer integration.
- `tests/ExplorerNote.Core.Tests`: MSTest unit tests for the Core library.
- `tests/ExplorerNote.App.Tests`: MSTest unit tests for the rules that decide when the app holds the hotkey, and for the thread that calls into File Explorer.
- `tests/WindowChecks`: PowerShell scripts that drive the real app without simulated input, and their latest results.
- `tests/SandboxChecks`: checks with real keys and clicks, run inside Windows Sandbox, and their latest results.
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
powershell -NoProfile -ExecutionPolicy Bypass -File tests\WindowChecks\Run-LogChecks.ps1
```

The window, motion and Explorer checks open windows on the screen for up to a minute each; the `WindowChecks` Sandbox check below runs them inside Windows Sandbox instead. `Run-MotionChecks.ps1` turns Windows' animation setting off and on for a few seconds, in memory only, and restores it. `Run-LogChecks.ps1` opens no window. Only one copy of the app runs per user, so the window, Explorer and log checks ask an installed copy that is running to quit with its own `--quit` and start it again afterward; the Explorer checks also give the note file type back to it, and put `settings.json` back byte for byte. `Run-InstallChecks.ps1` needs the published app folder from [Build the app folder](#build-the-app-folder). It uninstalls an installed copy and does not put it back, so it stops unless it is run with `-ReplaceInstalled`; install again afterward.

### Sandbox checks

The checks that need real key presses, clicks and changes of the active window run inside Windows Sandbox, a throwaway copy of Windows that is erased when it closes, so they never touch your desktop, files or clipboard. Windows Sandbox must be turned on under Windows Features, and no other Sandbox may be open.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tests\SandboxChecks\Start-SandboxCheck.ps1 -Check HotkeyGate
```

`Start-SandboxCheck.ps1` publishes the app to `artifacts\ExplorerNote` as [Build the app folder](#build-the-app-folder) does (`-SkipPublish` reuses the last one), starts a Sandbox with networking and the shared clipboard off, maps the published app and `tests\SandboxChecks\inside` read-only, and runs `inside\<Check>.ps1` there. Most checks have it minimize the Sandbox window while they run. It waits up to `-TimeoutMinutes` (20 by default), then closes the Sandbox. `-Times` sets how often each scenario repeats (10 by default). Each run's raw results, the app's log and any pictures go to `tests\SandboxChecks\results\<time>-<Check>`, which git ignores; the table of the latest run is `tests\SandboxChecks\<check>-result.md`. `Compare-FrontLog.ps1 -Run <run folder>` sets the window the app believed was active beside the one really in front, read every 50 milliseconds, for one run.

| `-Check` | What it covers |
| --- | --- |
| `WindowChecks` | The window, motion, Explorer and log checks above, with the app installed and running in the Sandbox, which each must leave as it found it. It also publishes the debug build, self-contained, to `artifacts\ExplorerNote-debug` |
| `HotkeyGate` | The hotkey: every route back to File Explorer, This PC, a zip folder, a read-only folder, a File Explorer that does not answer, and a soak of 100 presses with a title typed each time |
| `Rename` | Nine ways to end the rename, with a watch for any dialog of File Explorer's |
| `NoteWindow` | A note opening in front, the focus rule for a click outside, a drag that ends outside, the window's icon, and the hotkey with a note open |
| `ReadmeWalk` | This README from Install to a first note, step by step |
| `WorkingFolder` | That the running app keeps no folder of yours in use, after an install and after a double-click |
| `Versions` | The version as the installed program, the Installed apps page, About and the log show it |
| `HidePrefix` | Ways to hide the prefix, and where each sorts |
| `Probe`, `Hotkey`, `Notes`, `FirstInstall`, `RenameProbe` and the `Again` and `Settled` variants | The probe of the Sandbox itself, the reproductions of the faults the hotkey and the rename once had, and File Explorer's own rename timings |

### Command line

| Argument | What it does |
| --- | --- |
| a note's path | Opens the note, in the running copy if there is one |
| none, or `--background` | Runs in the background with the hotkey and the tray icon |
| `--new-note` | Does what the hotkey does, in the File Explorer window used last |
| `--quit` | Ends the running copy |
| `--install`, `--uninstall` | Installs or removes the app for the current user. `--quiet` skips the messages; `--keep-settings` or `--remove-settings` answers uninstall's question ahead |
| `--register`, `--unregister` | Registers or removes the note file type for the program as it is, for development |

Debug builds also take `--motion-check <folder> <note>`, used by `Run-MotionChecks.ps1`, and `--fault timer`, `--fault pipe`, `--fault watcher` or `--fault message`, used by `Run-LogChecks.ps1` to force an error that must reach the log. They keep their log, `explorer-note.log`, beside the program instead of in `%LOCALAPPDATA%\ExplorerNote`, write every detail line to it, and ignore clicks outside a note when `EXPLORERNOTE_CHECKS=1` is set, which the check scripts do.

### Versions

The version is set once, as `Version` in `Directory.Build.props`, for every project. Its form is `1.0.0-alpha.<major>.<minor>.<patch>`, now `1.0.0-alpha.0.0.1`: `1.0.0` is the release being worked toward, and until it is published only the last three numbers move, a [Semantic Versioning](https://semver.org/) pre-release. Each version's changes are in `CHANGELOG.md`.

The program's product version, About and the Installed apps entry show the version exactly. Windows' numeric file version holds four numbers only, so it reads `1.0.0.0`. The commit a build was made from is kept out of the version, and the log's start line names it instead.
