# Explorer Note: Plan

Written 2026-12-26. The owner answered the ten questions in section 2 the same day and chose the recommended option everywhere, and approved this file as a whole on 2026-12-26. Where this file and the prompt that produced it disagree about design, this file wins.

## 1. Summary

Explorer Note puts sticky notes in Windows File Explorer.

A note is a small text file with its own icon and a hidden extension. It looks like a sticky note in a folder, not like a document. You use it like this:

1. In File Explorer, press Ctrl+Shift+Alt+N.
2. A new note appears in the folder you are looking at. Its name is already selected, so you type a title and press Enter.
3. Double-click the note. A small sticky note window opens, showing the title in bold on the first line, then an empty line, then the cursor. Type whatever you want.
4. Click anywhere outside the note while it is the active window, or press Esc. The note saves and closes.

The note's title is its file name. The note's text is the file's content, saved as plain text, so any text editor can read it even if Explorer Note is gone.

The first product is a standalone Windows app that installs for one user and asks for no administrator rights. It is built so that it can later become a module of Microsoft PowerToys, a free Microsoft toolkit of Windows utilities.

Terms used in this file, each defined once:

- **Explorer**: Windows File Explorer, the program that shows folders and files.
- **Extension**: the part of a file name after the last dot, such as `.txt`. Windows uses it to pick the file's icon and the program that opens it.
- **Registry**: the Windows settings database. Programs register file types there. `HKEY_CURRENT_USER` (short: HKCU) is the part that belongs to the signed-in user and needs no administrator rights.
- **ProgID**: the registry name Windows gives a file type, such as `ExplorerNote.Note`. The extension points at the ProgID, and the ProgID holds the icon, the display name and the program to open the file with.
- **Preview pane**: the panel on the right side of Explorer that shows a file's content without opening it.
- **Toolkit**: the set of building blocks used to draw windows and controls. The two candidates here are WPF and WinUI 3, both from Microsoft, both used from the C# programming language.
- **PowerToys module**: one utility inside PowerToys, with its own on/off switch and settings page.

## 2. Decisions for the Owner

Each row is one question. The recommended option is listed first. The owner answered on 2026-12-26 and chose option (a), the recommended one, in every row. The Choice column records it.

| # | Question | Options (recommended first) | Why | Choice |
| --- | --- | --- | --- | --- |
| 1 | Windows and PowerToys versions. Found: Windows 11 Pro 26H2, build 26300.10251. PowerToys 0.102.3001.0, per user. Should the app also work on other Windows versions? | (a) Windows 11 only, version 22H2 or later, because Explorer tabs arrived in 22H2 and the hotkey logic depends on them. (b) Also Windows 10, build 19041 or later, which is PowerToys' own minimum. | Windows 10 has no Explorer tabs and a different context menu. Supporting it is extra testing on a machine we do not have. PowerToys still supports it, so option (b) matters only when the module is submitted. | a |
| 2 | Standalone or fork. The folder is not a git repository, so it is standalone. Confirm, and confirm `git init` on branch `main` at the start of Phase 1. | (a) Yes, standalone, `git init` in Phase 1. (b) Something else. | A fork of PowerToys would carry its whole build. The PowerToys guide itself says to build the module in its own project first. | a |
| 3 | Note look. See section 5.4 for the full recommendation: pale yellow paper, 280 by 280 pixels, Segoe UI Variable text, soft shadow, 4 pixel corners. | (a) The recommended look. (b) Pale blue paper instead of yellow, which follows this repository's own color guide for web pages. (c) Describe a different look. | A sticky note is yellow in most people's minds, and Windows' own Sticky Notes app defaults to yellow. The repository's color guide forbids yellow backgrounds, but it applies to HTML and CSS files, not to this app. The owner decides which matters more. | a |
| 4 | One note open at a time? Clicking outside a note saves and closes it. To open a second note you click in Explorer, which is a click outside the first. So a second note always closes the first unless an exception is made. | (a) One at a time. Simple and predictable. (b) Clicks inside any Explorer window do not count as outside, so several notes can be open. Clicking anything else closes them all. | Option (b) is more flexible but makes the rule harder to explain, and a user who wants to see two notes can open the file in Notepad as well. | a |
| 5 | Notes and git in other projects. A note dropped in a code folder would show up as an untracked file in git. | (a) Add one line, `*.xnote`, to the global excludes file at `%USERPROFILE%\.gitignore_global`. Every repository on this machine then ignores notes. (b) Nothing. The owner adds a rule per project when needed. (c) A per-project rule, written by hand each time. | The global file already holds personal rules like `task.bat`, so one more fits. It is edited only on a yes, and nothing else in it changes. | a |
| 6 | Installing tools. The .NET SDK is missing and Visual Studio lacks two components. Section 10 lists them. | (a) The agent installs them with `winget` and the Visual Studio Installer, asking before each one. Both installers ask Windows for administrator rights, which is normal for developer tools. (b) The owner installs them. | Installing takes a while and needs the admin prompt accepted. Either way the exact names and versions are in section 10. | a |
| 7 | Extension name. `.xnote` is not registered on this machine. On the web it belongs to the preference file of XNote, a note add-on for the Thunderbird email program. That file lives inside Thunderbird's profile folder and is not a document people keep in their own folders. Sources: file-extensions.org, file-extension.info, both general file extension databases. | (a) Keep `.xnote`. The clash is with a hidden settings file, and file types are registered per user, so nothing on this machine is affected. (b) `.enote` for Explorer Note. A web search found no use of it. (c) `.xplnote`. A web search found no use of it either. | Per-user registration cannot break another program's files, and the name is one constant in the code, so changing it later is cheap. | a |
| 8 | Right-click menu entry. Explorer's `New` submenu can gain an `Explorer Note` entry. Windows then creates the file and starts the rename itself, with no hotkey. | (a) Include it as an extra beside the hotkey. It costs one registry key and gives a mouse-only way in. (b) Hotkey only. | PowerToys ships a module called New+ that adds template files to the same menu. The entry here is plain Windows behavior, not New+, and does not conflict with it. | a |
| 9 | Start with Windows and the tray icon. The hotkey needs a process that is already running. | (a) Start with Windows through one registry value under HKCU, show a small icon in the notification area with `Open settings file` and `Quit`. (b) Start by hand only. Double-clicking a note still works, since Windows starts the app for the file. The hotkey works only after the app has been started once. | Without autostart the hotkey silently does nothing after a reboot, which looks like a bug. | a |
| 10 | Default hotkey. Ctrl+Shift+Alt+N is free on this machine: no PowerToys module uses it, and Explorer's own new folder key is Ctrl+Shift+N. The agent knows of no Windows shortcut using it, but has not checked Microsoft's full published list; Phase 5 does. | (a) Ctrl+Shift+Alt+N. (b) Another combination, configurable anyway. | Four-key chords are rarely taken. The setting makes it changeable later. | a |

Defaults that need no question (the owner can overrule any of them):

- When focus leaves the note without a click, for example Alt+Tab or another program popping up, the note stays open. Its text is already saved.
- A note opens centered on the mouse pointer, pushed inward until it is fully on that monitor.
- The prefix is `#` with no space after it. The setting may hold any characters Windows allows in file names, or be empty.
- A new note is named `New Note` until a title is typed. Pressing Enter without typing keeps that name.
- Autosave runs one second after typing stops.
- Settings live in a JSON file. There is no settings window in the first version; the tray menu opens the file in the default editor.

## 3. Recommended Technology

### What was compared

| | C# with WPF | C# with WinUI 3 | C++ with Win32 |
| --- | --- | --- | --- |
| What it is | Microsoft's desktop toolkit from 2006, still maintained, used from C# | Microsoft's current Windows desktop toolkit, shipped in the Windows App SDK, used from C# | The lowest-level Windows programming interface, no toolkit |
| See-through window with a tilting paper | One switch (`AllowsTransparency`) makes a window see-through. It has a history of slower drawing for such windows. Must be measured | See-through needs extra work: a transparent backdrop (the WinUIEx helper library offers one) or drawing through the Windows composition layer. Animations run on the compositor, off the main thread, which is good for smoothness. Must be measured | Full control, every pixel by hand. Most work by far |
| Fit with PowerToys today | PowerToys still ships WPF helper libraries, and some older module windows were WPF. Its new module guide says module windows should use WinUI 3, not WPF | Matches. The two C# modules checked, Color Picker and Advanced Paste, are WinUI 3. Settings pages are WinUI 3. .NET version: PowerToys builds with the .NET 11 SDK 11.0.101 and targets `net11.0-windows10.0.26100.0` with Windows App SDK 2.7.2 | The module interface DLL that PowerToys loads is C++ regardless. New+ is pure C++ |
| Tools on this machine | Needs the .NET SDK and the Visual Studio .NET desktop workload | Needs the same plus the Windows App SDK C# component. The Windows App Runtime 2.x is already installed on this machine, and the app can also carry its own copy | Visual Studio's C++ workload is already installed |
| Per-monitor scaling | Supported, with some manual work | Supported natively | By hand |
| Risk | Low build risk, medium animation risk | Medium build risk, medium animation risk | Low animation risk, high effort |

### Recommendation

**C# with WinUI 3** for the app, with the note logic in a plain C# library that uses no toolkit at all.

Reasons, in order:

1. It is what PowerToys modules use today, so the window can move into PowerToys with the least rewriting.
2. Its animations run on the compositor thread, which is the better starting point for a smooth lift and tilt.
3. The target framework, SDK and Windows App SDK versions can be copied from PowerToys today, so the code builds in both places.

Confirmed in Phase 1 (section 11, experiment E): WinUI 3 drew the borderless, see-through window with its tilting paper and soft shadow at 60.0 frames per second, with no slow frame, and the margin showed exactly what was behind it. The WPF fallback measured 59.7 frames per second with two slow frames. The recommendation stands and the WPF fallback is not needed.

What would still change it: a later phase finding that something the window needs, such as the click-outside detection or the drag, cannot be done in WinUI 3. Then the note window alone would be built in WPF, which PowerToys still ships, and the rest of the app would stay as planned.

The see-through window is made the same way PowerToys' own shared `TransparentWindow` class makes its overlays: no frame, no Windows 11 border or corner rounding, a tool window so it stays out of the taskbar, and the `TransparentTintBackdrop` from the WinUIEx helper library, which PowerToys pins at version 2.9.3.

### Versions to target

Taken from the PowerToys repository on 2026-12-26:

| Setting | Value | Source |
| --- | --- | --- |
| .NET SDK | 11.0.101, roll forward disabled. This repository's `global.json` copies that and adds one setting PowerToys does not have: `"test": { "runner": "Microsoft.Testing.Platform" }`, which the .NET 11 SDK requires before `dotnet test` runs MSTest's own runner | `global.json` in the repository root |
| Target framework | `net11.0-windows10.0.26100.0` | `src/Common.Dotnet.props` |
| Windows SDK package | 10.0.26100.87 | `src/Common.Dotnet.props` |
| Minimum Windows version | 10.0.19041.0 | `src/Common.Dotnet.props` |
| Windows this app supports | Windows 11 version 22H2 or later, the owner's choice in question 1. The PowerToys minimum above matters only when the module is submitted | section 2, question 1 |
| Windows App SDK | 2.7.2 | `Directory.Packages.props` |
| Runtime identifiers | win-x64, win-arm64 | `src/Common.Dotnet.props` |
| Warnings | Treated as errors | `src/Common.Dotnet.props` |
| Helper library for windows | WinUIEx 2.9.3 | `Directory.Packages.props` |
| Test framework | MSTest 4.5.3, with Moq 4.18.4 for stand-ins. A test project is an `Exe`, as in PowerToys | `Directory.Packages.props`; `src/modules/AdvancedPaste/AdvancedPaste.UnitTests/AdvancedPaste.UnitTests.csproj` references `MSTest` and `Moq` |

## 4. Folder Layout

```text
ExplorerNote/
  .gitignore
  PLAN.md
  README.md
  CHANGELOG.md                       each version's changes
  TODO.md                            the roadmap and the next items
  ExplorerNote.slnx                  Visual Studio solution
  global.json                        the .NET SDK version, pinned as PowerToys pins it, and the test runner
  Directory.Build.props              target framework and warning settings, copied from PowerToys, and the one version
  assets/
    note.ico                         the file type icon, several sizes in one file
    Make-Icon.ps1                    draws note.ico
  src/
    ExplorerNote.Core/               note logic only: no window, no hotkey, no registry
      NoteName.cs                    title to file name and back, prefix rules, forbidden characters
      NoteFile.cs                    create, read, save, rename, each one refusing to overwrite
      NoteSort.cs                    the sort comparison Explorer uses, for tests
      Result.cs                      a success or a human-readable failure reason
      Strings.resx, Strings.cs       the failure reasons people read, in a resource file
    ExplorerNote.App/                the WinUI 3 app
      App.xaml.cs                    the command line
      SingleInstance.cs              one copy per user: a named mutex and a named pipe
      NoteHost.cs                    the background app: hotkey, tray, settings, the one open note
      Launcher.cs                    opens a file with the .txt program
      AppLog.cs                      the log, section 5.8
      Guard.cs                       logs an error in queued work, a timer or a hook before it goes on
      FaultCheck.cs                  debug builds only: forces an error for the log checks
      Window/                        the sticky note window, its click-outside watcher, its movement (NoteMotion), and a
                                     debug-only motion check
      RenameSession.cs               one new note's rename: adds the prefix back once File Explorer has finished
      Shell/                         talks to Explorer: active tab, create and rename; ExplorerCall.cs runs those calls
                                     off the window thread with a time limit; RenameBox.cs finds File Explorer's
                                     rename box
      Hotkey/                        hears the hotkey only while Explorer is active; HotkeyHolder.cs decides whether to
                                     hold it, with no Windows calls, so it is unit-tested
      Registration/                  file type, start with Windows, uninstall entry
      Settings/                      the JSON settings file
      Tray/                          notification area icon and menu
      Strings/en-us/Resources.resw   every piece of text the user sees
  tests/
    ExplorerNote.Core.Tests/         automated tests for the Core library
    ExplorerNote.App.Tests/          automated tests for the parts of the app that call nothing in Windows, compiled in
                                     from the app's own source: HotkeyHolder.cs and ExplorerCall.cs
    ExplorerNote.Core.FakeWriter/    a helper the tests end partway through a save
    WindowChecks/                    scripts that drive the real app: Run-WindowChecks.ps1, Run-MotionChecks.ps1,
                                     Run-ExplorerChecks.ps1, Run-InstallChecks.ps1 and Run-LogChecks.ps1, with their
                                     latest results
    SandboxChecks/                   checks with real keys and clicks, inside Windows Sandbox: Start-SandboxCheck.ps1
                                     on this machine, inside/ for the scripts that run in the Sandbox, results/ for
                                     each run, not in git, <check>-result.md for the latest run of each check, and
                                     Compare-FrontLog.ps1, which sets the app's idea of the active window beside the
                                     real one for a run
  artifacts/                         the published app that --install copies from; not in git
  experiments/                       throwaway code from Phase 1, one folder each
  docs/
```

Rules for the layout:

- `ExplorerNote.Core` references nothing but .NET. It can be tested on any machine with the SDK, with no Explorer and no window.
- The four folders `Hotkey`, `Registration`, `Settings` and `Tray` are the parts PowerToys replaces later. Each one sits behind one interface (`IHotkeyListener`, `IFileTypeRegistrar`, `IStartupRegistrar`, `ISettingsStore`), so the PowerToys version swaps in without touching `Window` or `Shell`.
- Every string the user sees lives in a resource file from the first commit: `Resources.resw` in the app, `Strings.resx` in `ExplorerNote.Core`, the usual kind for a plain .NET library. PowerToys requires it and retrofitting is painful.
- The experiments folder has a `Directory.Build.props` of its own that is empty on purpose, so the repository's build settings do not change how the throwaway experiments build.

## 5. Design

Each fixed decision from the task is met as described, and each open point gets a stated choice.

### 5.1 The file

- **Extension**: `.xnote`, confirmed by the owner in question 7. One constant, `NoteFile.Extension`.
- **Content**: the body only, as UTF-8 text. The title is never in the file. The empty line under the title in the window is display only; the file starts at the first character of the body.
- **Byte order mark**: none. **Line endings**: CRLF, Windows style. Experiment D showed that Windows' text previewer handles files with and without a mark and both line endings, so the simplest choice stands.
- **Not valid UTF-8**: the window opens the bytes decoded with replacement characters, shows a one-line warning under the title, and refuses to save until the user edits the text. Saving then writes clean UTF-8. The original bytes are never rewritten silently.
- **Very large file**: above 1 MB the window opens read-only with a message that the file is too large for a sticky note and a button to open it in the default text editor. Nothing is written.

### 5.2 Names

A note is a note because of its extension. The prefix is a convention for sorting. A file with the extension and no prefix still opens, and its title is its whole name.

Building a file name from a title:

1. Drop any `:` at the end of the title, since the window shows one anyway. A user who types `Groceries:` gets `Groceries`.
2. Replace forbidden characters. Any other `:` becomes ` - `, and the spaces collapse in step 3, so `NOTE: text` becomes `NOTE - text` and `Time: 10:30` becomes `Time - 10 - 30`. `/`, `\` and `|` become `-`. `"` becomes `'`. `<` and `>` become `(` and `)`. `*` and `?` are removed. Control characters, such as a tab or a line break pasted in, become spaces.
3. Collapse runs of spaces to one, then trim spaces and dots from both ends. Windows' shell does not accept names that end in a dot or a space.
4. If the result is empty, use `New Note`.
5. Add the prefix, unless the title already starts with it. A title the user typed as `#Groceries` becomes `#Groceries`, not `##Groceries`.
6. If the full path would be too long, shorten the title from the end until it fits, cutting only between whole characters so an emoji or accented letter is never split. Two limits apply, both from Microsoft's "Maximum Path Length Limitation" page: 259 characters for the whole path (`MAX_PATH`, 260, less its terminating null), and 255 for a single name. Both are measured for the temporary file a save writes, which is 5 characters longer than the note's name (section 5.3), so a note can always be saved where it was created. This machine has long paths enabled, but the app keeps to 259 so notes copy safely to machines that do not.
7. If the name is one of Windows' reserved device names, alone or followed by a dot and more, add `_` right after the device name: `CON` becomes `CON_` and `CON.notes` becomes `CON_.notes`. The list, from Microsoft's "Naming Files, Paths, and Namespaces" page: `CON`, `PRN`, `AUX`, `NUL`, `COM1` to `COM9`, `COM¹`, `COM²`, `COM³`, `LPT1` to `LPT9`, `LPT¹`, `LPT²`, `LPT³`, in any case. With the default prefix this cannot happen, since `#CON` is not reserved, but with an empty prefix it can. This runs after shortening, because shortening `CONSOLE` could otherwise leave `CON`.
8. Add the extension. If a file or folder with that name exists, add ` (2)`, then ` (3)`, and so on, the way Explorer does.

Reading a title back: strip the extension, then strip the prefix if present, then any spaces after it. Everything else is the title. When stripping the prefix would leave nothing, as with `#.xnote`, the whole name `#` is the title. The `:` shown in the window is never part of the name.

Because cleaning can change a name, for example `# spaced hash` read back as `spaced hash` and saved as `#spaced hash`, the window renames the file only when the user actually changed the title text.

Renaming from the window: same steps. A rename that changes only upper and lower case is allowed and done directly, because Windows treats it as the same file. A rename onto a name another file holds is refused with a message; the note stays open with its title field still editable.

Prefix setting rules:

- Default `#`. May be empty. May hold up to 16 characters, any that Windows allows in names. Leading and trailing spaces are kept, so `# ` is a valid choice. A name that starts with the prefix less its trailing spaces counts as prefixed too, so with `# ` the name `#Groceries` is not given a second mark. Experiment C showed that among `!`, `_`, `.`, `(`, `[`, `@`, digits and letters, only `!` sorts ahead of `#`.
- Changing the setting does nothing to existing notes. They keep their names and still open. A later version may offer a rename-all command.

### 5.3 Saving

- Write to a temporary file in the same folder, named `~` plus the note's file name plus `.tmp`, for example `~#Groceries.xnote.tmp`, with the hidden attribute, then replace the note with it in one step using the Windows replace-file call. If the computer loses power in the middle, the old note is whole and only the temporary file is left behind. The next open of that note removes it.
- A file at the temporary path counts as the app's own only while it is hidden, as a save leaves it. Anything else there belongs to someone else: the save is refused with a reason that names the file, and that file is never touched.
- A note that no longer exists, because it was deleted while open, is written anew directly; there is no old text to protect.
- If the replace removes the old note but cannot rename the new text into place, the temporary file holds the only copy, so the app moves it to the note's name. Microsoft's `ReplaceFileW` page documents this outcome for error 1176, `ERROR_UNABLE_TO_MOVE_REPLACEMENT`: "the replaced file no longer exists and the replacement file exists under its original name."
- Autosave one second after typing stops, and on close.
- Only the note being saved is ever written. No other file is overwritten or deleted.
- The window never holds the file open. It reads and closes when it opens, and touches the file again only at save time. Experiment D showed that any open write handle, even one that allows full sharing, makes the preview pane show nothing.
- A failed save keeps the note open and shows the reason under the title, for example `Not saved. Windows does not allow writing to this note or its folder.` The text stays in the window. Closing is refused while the text cannot be saved, so a link under the reason, `Copy the text and close`, puts the text on the clipboard and then closes. That is the one way to close a note whose text cannot be saved, and the text is never thrown away.

### 5.4 The window

**Look**, recommended with the graphic designer skill and chosen by the owner in question 3:

| Part | Choice |
| --- | --- |
| Paper | Pale yellow, `#FFF5B8` in light mode. In dark mode a dimmer `#D9C86A` with dark text, since a bright square in a dark room is harsh. |
| Text | Near-black `#1F2328` on both, which passes the WCAG contrast rule for body text with room to spare |
| Size | 280 by 280 device-independent pixels at rest. Resizable by dragging the bottom-right corner, between 200 by 160 and 600 by 600 |
| Title | Segoe UI Variable, semibold, 16 pixels, followed by `:` |
| Body | Segoe UI Variable, regular, 14 pixels. 14 pixels is Windows 11's own body size. Line height is the text field's own, about 1.33: WinUI 3's text field has no line height setting, and the 1.5 first planned would need a rich text field, which brings pasted formatting and a harder undo with it |
| Padding | 16 pixels on all sides. One empty body line, 21 pixels, between title and body, which is the empty line the task asks for |
| Corners | 4 pixels. Real sticky notes are nearly square-cornered |
| Shadow at rest | Offset 0 by 4, blur 12, black at 18 percent |
| Shadow lifted | Offset 0 by 12, blur 28, black at 28 percent |
| High contrast | Windows' own window colors, a 2 pixel border in the window text color, no shadow, no tilt |

**Layout**: two fields drawn as one sheet. The title is a single-line field; the body is a multi-line field below it. There is no visible seam. This is chosen over one text area with a special first line because a single area makes Select All, undo and paste leak between title and body.

- Down arrow on the title moves to the body. Up arrow on the body's first line moves to the title. Enter on the title finishes the title and moves to the body; it never inserts a line break into the title. Tab and Shift+Tab also move between the two.
- Select All, undo and paste act on the field that has focus. A paste into the title keeps only its first line.
- Esc saves and closes. Ctrl+S saves now.

**Title edits** rename the file when focus leaves the title line, and on close. Not on every keystroke, because each keystroke would be a rename Explorer shows, and half-typed names collide more.

**Closing**: while the note is the active window, a mouse button pressed outside it closes it, after the same save and rename a press of Esc runs. It is detected by Windows' documented low-level mouse hook, which sees every press without changing it, so the click still reaches what was clicked. The hook is installed while the note is open, and a press counts only if one of the app's windows is the active window at that moment; the press that takes the front away from the note is made while the note still has it. Installing the hook only while the note is active, on WinUI's activation event, was tried and dropped: in Windows Sandbox that event came seconds late or not at all, and the hook it installed saw no press. So a note that is not active never closes by a click: a click on its taskbar button, the first version's way of closing a note left behind (R9, experiment F), now brings it forward, as Alt+Tab does. A press on the note's own taskbar button while the note is active is a press outside, and closes it (decision 48, the default). A press on any window of the app's own process counts as inside: the note, its see-through margin, and menus it opens, such as the right-click menu in the text. Dragging never closes: a drag starts inside the window, and only presses are watched, not releases. Alt+Tab and other focus loss without a click leave the note open. A close from outside, such as Alt+F4 or the taskbar's Close, follows the same rules.

The note stays in the taskbar and in Alt+Tab, labeled with its title, so a note left open behind other windows can be found again. PowerToys' own overlays hide from both, but they close themselves; a note does not. It shows there as the sticky note: the program carries `note.ico` as its own icon, and the note window sets it as the window's icon. The first version set neither, and its window answered no icon at all, so the taskbar showed Windows' plain program icon (R6, experiment F). `note.ico` holds the sizes Microsoft's icon table gives for Windows 11: 16, 20 and 24 pixels for title bars and the notification area and 24, 30 and 36 for the taskbar, at 100, 125 and 150 percent scaling, with 32, 40, 48, 64 and 256 besides.

**Opening in front**: a note opens as the front window, with the cursor in its text, whether the app was running or not; section 5.8 has how.

**No maximize**: four layers, each enough by itself for some routes:

1. The window has no title bar, sizing border or maximize box, and maximize is turned off in its presenter. Windows offers maximize and snapping only to windows that have these.
2. The app moves the note itself while it is dragged, instead of handing the drag to Windows, so Windows' edge snapping never starts.
3. The window refuses the system maximize command and title bar double-clicks, and refuses any change of size it did not make itself, so a snap can at most move it.
4. If something maximizes it anyway, it restores itself at once.

The Phase 3 checks in `tests/WindowChecks/Run-WindowChecks.ps1` send each of these requests to the window and find its size unchanged. The keys themselves (Win+Up, Win+Left, Win+Right, Win+Z) and a real drag to the screen edges are for the owner to try, listed at the end of that script's `result.md`.

**Outside changes** while the note is open, caught by a file watcher on the folder, built in Phase 5. Several events arrive for one change, and the note's own saves cause some too, so events are gathered for a quarter of a second and the file is then compared with what the note last read or wrote:

- Renamed in the same folder: the window follows the new name and updates its title.
- Deleted, or moved to another folder, which a watcher on one folder cannot tell apart from a delete: the window keeps its text and says so in one line. The next save recreates the file where it was.
- Changed by another program: if the window has no unsaved edits, it reloads. If it does, it keeps the user's text, saves it, and writes the other version beside it as `<title> (conflict).xnote`, so neither text is lost.

**Already open**: double-clicking a note that is already open brings its window forward. Built in Phase 5, with the background process that receives the second double-click. In Phase 3 each opened note is its own process.

**Position**: centered on the mouse pointer when opened, then moved inward until the paper is fully inside that monitor's working area; the see-through margin may hang off the edge. The note is sized for the scaling of the monitor it opens on, and keeps its size in device-independent pixels when it moves to a monitor with different scaling.

**See-through margin**: the shadow and tilt need room, so the real window is the paper plus a 40 pixel margin on every side, and the margin is transparent. Clicks on the margin count as clicks on the note. This is the main animation risk and experiment E tests it.

**Accessibility**: the title field is named `Note title` and the body `Note text` for screen readers, and a failure message is announced as it appears. Everything works with the keyboard alone. With Windows' larger text setting, the fields grow and the paper grows with them up to the maximum size, then the body scrolls. High contrast is read through Windows' documented `SystemParametersInfo` query, since the newer accessibility settings object cannot report changes to a desktop app.

**Moving and resizing**: the note is picked up by its paper edges, around the text, where the pointer shows the move arrows. The corner grip at the bottom right resizes it.

### 5.5 Movement

- Pick up: over 150 milliseconds, easing out, the paper scales to 1.03 and the shadow goes from rest to lifted.
- Drag: the paper tilts toward the way it is moving, clockwise when it moves right, in proportion to speed: 3 degrees, the most, at 800 device-independent pixels a second. The tilt follows the speed smoothly, closing about two thirds of any difference in 80 milliseconds, and eases back to 0 once the pointer has been still for 60 milliseconds.
- Drop: over 200 milliseconds scale and shadow return to rest, and the paper straightens. The slight overshoot is a dip to 0.99 of full size two thirds of the way through, like paper landing on a desk.
- Lift and settle are animations the compositor runs by itself, built once when the note opens. The tilt is set on the paper's visual once a frame by the app, because it follows the pointer's speed; it is a transform, so it costs the compositor nothing extra. All of it lives in `Window/NoteMotion.cs`.
- When Windows' animation setting is off (Animation effects in Settings, read through the documented `UISettings.AnimationsEnabled`), all three effects are off and the note moves plainly. They are also off in high contrast, where the note has no shadow to lift. The setting is read when the window opens, each time the note is picked up, and when Windows reports a change, through either `UISettings.AnimationsEnabledChanged` or the `WM_SETTINGCHANGE` message. A change that arrives while the note is held puts it at rest at once.
- Phase 4 found that Windows announces a change of this setting only when the change is saved to the user profile; a change made in memory only reaches no window. The motion check therefore makes the same announcement itself after its in-memory change. That the Settings app's own switch reaches an open note is for the owner to confirm.

### 5.6 Explorer preview

- The extension's registry entry gets `PerceivedType = text` and `Content Type = text/plain`. Windows then uses its own text previewer, `Windows TXT Previewer`, for the preview pane, the same way it does for `.txt` on a clean machine.
- On this machine `.txt` is handled by PowerToys' Monaco previewer instead, because PowerToys registered itself on `.txt` directly. That does not reach `.xnote`, so the experiment must prove which handler drew the note by reading the registry and, if needed, the handler's process.
- Tested in Phase 1, experiment D: an empty note, accents, emoji, a long line, a long note, with and without a byte order mark, both line endings, and a note held open by another program. All showed correctly through Windows' own previewer. Emoji appear as monochrome glyphs there, because that previewer draws with a plain text control; that is Windows' behavior and not changed here.
- If the built-in previewer fails, the fallback is a small preview handler of our own, described in section 11 if it comes to that, and the owner is asked before it is built.

### 5.7 Hotkey

- The hotkey is registered with Windows' `RegisterHotKey` only while a File Explorer window (class `CabinetWClass`) or the desktop (`Progman` or `WorkerW`), owned by `explorer.exe`, is the active window, and released as soon as anything else is, a dialog File Explorer owns included. Outside File Explorer the keys reach whatever program is active, untouched. If another program already holds the combination, a notification says so once for each combination, and the app tries again when the active window changes or after five seconds.
- Whether to hold the keys is decided from the window really in front, read with `GetForegroundWindow`, never from remembering which window an event named. Experiment F (section 11) showed why: Windows' foreground event (`SetWinEventHook` with `EVENT_SYSTEM_FOREGROUND`) did not come when File Explorer came back after a window that was gone within 70 milliseconds, and it did come for a note window that never reached the front. Microsoft's page for the event promises that events arrive in order, not that every change raises one; the window `GetForegroundWindow` returned matched the real one every time. So the app reads the window in front at each foreground event, whatever window the event names, and every 200 milliseconds on a timer of its hidden window; after a missed or wrong event it is right again within 200 milliseconds. `GetForegroundWindow` returns no window while one is losing activation, and then the app keeps what it holds. A press is acted on only if File Explorer is in front at that moment, read again. The cost of reading instead of remembering: for at most 200 milliseconds after another program comes to the front without an event, the app may still hold the keys, and a press in that moment does nothing instead of reaching that program.
- The decision lives in `Hotkey/HotkeyHolder.cs`, which calls nothing in Windows, so its rules are unit-tested on their own. `ExplorerHotkey` reads the window in front and does what it says.
- The fallback named under risk 6 in section 8, a low-level keyboard hook that sees every key and lets through all but the hotkey while File Explorer is in front, would also be exact at the moment of a press. It is not used: every key typed in every program would pass through the app, the hook has at most one second to answer and Windows removes a slow one without notice (Microsoft's `LowLevelKeyboardProc` page), so it would need a thread of its own and a check that it is still installed, and experiment F showed that the window in front was always readable, which is all the registered hotkey needs.
- Calls into File Explorer never run on the thread that runs the windows. Finding the active tab's folder and opening the new note's name for typing are calls into File Explorer's process, through objects it serves from there (`ShellWindows` is registered as a local server). They run one at a time on a thread kept for them, in a single-threaded apartment, which must let COM's messages through while it waits, as Microsoft's page on single-threaded apartments requires; Microsoft's sample for `IShellWindows` sets up such an apartment too. COM's multithreaded apartment, where objects pass freely between threads, was tried first and did not work: there each view answered no window for its tab, so no tab was ever found (section 7, the hotkey gate, first run). Each call has three seconds. A File Explorer that does not answer in time gets a notification, `File Explorer did not answer, so no note was added. Try again in a moment.`, the thread that waits on it is used no more, and the next press goes to a new one. The tray notification is sent from a background thread too, since it goes to the taskbar, which is File Explorer's.
- A press never ends in nothing: when no note is made, the log says why and a notification tells the owner. While Windows' Do Not Disturb is on, such a notification shows no banner: Microsoft's page "Notifications and Do Not Disturb in Windows" says that then "you will only receive banners for alarms, reminders, and apps of your choice. Other notifications are sent directly to the notification center", and that Do Not Disturb can turn itself on at set hours, during games, in full-screen apps, while the display is duplicated, and for the first hour after a Windows feature update. The notification still waits in the notification center, and the owner can let Explorer Note's banners through under Settings, System, Notifications, by adding it to the apps allowed while Do Not Disturb is on. No other way to tell the owner is built: in experiment F every notification was handed to Windows, and the presses that ended in nothing were the ones the hotkey never received, which the reading above prevents.
- Every way Windows calls into the app is guarded: window messages, the foreground event, the mouse hook, timers, file watchers, pipe commands and work queued on the window thread. An error there is written to the log with its stack and the app carries on. An error in a note window's own event handlers reaches WinUI's handler for unhandled errors, which logs it and marks it handled, so the app carries on there too.
- `ExplorerNote.exe --new-note` does what the hotkey does, in the File Explorer window that is active or was active last. The tray menu's `New note here` does the same.
- Default Ctrl+Shift+Alt+N, read from settings.
- Where the new note goes: the app lists Explorer's open folder views through the documented `ShellWindows` object and keeps the entries whose window is the active window. On Windows 11 one window holds several tabs and each tab is its own entry in that list. The active tab is the entry whose tab window (class `ShellTabWindowClass`) comes first in Z order among the window's children. Experiment A confirmed this on every switch and showed that visibility flags do not tell tabs apart, since every tab reports as visible. The folder path comes from that entry's view.
- Rename mode: after creating the file, the app tells the shell about it with the documented `SHChangeNotify`, so the view hears of it at once, and asks the same view to select the new item and put it in edit mode, through the view's documented select-item call with the edit flag. The view lists a new file about one second after it is created (experiment A measured 0.4 to 1.1 seconds), so the app asks every 50 milliseconds for up to three seconds. Edit mode opens even when the Explorer window is not in front. The name opens with all of it selected, prefix included, as File Explorer always opens it. The rename box is a standard edit box, in a folder window inside a `CtrlNotifySink`, on the desktop inside the desktop's `SysListView32`, and the documented `EM_SETSEL` message can select just the part after the prefix, so typing would keep it; measured in Windows Sandbox, it does. The app does not do that: then File Explorer itself renames the note to the prefixed title, and when that name is taken it shows its own question, `There is already a file with the same name in this location. Do you want to rename "#New Note.xnote" to "#Taken (2).xnote"?`, a window of the very kind this rename must not bring up.
- Second way, confirmed in experiment A: Windows' own `New` menu handler, initialized on the folder and given the active view as its site, creates the file and starts the rename by itself. The hotkey does not use it, because the file it creates has a fixed name with no prefix. It is what runs when the user clicks `New > Explorer Note` with the mouse, and Windows handles that rename alone.
- A note made through `New > Explorer Note` gets Windows' own name, `New Explorer Note`, and Windows runs its rename without telling the app, so such a note has no prefix unless the user types one.
- The end of the rename, and the prefix: each new note has a session of its own (`RenameSession.cs`) that watches the folder for a rename of its placeholder name and looks ten times a second for File Explorer's rename box. The prefix is added back only once File Explorer has finished: its rename box closed, and 300 milliseconds more. The first version added it the moment the folder watcher reported File Explorer's rename, within 4 milliseconds; File Explorer, still finishing its own rename, then no longer found the name it gave and showed `The file or folder does not exist.` every time (experiment F). Measured in Windows Sandbox with File Explorer alone, its rename lands 18 to 52 milliseconds after Enter and its box closes 63 to 95 milliseconds after; a second rename 30 milliseconds or more after File Explorer's brought the message in none of 18 tries. The app renames the file, adding ` (2)` and so on when the prefixed name is taken, then tells the shell with `SHChangeNotify`, since after a bare rename the view did not show the new name two seconds later, and selects the note again under its final name so the owner sees it.
  - The rename box closing with no rename means cancelled or unchanged; experiment A saw no event for Esc and none for Enter with the name untouched. The file keeps its placeholder name, which has the prefix. A title typed with the prefix already in front is not given a second one.
  - When the placeholder is gone and no rename of it was seen, the note is found the way the owner described: the newest note in that folder made at or after the press whose name lacks the prefix. A note made before the press is never touched, and notes made through `New > Explorer Note` keep their name.
  - A session ends once its note is named, when the rename is cancelled, after 60 seconds with no rename, or when a newer note takes the same placeholder name. The first version kept a watcher on the placeholder name for 60 seconds whatever happened, so a later note with the same name had its rename handled twice and the second time failed (experiment F).

Where notes can and cannot be created:

| Place | What happens |
| --- | --- |
| A normal folder | Note created, rename started |
| The desktop | Treated as a folder: the note lands on the desktop. The desktop view is found through `ShellWindows.FindWindowSW` with the desktop flag and reports the desktop folder as a normal path (experiment A) |
| This PC, Home, Recycle Bin, a library root, search results | Not a real folder. The view reports a GUID path and `IsFileSystem` false, which is the test (experiment A saw this for This PC and the Recycle Bin). A small notification near the tray says `Open a folder first` |
| A zip folder | Explorer shows it as a folder but files cannot be created in place. Phase 5 found that a zip folder reports itself as part of the file system, with the zip file's own path, so the test is that the path is a file, not a folder. Notification: `Zip folders cannot hold a note` |
| A network share, a OneDrive folder | Treated as a folder. OneDrive syncs the file like any other |
| A read-only folder | Creation fails. Notification: `No note was added.` and the reason, `Windows does not allow writing to this note or its folder.` |
| Open and Save dialogs of other programs | They are not Explorer windows, so the hotkey is not registered there and the keys reach the dialog |

### 5.8 The app

- One background process per user. It is started by Windows at sign-in, as the owner chose in question 9, or by double-clicking a note, and keeps running after its note closes so the hotkey keeps working, until `Quit`. The first copy holds a named mutex and listens on a named pipe that only the same user can open (`PipeOptions.CurrentUserOnly`). A second copy, such as the one Windows starts for a double-clicked note, passes its command through the pipe, waits for the answer, and ends.
- The working folder. A program starts in the current folder of whatever started it, and Windows lets no one delete or rename a folder a running program works in. The first version ran until sign-out in whichever folder that was: installed by `README.md`'s steps, it worked in the app folder the README then says to delete, and started by a double-clicked note, in that note's folder (section 7, the working folder). The background copy now works in its own program folder from its first moment, once the note path it was given is a full path, and `--install` starts it in the install folder.
- Bringing a note to the front. Microsoft's page for `SetForegroundWindow` lets a process take the foreground only if it belongs to a desktop app, the foreground process has not locked it with `LockSetForegroundWindow`, and no menu is active, and, besides, at least one of these holds: the foreground lock time-out has expired; the process is the foreground process; it was started by the foreground process; there is no foreground window; it received the last input event; or it, or the foreground process, is being debugged. Even then Windows may refuse, and when it does it flashes the window's taskbar button instead. `AllowSetForegroundWindow` lets a process that may take the foreground hand that right to another, which loses it "the next time that either the user generates input, unless the input is directed at that process, or the next time a process calls `AllowSetForegroundWindow`".
  - The first version relied on the hand-over alone: the second copy called `AllowSetForegroundWindow` for the running copy, which then opened the note with WinUI's `Activate` alone, half a second to a second later, and never called `SetForegroundWindow`. The note opened behind File Explorer in 29 of 31 tries with Enter and 1 of 10 by double-click in experiment F, and in all 10 first-install runs. By Microsoft's page, any input in between ends the right; that this was the cause was not shown.
  - Now the running copy calls `SetForegroundWindow` itself as the note opens, after `Activate`. If that does not get the front, it raises the note to the top of the other windows without focus, by making it topmost and at once not topmost again, so the note is never left behind them and does not stay above them (decision 49, the default). It answers the second copy only once the window is showing, with the window's handle, and the second copy calls `SetForegroundWindow` for it too. It may: File Explorer, the foreground process, started it.
  - Measured in Windows Sandbox (section 7): the note was the front window, with typed text landing in it, in 45 of 45 tries. In the 40 with the app already running, the running copy's own call had taken the front each time before the second copy's, also in the 10 where the mouse moved all through the opening. Whether input made by a script ends the handed-on right as a person's does is not known, so the second copy's call stays as a second chance; it costs one call. The third way the plan named, a `Main` of the app's own that passes the command on before the windowing starts, was not built: its point was to shorten the time in which input can end the right, and no measured case needed that.
- Command line: a note's path opens it; no arguments or `--background` runs in the background; `--new-note` acts like the hotkey; `--quit` ends the running copy; `--register` and `--unregister` add and remove the file type for development (section 6); `--install` and `--uninstall` install the app for the current user and remove it (section 6), with `--quiet`, `--keep-settings` and `--remove-settings`.
- The version: `1.0.0-alpha.0.0.0`, set once as `Version` in `Directory.Build.props` for every project. `1.0.0` is the release being worked toward, and until it is published only the last three numbers move, as `CHANGELOG.md` says. Semantic Versioning allows the form: its pre-release identifiers may be numbers without leading zeros, are compared one by one with numbers compared as numbers, and a pre-release sorts below its release, so each step sorts above the last and all below `1.0.0`. The .NET SDK would append `+` and the commit to the product version; that is turned off with `IncludeSourceRevisionInInformationalVersion`, which PowerToys turns off too, so the product version, About and the Installed apps entry, which is a plain string, all read exactly the version. Windows' numeric file and product versions hold four 16-bit numbers only (Microsoft's `VERSIONINFO` page), so they read `1.0.0.0`, which the SDK takes from the version's first three numbers. The commit, which the SDK reads from git as `SourceRevisionId`, is built in on its own and named in the log's start line.
- The published app is self-contained: about 530 files and 243 MB, since it carries its own .NET runtime and Windows App SDK, so nothing else needs installing. `--install` copies it from the folder it runs in.
- The tray icon menu holds `New note here` (acts like the hotkey), `Open settings file` (opens it with whatever program opens `.txt` files), `About`, `Quit`. The tray icon is put back if File Explorer restarts.
- Settings: `%LOCALAPPDATA%\ExplorerNote\settings.json`, created with defaults on first run and read again whenever it changes. Fields: `prefix`, `hotkey`, `startWithWindows`, `detailedLog`. The paper color is the owner's choice from question 3 and has no setting in the first version. A field that cannot be used, such as a prefix with a character Windows refuses or an unknown key combination, falls back to its default with a notification. PowerToys stores module settings as JSON under `%LOCALAPPDATA%\Microsoft\PowerToys\<module>\settings.json`, so the shape carries over.
- The log: `%LOCALAPPDATA%\ExplorerNote\explorer-note.log`, beside the settings. A hotkey press that does nothing leaves the user nothing to go on, and the first version, which logged only in debug builds, left no trace of why; so release builds log too. Debug builds keep the same file beside the program, in the build output folder, so checks never write into the user's folder.
  - Always written: start and stop, each with the version and the commit it was built from; every error nothing else caught, with its stack; every attempt to register the hotkey with Windows, with Windows' error code when it fails, and every release of it; what each hotkey press did, with the active window, the folder and the note it made or why it made none; and each notification, with whether Windows took it.
  - Written only when `detailedLog` is `true` in the settings, and always in debug builds: every change of the active window with its class and program, each step of making a note, each command received, each click outside a note and what it did, and each time a double-clicked note's short-lived copy passed its command on, with how long it took.
  - A note's text is never written. File names and folder paths are.
  - At about 1 MB the file is renamed `explorer-note.old.log`, replacing the one before, and a new one starts, so the log holds at most about 2 MB.
  - Lines are queued and written by a thread of the log's own, so a slow disk never holds up the thread that runs the windows. Writing never throws into the app: a line that cannot be written is dropped. The one exception to the queue is an error that ends the app, which is written at once, before the process ends.
  - An error in work the app queues for its window thread, or in a timer, reaches neither WinUI's nor .NET's handler for unhandled errors: Windows' dispatcher queue ends the process directly, with a crash report and nothing else. A forced error showed this on 2026-12-27 (section 7, the log checks). Every queued piece of work and every timer therefore runs inside `Guard`, which writes the error to the log with its stack. At first it then let the error go on, so the app still ended; now the app carries on, as section 5.7 says, since an app that ends takes the hotkey with it.
  - `--uninstall` deletes the log and the file before it, whether or not the settings are kept.
  - Every line goes through one call, `AppLog.Write`, so the PowerToys version can send it to PowerToys' own `Logger` in `src/common/ManagedCommon`, which every managed module there uses.

### 5.9 The move to PowerToys later

| Part | Stays | PowerToys replaces it with |
| --- | --- | --- |
| Note logic (`Core`) | Yes | |
| Sticky note window | Yes | |
| Explorer integration (`Shell`) | Yes | |
| Hotkey listening | | The runner's own hotkey system, with shortcut conflict detection |
| Settings storage and tray | | The PowerToys Settings app and a WinUI 3 settings page |
| File type registration | | The installer and the module's enable/disable calls |
| Start with Windows | | PowerToys' own startup |
| Strings | Yes, as `.resw` | Moved into the module's resource files |

PowerToys gives no module a version of its own: every project in its repository takes the one PowerToys version from `src/Version.props`, which the root `Directory.Build.props` imports (read on 2026-12-27), so once moved, Explorer Note carries PowerToys' version and its own `1.0.0-alpha` numbers end.

## 6. Install and Uninstall

Everything created outside this repository is listed here before it is created. The app's `--install` switch writes the entries, `--uninstall` removes them. Experiments in Phase 1 use the same list with a test extension and remove their entries when they end.

| Kind | Path | Value | Created by | Removed by |
| --- | --- | --- | --- | --- |
| Folder | `%LOCALAPPDATA%\Programs\ExplorerNote\` | the app's files | `--install`, run from the published app folder, copies that folder here; run from here, it copies nothing | not by `--uninstall`, which runs from this folder and cannot delete it; uninstall says so and names the folder for the owner to delete |
| Folder | `%LOCALAPPDATA%\ExplorerNote\` | `settings.json` | first run | `--uninstall` asks whether to keep the settings; `--keep-settings` or `--remove-settings` answers ahead. Removing deletes `settings.json`, then the folder only if nothing else is in it |
| Files | `%LOCALAPPDATA%\ExplorerNote\explorer-note.log`, `%LOCALAPPDATA%\ExplorerNote\explorer-note.old.log` | the log, section 5.8; the second file only once the first has reached about 1 MB | the app, at its first start, and when the log is full | `--uninstall`, always, before the settings question is acted on |
| Registry key | `HKCU\Software\Classes\.xnote` | default = `ExplorerNote.Note`; `PerceivedType` = `text`; `Content Type` = `text/plain` | `--install` | `--uninstall` |
| Registry key | `HKCU\Software\Classes\.xnote\ShellNew` | `NullFile` = empty string. Adds `Explorer Note` to the `New` menu, as the owner chose in question 8 | `--install` | `--uninstall` |
| Registry key | `HKCU\Software\Classes\ExplorerNote.Note` | default = `Explorer Note`; `NeverShowExt` = empty string; `FriendlyTypeName` = `Explorer Note` | `--install` | `--uninstall` |
| Registry key | `HKCU\Software\Classes\ExplorerNote.Note\DefaultIcon` | default = path to `note.ico` | `--install` | `--uninstall` |
| Registry key | `HKCU\Software\Classes\ExplorerNote.Note\shell\open\command` | default = `"<app path>\ExplorerNote.exe" "%1"` | `--install` | `--uninstall` |
| Registry value | `HKCU\Software\Microsoft\Windows\CurrentVersion\Run` | `ExplorerNote` = `"<app path>\ExplorerNote.exe" --background`. Start with Windows, as the owner chose in question 9 | `--install` | `--uninstall` |
| Registry key | `HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall\ExplorerNote` | `DisplayName`, `DisplayVersion`, `DisplayIcon`, `InstallLocation`, `UninstallString` (`"<app path>\ExplorerNote.exe" --uninstall`), `NoModify` = 1, `NoRepair` = 1, so it appears in Settings > Apps | `--install` | `--uninstall` |
| Registry key | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\.xnote` | `OpenWithProgids`, `OpenWithList`, `UserChoice` | Windows itself, the first time a note is opened | `--uninstall` deletes the key |
| Registry values | `HKCU\Software\Classes\Local Settings\Software\Microsoft\Windows\Shell\MuiCache` | entries naming `ExplorerNote.exe` | Windows itself | `--uninstall` removes values that name the app |
| Registry key | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\RecentDocs\.xnote` | recent notes | Windows itself | `--uninstall` deletes the key |
| Registry value | `HKCU\Software\Microsoft\Windows\CurrentVersion\ApplicationAssociationToasts` | `ExplorerNote.Note_.xnote`, which records that Windows showed or suppressed its new-app notice for the type | Windows itself, when the type is first used (seen in experiment B) | `--uninstall` removes the value |
| Registry key | `HKCU\Control Panel\NotifyIconSettings\<number>` | `ExecutablePath`, `UID`, `InitialTooltip`, `IconSnapshot` for the tray icon; the number is Windows' own | Windows itself, the first time the app shows its tray icon (seen for 26 other programs on this machine on 2026-12-27, and for the debug build in Phase 5) | `--uninstall` deletes the subkey whose `ExecutablePath` is the app |
| Registry key | `HKCU\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\<name>` | per-program notification settings | Windows itself, possibly, the first time the tray icon shows a notification. Phase 5's checks showed notifications and Windows added no such key, so this row stays only as a watch item | `--uninstall` deletes it if it names the app |
| Global git excludes | `%USERPROFILE%\.gitignore_global` | one line, `*.xnote`, as the owner chose in question 5 | by hand, in Phase 1, after telling the owner which line is added | by hand |

### Experiment entries, Phase 1

Created by the experiments on 2026-12-26 and removed when they ended. Each row is ticked because its removal was confirmed: a registry snapshot taken before the first experiment and one taken after the cleanup are identical, and the scratch folder is gone.

| Kind | Path | Value | Created by | Removed |
| --- | --- | --- | --- | --- |
| Folder | `%LOCALAPPDATA%\Temp\ExplorerNoteExperiments\` and the subfolders `sort`, `preview`, `rename-a`, `rename-b`, `readonly` | scratch files with the test names and test bodies | experiments A, C, D | [x] |
| Registry key | `HKCU\Software\Classes\.xnote` | default = `ExplorerNote.Experiment`; `PerceivedType` = `text`; `Content Type` = `text/plain`; subkey `ShellNew` with `NullFile` | experiments B and D | [x] |
| Registry key | `HKCU\Software\Classes\ExplorerNote.Experiment` | default = `Explorer Note (experiment)`; `NeverShowExt`; `FriendlyTypeName`; `DefaultIcon` pointing at `experiments-hidden-extension\placeholder.ico` in this repository; `shell\open\command` pointing at `experiments-hidden-extension\stub.cmd` in this repository | experiment B | [x] |
| Registry key | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\.xnote` | whatever Windows adds when a note is opened | Windows itself, during experiment B | [x] |
| Registry key | `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\RecentDocs\.xnote` | whatever Windows adds when a note is opened | Windows itself, during experiment B | [x] |
| Registry values | `HKCU\Software\Classes\Local Settings\Software\Microsoft\Windows\Shell\MuiCache` | one value naming `stub.cmd` | Windows itself, during experiment B | [x] |
| Registry value | `HKCU\Software\Microsoft\Windows\CurrentVersion\ApplicationAssociationToasts` | `ExplorerNote.Experiment_.xnote`, not foreseen, found by the after-use snapshot | Windows itself, during experiment B | [x] |

### Development machine

The automated tests write only inside this repository: each test makes a scratch folder of its own under its build output, `tests\ExplorerNote.Core.Tests\bin\`, which git ignores, and removes it when the test ends.

Created on the development machine by the build tools, not by the app. The app's `--uninstall` never touches them. They stay for as long as the project is built here, and go when the tools are uninstalled or the caches are cleared with `dotnet nuget locals all --clear`.

| Kind | Path | What | Created by | Listed |
| --- | --- | --- | --- | --- |
| Folder | `C:\Program Files\dotnet\sdk\11.0.101\` and the 11.0.1 runtimes beside the existing ones | the .NET SDK | `winget`, on 2026-12-26, with the owner's yes to decision 11 | before |
| Folder | `C:\Program Files\Microsoft Visual Studio\18\Community\` | the `.NET desktop development` workload and the `Windows App SDK C# Templates` component added to the existing installation | the Visual Studio Installer, with the owner's yes to decisions 12 and 13 | before |
| Folder | `%USERPROFILE%\.dotnet\` | the SDK's first-run marker files and telemetry store | the SDK's first command, on 2026-12-26 | after: the first `dotnet --list-sdks` that confirmed the install created it. Every later `dotnet` command in this project runs with `DOTNET_CLI_TELEMETRY_OPTOUT=1` and `DOTNET_NOLOGO=1` set for that command only |
| Folder | `%USERPROFILE%\.nuget\packages\` | downloaded packages: `Microsoft.WindowsAppSDK` 2.7.2 and its parts, `WinUIEx` 2.9.3, `Microsoft.Windows.SDK.NET.Ref` 10.0.26100.87, and `MSTest` 4.5.3 with its parts. The folder already existed; new package folders are added inside it | NuGet, at each first restore | before |
| Registry values | `HKCU\Software\AMD\HKIDs` | one value per run of the note window, named with the process number and `explorernote.exe`, holding the program's path and graphics details | the AMD graphics driver, for every program that draws with DirectX. It keeps a rolling list: 38 values after the Phase 3 checks, 52 naming the app after Phase 4 | after: not foreseen. Left alone, since they are the driver's own records |
| Registry values | `HKCU\Software\Classes\Local Settings\Software\Microsoft\Windows\Shell\MuiCache` | `FriendlyAppName` and `ApplicationCompany` for the debug build's `ExplorerNote.exe` | Windows, the first time the debug build was started through the shell. Foreseen for the installed app in the table above | after, for the debug build. Removed together with the app's own entries in Phase 6 |
| Folders | `C:\ProgramData\Microsoft\Windows\WER\ReportArchive\AppCrash_ExplorerNote.exe_*` | ten crash reports | Windows Error Reporting, when the debug build crashed: on 2026-12-26 seven times while Phase 3 was being fixed (three opening a note, four closing one), and once in Phase 4, when the motion check kept moving a note that had closed; on 2026-12-27 twice, when the first run of the log checks forced an error in a timer and in a pipe command and found that such an error ends the app with no handler called (section 5.8). Since then a forced error is logged and the debug build carries on, so it makes no report | after: not foreseen. Kept, as Windows' own records. Windows Error Reporting may send such reports to Microsoft, depending on this machine's diagnostic data setting |
| System setting | Windows' animation setting (`SPI_SETCLIENTAREAANIMATION`, shown in Settings as Animation effects) | turned off for a few seconds, then back to what it was | `tests/WindowChecks/Run-MotionChecks.ps1`, from Phase 4 on, to check that the note drops its effects when the setting changes while it is open. The change is made without `SPIF_UPDATEINIFILE`, so it lives in memory only and is never written to the user profile; the script restores the earlier value in a `finally` block, and signing out would restore it too. After each change the script sends `WM_SETTINGCHANGE` for this setting to every top-level window, the announcement Windows makes itself when the setting is saved, so open programs read the value again | before |
| Folder | `%USERPROFILE%\.templateengine\` | `packages\`, empty, and `dotnetcli\11.0.101\`, the SDK's template cache | `packages\` by the SDK during the first build on 2026-12-26, `dotnetcli\` by the one `dotnet new sln` in Phase 2 | after: neither was foreseen. Found by checking the user profile after `dotnet new`. No more `dotnet new` commands are planned; project files are written by hand |
| File | `%APPDATA%\NuGet\NuGet.Config` | NuGet's default settings, pointing at nuget.org | NuGet, at the first restore | before |
| Folders | `%LOCALAPPDATA%\NuGet\v3-cache\`, `%LOCALAPPDATA%\NuGet\plugins-cache\` | NuGet's download caches | NuGet, at the first restore | before |

### Development registration, Phase 5

`ExplorerNote.exe --register`, run from the debug build in Phase 5, writes the same `.xnote` and `ExplorerNote.Note` keys as the install rows above, with `<app path>` being the debug build's folder in this repository and the icon `note.ico` beside it. It writes no `Run` value and no `Uninstall` key; those come with `--install` in Phase 6. `ExplorerNote.exe --unregister` removes the keys again, with every entry Windows added for the type. The registration stays in place after Phase 5 so the owner can try notes by hand. `Run-InstallChecks.ps1` removes it for its run and puts it back at the end. Running the app also creates `%LOCALAPPDATA%\ExplorerNote\settings.json` from the second row of the table above.

After install and after uninstall the app calls the documented association-changed notification, so icons and the Type column refresh without restarting Explorer.

Uninstall never touches a note. Afterward notes are files with a visible `.xnote` extension and a blank icon. Double-clicking one asks which program to open it with; Notepad reads it as plain text. The README says so.

## 7. Tests

| Area | Test | Runs by itself | Needs the owner |
| --- | --- | --- | --- |
| Names | `NOTE: text` becomes `#NOTE - text.xnote` | yes | |
| Names | Each forbidden character maps as section 5.2 says | yes | |
| Names | Empty title becomes `New Note`; a title of only spaces and dots too | yes | |
| Names | `CON`, `com1`, `Nul` with an empty prefix gain `_`; with `#` they do not | yes | |
| Names | A title that already starts with the prefix is not doubled | yes | |
| Names | A path that would exceed 259 characters is shortened from the title's end | yes | |
| Names | A taken name gets ` (2)`, a taken ` (2)` gets ` (3)` | yes | |
| Names | Title read back from `#Title.xnote`, `Title.xnote` and `#.xnote` | yes | |
| Files | Create refuses an existing path | yes | |
| Files | Save writes through a temporary file, and a save interrupted partway leaves the old file whole and no temporary file behind after the next open | yes, by killing a fake writer mid-write | |
| Files | A body with accents and emoji comes back byte for byte | yes | |
| Files | Rename onto a taken name is refused; case-only rename succeeds | yes | |
| Files | Invalid UTF-8 opens read-only with a warning | yes | |
| Sorting | `StrCmpLogicalW` orders the test names; `#` versus `!` recorded | yes | |
| Sorting | The real Explorer window shows the same order | | yes |
| Window | Each maximize route does nothing | the requests themselves, sent to the window | the keys and a real drag |
| Window | Text left alone for the autosave delay is on disk after the process is killed | yes, with a script | |
| Window | Save into a read-only folder keeps the note open with a reason | yes, with a script | |
| Window | Esc and a click outside save and close; Alt+Tab does not | yes, in Windows Sandbox with real keys and clicks | |
| Window | A click outside closes the note only while it is the active window: after Alt+Tab, a click on the desktop or on another window leaves it open, and its taskbar button brings it forward | yes, in Windows Sandbox with real clicks | |
| Window | Opened by double-click or Enter, with the app running or not, and with the mouse moving as it opens, the note is the front window and typed text lands in it | yes, in Windows Sandbox with real clicks and keys | |
| Window | The window answers with its icon, big and small, and the taskbar shows the sticky note | yes, in Windows Sandbox with a picture of the taskbar, and in `Run-WindowChecks.ps1` | how it looks |
| Movement | Lift, tilt both ways, straighten when held still, settle, read from the screen against a white backdrop | yes, with a script | how it feels |
| Movement | Frames while dragging: 60 a second, at most one over 33.4 milliseconds | yes, with a script | |
| Movement | The setting turned off while the note is held drops the effects at once; picked up with it off, no effects; back on, effects return | yes, with a script | the Settings app's own switch |
| Movement | Dragging never closes the note | yes, in Windows Sandbox with a real drag that ends outside the note | |
| Explorer | The file type registers under HKEY_CURRENT_USER and a double-click opens the note in the running app | yes, with a script | |
| Explorer | One note at a time: the same note comes forward, another one closes the first after saving | yes, with a script | |
| Explorer | Renamed, changed or deleted by another program while open | yes, with a script | |
| Explorer | The hotkey is held only while File Explorer is active | yes, with a script, by trying to register the same keys | pressing the keys |
| Explorer | A new note lands in the active tab of the active window and opens its name; the prefix returns after a rename, with no dialog | yes, with a script | |
| Rename | Nine ways to end the rename, four times each, with real typing: no dialog of File Explorer's from the press until three seconds after, and the right final name | yes, in Windows Sandbox | |
| Rename | The name opens for typing soon after the press, and the final name shows in File Explorer's list | yes, in Windows Sandbox | |
| Explorer | A read-only folder, This PC and a zip folder create nothing and say why | yes, with a script | the notification itself |
| Explorer | The desktop, a network share, a OneDrive folder, the Open and Save dialogs of other programs | | yes |
| Hotkey | Does nothing outside Explorer and the keys reach that program | yes, in Windows Sandbox with real keys | |
| Hotkey | Lands in the active tab with two windows and several tabs open | yes, in Windows Sandbox with real keys | |
| Hotkey | This PC, a zip folder and a read-only folder create nothing and say why, and the next press in a folder works | yes, in Windows Sandbox with real keys | the notification itself |
| Hotkey | Held again within a second when File Explorer comes back without a foreground event, and kept when an event names a note that stays behind | yes, in Windows Sandbox, and the rules in `HotkeyHolder` by unit tests | |
| Hotkey | A File Explorer that does not answer: no note, a notification, and the next press works | yes, in Windows Sandbox, by suspending File Explorer's threads | |
| Hotkey | A soak of 100 presses across two windows, two tabs and three folders, each making exactly one note in the right folder | yes, in Windows Sandbox | |
| App | An error in a timer, a pipe command, a file watcher or a window message is logged and the app carries on | yes, with a script and the debug build's `--fault` | |
| Install | Registry export before install matches export after uninstall | yes, with a script | |
| Install | Installs without administrator rights, the installed app opens and saves a note, uninstall leaves the note as plain text | yes, with a script | |
| Install | After uninstall, the note opens in Notepad | | yes |
| Install | Settings > Apps lists Explorer Note and its Uninstall button works | the entry, with a script | the button |
| Install | The check scripts in `tests/WindowChecks` leave an installed copy as they found it: running, owning the file type, its settings byte for byte | yes, in Windows Sandbox with the app installed there | |
| Install | The running app works in its own folder: the folder it was installed from can be deleted, and a note's folder can be renamed after a double-click started the app | yes, in Windows Sandbox | |
| Docs | `README.md` from Install to a first note, step by step, each "you should see" checked | yes, in Windows Sandbox, except Download, Build the app folder and Open in Terminal | the steps the Sandbox cannot walk |
| Sorting | Ways to hide the prefix, each with the order a real File Explorer window shows (experiment G) | yes, in Windows Sandbox | |
| Preview | Each case in section 5.6 shows in the pane | | yes |
| Log | A start line and a stop line, each with the version | yes, with a script | |
| Version | The installed program's product version, the Installed apps entry and page, About from the tray menu, and the log's start line read `1.0.0-alpha.0.0.0`, the log with the commit beside it | yes, in Windows Sandbox | |
| Log | An error in a timer, in a pipe command and in a file watcher is in the log with its stack, and Windows makes no crash report of it | yes, with a script and the debug build's `--fault` | |
| Log | A release build writes its start line in `%LOCALAPPDATA%\ExplorerNote` | yes, in Windows Sandbox | |

Phase 2 result, 2026-12-26: `dotnet test --solution ExplorerNote.slnx` runs 109 test cases in `tests/ExplorerNote.Core.Tests`, and all 109 passed on each of three runs in a row. They cover every row above under Names, Files and Sorting marked `runs by itself`. For the invalid UTF-8 row, the library reports the problem and the warning text; keeping the note read-only until an edit is the window's job, in Phase 3. The interrupted save is tested twice: a save that fails partway inside the process, and a helper process that the test ends while it is 4096 bytes into the temporary file, after which the old note is byte for byte the same and the next open removes the leftover file.

The tests also cover cases the list above did not name:

- `COM¹`, `LPT9`, `CON.notes`, and names that are not reserved, such as `COM0` and `CONSOLE`
- a byte order mark dropped on read
- reading a note while another program has it open for writing
- a file of someone else's at the temporary path, which is left alone while the save is refused with its name
- a note deleted while open, which the next save recreates, and a note deleted in the middle of a save, whose new text still lands under its name
- a read-only note, and a folder the user may not create files in, both refused with a reason and the note unchanged
- the prefix returning after a rename in File Explorer, with ` (2)` when the name is taken
- shortening that never splits an emoji, and the 255 character limit on a single name

The first run had one failure, a real bug: a byte order mark at the start of a file was not dropped, because the check compared against an encoder set up to have no mark. It now compares against the three bytes themselves.

Phase 3 result, 2026-12-26: `tests/WindowChecks/Run-WindowChecks.ps1` opens real note windows and checks them without simulated keys or mouse input: text is read and set through UI Automation, maximize and resize requests are sent to the window itself, and a scratch folder is made read-only by denying the right to create files in it. Since the last fix, the checks ran six times with no crash. Five runs passed 26 of 26. One failed a single check, the paper color read from the screen, because the note had opened behind another window; the script now brings the note forward before reading the screen. The list of what a person must try by hand is at the end of `tests/WindowChecks/result.md`.

Problems found and fixed on the way:

- The window failed to open twice: a color it used was defined where the resize grip could not see it, and subscribing to the newer high contrast notification fails in a desktop app.
- The cursor started in the title instead of the text, because focus was set before the window's content had loaded.
- Closing right after the title changed crashed the program: a step queued by the title change ran after the window was gone. Queued steps now do nothing once the note is closing, and the checks now require exit code 0 on every close.

Phase 6 result, 2026-12-27: `tests/WindowChecks/Run-InstallChecks.ps1` removes the development registration, exports every registry entry of section 6, installs the published app with `--install`, uses it, uninstalls it with `--uninstall`, and exports again. 13 of 13 passed, twice. The export after uninstall matched the export before install, line for line, and the export after install showed exactly the entries section 6 lists, including the four Windows added by itself. The check ran without administrator rights. It does not open the note in Notepad afterward, because Notepad would open it as a tab in any Notepad window the owner has open; that is a hand check. It checks instead that the note is unchanged plain UTF-8 text and that `.xnote` is no longer registered.

The full automated list, run once more together in Phase 6: Core tests 109 of 109; window checks 26 of 26; File Explorer checks 25 of 25; motion checks 20, 19 and 20 of 20 in three runs, the one miss being two frames of 33.4 and 33.5 milliseconds against a limit of one over 33.4; install checks 13 of 13. No crash. Two check script faults turned up and were fixed: the window checks picked another of the app's top-level windows once the app had more than one, and the File Explorer checks looked for the registry entry Windows keeps for the tray icon, which Windows writes some time after the icon appears; they now read Windows' own answer to adding the icon.

Phase 5 result, 2026-12-27: `tests/WindowChecks/Run-ExplorerChecks.ps1` runs the app in the background and checks it with File Explorer, without simulated keys or mouse input. A double-click is the shell's open command for the file, which is what a double-click runs; the hotkey's action is `ExplorerNote.exe --new-note`; whether the app holds the hotkey is read by trying to register the same keys, which Windows refuses while the app holds them; tabs are added through UI Automation and the rename box gets its text and its Enter or Esc through messages posted to it, as in experiment A. The last run passed 25 of 25. Earlier runs failed checks that need a particular window in front, when someone using the computer brought another window forward; the checks now open a new File Explorer window, which comes to the front by itself, where they need one in front. `Run-WindowChecks.ps1` passes 26 of 26 with the app now staying in the background after its note closes, and `Run-MotionChecks.ps1` 20 of 20.

What Phase 5 found and fixed on the way:

- A zip folder counts as part of the file system and reports the zip file as its path; the app tried to create the note and gave a misleading reason. It now recognises the path as a file.
- After a conflict, the note's message saying where the other version went was cleared by the save that followed it. The save now runs first.
- Clicks by someone using the computer closed notes during the checks. The debug log showed real clicks in other programs. Debug builds started by the check scripts now ignore clicks outside; a real click outside is on the owner's list of hand checks, and the log from these runs shows it closing the note as designed.

Phase 4 result, 2026-12-26: `tests/WindowChecks/Run-MotionChecks.ps1` starts the debug build with `--motion-check`, which drags its own note along a set path through the same start, move and end calls a real pointer makes, in front of a plain white window, and reads the paper's size, tilt and shadow from the screen. No input is simulated. The last four runs passed 20 of 20. Typical figures: lifted 1.029 of full size, tilt 2.0 to 2.5 degrees each way at about 785 device-independent pixels a second (the motion code had set 2.3 to 2.4), straight again when held still, back to exactly full size and the rest shadow when let go, the lifted shadow not cut off by the 40 pixel margin, and frames 16.5 milliseconds on average. One monitor, at 125 percent, so the two-monitor case did not apply.

What Phase 4 ran into:

- Clicks by someone using the computer closed the note mid-check, which the log showed to be a real click in another program. The check now ignores clicks outside while it runs.
- An in-memory change of the animation setting reaches no window; see section 5.5.
- Frame timing depends on what else the computer is doing. In 2 of 11 runs the drag with effects averaged 18 and 24 milliseconds a frame; the other runs averaged 16.5.
- TODO: two misses in 11 runs whose cause is not known. Once, the first drag of a run showed no lift or tilt on the screen, although the note had read the setting as on, had lifted, and had set a tilt. Once, after the setting came back on, the paper read 1.28 times its size, about the width of the whole window, for the last two measurements. Neither happened again in the eight full runs since, in Phases 4, 5 and 6. The captures saved during the first miss showed the note drawn at rest, centered, while it was being moved. Phase 6 runs the motion check again, and the owner's hand check of a real drag covers it too.

Log checks, 2026-12-27: `tests/WindowChecks/Run-LogChecks.ps1` runs the debug build in the background, with no window and no simulated input. Since only one copy runs per user, it asks an installed copy that is running to quit with its own `--quit` first, and starts it again with `--background` at the end. The baseline before the log was built: the build had no warnings, and the unit tests passed 109 of 109.

- First run, 4 of 7. The start and stop lines were there. An error forced in a file watcher's callback was logged with its stack by .NET's handler for unhandled errors. An error forced in a timer, and one forced while a pipe command was handled, ended the app with nothing in the log and a crash report each: neither WinUI's `UnhandledException` nor .NET's handler was called. Both run as work queued on the window thread's dispatcher queue, which ends the process itself, the same way as the eight earlier crashes in `CoreMessagingXP.dll` and `Microsoft.UI.Xaml.dll` (exception code `0xc000027b`). This is why `Guard` exists (section 5.8).
- With every queued piece of work and every timer run through `Guard`, 7 of 7: each of the three errors is in the log with its stack before the app ends, the installed copy runs again afterward, and Windows made no new crash report.

Windows Sandbox probe, 2026-12-27: `tests/SandboxChecks/Start-SandboxCheck.ps1 -Check Probe` publishes the app, starts Windows Sandbox with networking and the shared clipboard off, and runs `inside/Probe.ps1` there. Four runs; the last one's table is `tests/SandboxChecks/probe-result.md`, and every run's raw results and app log are kept under `tests/SandboxChecks/results/`, out of git. What they showed:

- Starting the Sandbox, Windows may first try to update it. In the first run the update failed, with error 0x80080008, and the Sandbox asked whether to send feedback about it; it was answered No, and the script now answers No by itself. The first two runs got the classic Sandbox, the last two the updated one. The two draw their window from different programs, `WindowsSandboxClient` and `WindowsSandboxRemoteSession`, and the script handles both.
- Inside, the checks run as `WDAGUtilityAccount`, a member of Administrators, elevated. So installing without administrator rights cannot be shown in the Sandbox and stays a check on the development machine.
- Smart App Control is on inside the Sandbox, and it refused to start the app, which is not signed. With Smart App Control turned off inside that Sandbox only, as it is on the development machine, the app starts. The same refusal would meet anyone who runs an unsigned build with Smart App Control on.
- The release build writes its start line, with its version, to `%LOCALAPPDATA%\ExplorerNote\explorer-note.log`.
- A hotkey registered from a script fired on every set of keys sent with `SendInput`, 3 of 3 each time, and keys typed into File Explorer's rename box renamed the file, in every run that reached them: with the Sandbox window the active window on the host, with it minimized, and with another program's window active on the host. Once, in the second run, when the classic Sandbox's window became the active window on the host by itself, `SendInput` inside took no keys for the rest of the run, about 15 seconds; the checks recorded the refusal and failed.
- The script cannot put a window of its own in front of the Sandbox window: Windows did not let it take the front.
- The app's real hotkey made a note with its name open for typing in 5 of 6 presses (the reproduction that followed is section 11, experiment F). The miss, in the third run, matches the fault the hotkey has shown in use: File Explorer became active at 02:37:16 and the hotkey was registered; it was released at 02:37:21 when another window became active; then a new File Explorer window opened and was confirmed as the active window, but no registration followed, and the press made nothing. In the fourth run the same steps registered the hotkey 30 milliseconds after the new window became active.

The hotkey gate, 2026-12-27, in Windows Sandbox with the build that reads the window in front (section 5.7). `tests/SandboxChecks/inside/HotkeyGate.ps1` pressed real keys and clicked for real, with the detailed log on, and did not wait for the Sandbox's start-up console, so its first presses met experiment F's way 1. Unit tests first: `tests/ExplorerNote.App.Tests` passes 25 of 25, among them way 1 and way 2 played through `HotkeyHolder`, and the time limit with a call that hangs; the Core tests still pass 109 of 109. `Run-LogChecks.ps1` passes 8 of 8: an error forced in a timer, a pipe command, a file watcher and a window message is logged with its stack, and each time the app is still running a second later and quits cleanly.

- The first gate run found every press making no note: with the calls into File Explorer on threads of COM's multithreaded apartment, each view answered no window for its tab, so no tab matched. The calls moved to a thread of their own in a single-threaded apartment (section 5.7). A second run, on that build, was cut short by the check script, which read a window title with two tabs wrongly; everything it did run passed.
- The third run met the gate. 138 presses in File Explorer each made exactly one note, in the folder of the active tab: 5 in the first seconds of the session; 1 with a note left behind File Explorer, way 2 (9 more times the note came to the front, so there was nothing to test); 20 after coming back from a key recorder, Properties, a delete confirmation and Windows' Open with window; 9 in a normal folder after This PC, a zip folder and a read-only folder; 3 after File Explorer answered again; and a soak of 100 across two windows, two tabs and three folders, with Alt+Tab, a tab switch and Properties mixed in and a title typed each time (39, 36 and 25 to the three folders). 29 presses elsewhere made no note: in the key recorder, which got Ctrl+Shift+Alt+N each time, in the dialogs and the Open with window, and in This PC, the zip folder and the read-only folder, which each gave a reason in the log and a notification. With all of File Explorer's threads suspended, a press logged `File Explorer did not answer within 3 seconds` three seconds later, made no note, and the next press, once File Explorer answered again, made one, 3 of 3. The app's process was the same from start to end and its log had no error line. Over 414 changes of the active window, the app's idea of it was never wrong 300 milliseconds after a change; three times the 200 millisecond check found a window the events had not told of.
- Experiment F's scenarios, run again on that build: three folders in a row, a title typed each time, with way 1 at the start, 30 of 30; every route back to File Explorer, 110 of 110; two first installs, 10 of 10 presses in old and new windows, and the double-clicked note no longer left the app believing it in front; hand checks 33 to 36 and 41 passed, 29 of 29, and 32 passed 2 of 3, the third note made but its name not opened for typing in time, as below; the app's process was the same from start to end of each run, with no error line. Across these runs the app never believed something else was in front while File Explorer was, against 155, 44 and 15 seconds in experiment F.
- Left for the rename (section 5.7): in the soak, 20 of 100 new notes did not have their name opened for typing in time, so no title was typed, and the app's own rename found no file 18 times. Both are the faults found with R4 in experiment F. Each of those presses still made its one note.

The rename, 2026-12-27, in Windows Sandbox. First `tests/SandboxChecks/inside/RenameProbe.ps1` measured File Explorer alone, with the app installed and then quit: the rename box is a standard edit box (a `CtrlNotifySink`'s child in a folder window, the desktop list's child on the desktop), and `EM_SETSEL` selects just the part after the prefix; File Explorer's own rename onto a taken name asks `There is already a file with the same name in this location.`; its rename lands 18 to 52 milliseconds after Enter and its box closes 63 to 95 milliseconds after; a second rename made 30 milliseconds or more after File Explorer's never brought the message, in the 18 tries where it was made (in the other 17 the probe's typed title did not reach the box, so File Explorer renamed nothing); and after that bare rename the view did not show the new name two seconds later, 18 of 18. Section 5.7 has what the app does with that.

Then `tests/SandboxChecks/inside/Rename.ps1`, with real typing and the detailed log on, four rounds of nine variants: Enter; a click elsewhere to finish; Esc; Enter with the name unchanged; Ctrl+A then a title; a title already taken; a title typed with its own `#`; the desktop; a second tab. A thread of the check looked every 10 milliseconds for any window of class `#32770` that File Explorer owns, from each press until three seconds after the title was finished.

- 36 of 36 with no dialog and the right final name: `#` and the title, `#Taken 1 (2)` for a taken title, `#Own 1` and not `##Own 1`, and the placeholder kept after Esc and after Enter with the name unchanged. File Explorer's list showed the final name in 32 of 32 tries in a folder window. The app's own rename never failed to find its file, against 18 times in the Phase 3 soak, and no new note's name failed to open for typing, against 20 in 100. The hotkey made a note at every one of the 37 presses; the same process ran from start to end, with no error line.
- The name opened for typing 59 to 631 milliseconds after the press, 127 at the median, now that the shell is told about the new file. Before, in the Phase 3 gate run, it opened 29 to 1619 milliseconds after the press, 1084 at the median, over 118 notes.
- Keys typed before the name is open still go astray. With the title typed the instant the hotkey was pressed, 4 of 4 times the letters went to File Explorer's file list, which picks a file by its first letters, and the Enter that followed opened the file it had picked, twice a note. A person typing after a four-key press is rarely that quick, but it is listed for `TODO.md`.
- The lookup of the newest note without the prefix, for a placeholder that is gone with no rename seen, did not run: no variant made the placeholder vanish that way. It is built and not proven.
- `tests/WindowChecks/Run-ExplorerChecks.ps1`'s prefix check now also fails if File Explorer shows any dialog from the title until three seconds after the prefix is back. It was changed and not run: the script is not safe on the development machine until Phase 8 makes it so.

The note window, 2026-12-27, in Windows Sandbox. `tests/SandboxChecks/inside/NoteWindow.ps1` clicked and typed for real, with the detailed log on. The last run passed 68 of 68, and the one before it, without the tries with the mouse moving, 57 of 57. The build has no warnings, and the unit tests pass, 109 of 109 and 25 of 25.

- In front: by double-click with the app running, 20 of 20; with Enter in File Explorer, 10 of 10; by double-click with the mouse moving through the opening, 10 of 10; by double-click with the app not running, 5 of 5. Each time the note was the front window and text typed at once landed in it, against 29 of 31 notes opened with Enter left behind File Explorer in experiment F. With the app running, the note showed 553 to 1835 milliseconds after the double-click, 793 at the median, the slowest being the first note after the install; with Enter, 697 to 1114; with the app not running, 1344 to 1547. Section 5.8 has which call took the front.
- Focus before closing, 10 of 10: the note, active when it opened, stayed open after Alt+Tab, after a click on the desktop and after a click on another window; a click on its taskbar button brought it forward and it stayed open; then, active again, a click on the other window closed it after saving, and the click reached that window. In experiment F that taskbar click closed the note 10 of 10.
- On the way: the hook was first installed only while the note was active, on WinUI's activation event, and in Windows Sandbox that event came seconds late or not at all, so the hook saw no press; it was dropped for the check at the moment of the press (section 5.4). One run failed the focus check's last step 10 times because the script's click outside landed on the note itself; the script now clicks a point of the other window that the note does not cover.
- A drag that ended outside the note left it open, 5 of 5.
- The window answers both icon requests, big and small, and the taskbar button shows the sticky note; the picture is kept with the run's results, out of git. In experiment F the window answered no icon at all. `note.ico` now holds 16, 20, 24, 30, 32, 36, 40, 48, 64 and 256 pixels.
- The hotkey with a note open behind File Explorer, then after it closed: 3 of 3, each press making its note with its name open for typing. The hotkey gate, run again on this build: 137 presses in File Explorer, each making exactly one note in the right folder; 29 elsewhere, none making a note; 100 titles typed and given; the same process from start to end. These three runs had no error line in the log.
- `tests/WindowChecks/Run-WindowChecks.ps1` gained a check that the window answers with its icon, big and small. It was not run: the script is not safe on the development machine until Phase 8.
- An open note putting a deleted file back (R5 case 4) did not happen in Phase 2's reproduction, so that behavior is unchanged.

The README and the working folder, 2026-12-27, in Windows Sandbox. `tests/SandboxChecks/inside/ReadmeWalk.ps1` follows `README.md` as a person would, from Install to a first note, and checks each thing the README says will be seen.

- Not walked: Download, since the Sandbox has no network and no git; Build the app folder, since it has no .NET SDK, so the published app folder stands in; and Open in Terminal, since the Sandbox has no Windows Terminal, which puts that entry on the menu. The right-click on an empty spot, right of the file names, did bring up the folder's menu. The way the README now gives for a menu without the entry, `powershell` typed into File Explorer's address bar, opened Windows PowerShell working in the app folder. Keys typed into a new console reach it but start nothing in the Sandbox, as `FirstInstall.ps1` found, so the install command ran in Windows PowerShell started in the app folder.
- Walked, all as written on the last run: the message, `Explorer Note is installed and running. In a File Explorer folder, press Ctrl+Shift+Alt+N to add a note.`, with its OK button; the tray icon; the files in `%LOCALAPPDATA%\Programs\ExplorerNote`; deleting the folder installed from; `#New Note` with its whole name selected; `Groceries` and Enter giving `#Groceries` with no dialog; Esc keeping `#New Note`; the double-clicked note in front, around the double-click point, with the cursor in its text; the text on disk two seconds after the last key; a click outside closing it. No error line.
- The walk found two things. A new note was listed at the bottom of a folder sorted by name, `apple.txt, Budget.txt, Zebra.txt, #Groceries`, and first after a refresh; experiment G saw the same for every prefix. The README now says so. And the folder installed from could not be deleted: "The process cannot access the file because it is being used by another process."
- `tests/SandboxChecks/inside/WorkingFolder.ps1` then read the running app's current folder from its process parameters. Installed from the app folder by Windows PowerShell working there, the app worked in that folder, which could not be deleted until the app quit. Started by a double-clicked note, the app worked in the note's folder, which could not be renamed until the app quit, and the app runs until sign-out. Both fixed as section 5.8 says; run again, the app worked in its install folder both times, the app folder was deleted, and the note's folder was renamed. A console left open in the app folder holds it too, so the README asks for the terminal to be closed first.
- Every heading link in `README.md` lands, checked against the anchors GitHub makes from the headings.

The version, 2026-12-27. Built with `1.0.0-alpha.0.0.0` in `Directory.Build.props`, the program read, through Windows' own file version reader, product version `1.0.0-alpha.0.0.0`, file version `1.0.0.0`, and the numeric file and product versions `1.0.0.0`; `ExplorerNote.Core.dll` read the same product version. Then `tests/SandboxChecks/inside/Versions.ps1`, in Windows Sandbox, installed the published app and read the version where people see it, 7 of 7 on its last run: the installed program's product version; the Installed apps entry, `DisplayVersion` `1.0.0-alpha.0.0.0`, and the Settings app's Installed apps page, which shows `Explorer Note`, `1.0.0-alpha.0.0.0` and the date; About, opened from the tray menu with the message Windows sends when the icon is selected and chosen with the menu's own arrow keys, `Explorer Note 1.0.0-alpha.0.0.0`; and the log's start line, `start: Explorer Note 1.0.0-alpha.0.0.0, commit ` and the 40 characters of the commit. Before the change, About and the entry took the first three numbers of the assembly version, which for this version would have read `1.0.0`. The first three runs failed on faults of the script: it asked Windows for the app's hidden window by class with an empty title instead of none, and then found no menu items through UI Automation, which reads nothing inside this menu.
The final run, 2026-12-27, from a clean build: every `bin` and `obj` folder and both published folders were deleted, then the solution built with no warnings, and the unit tests passed, 109 of 109 and 25 of 25. The release build was published once, to `artifacts\ExplorerNote`; every Windows Sandbox check below ran against that folder, and it is the one installed on the development machine.

- Windows Sandbox: the hotkey gate, 186 of 186, with 137 presses in File Explorer each making exactly one note in the right folder, 29 presses elsewhere making none, 100 titles typed and given, the same process from start to end and no error line; the rename, 40 of 40; the note window, 68 of 68; the README walk, 11 of 11; the working folder, 3 of 3; the version, 7 of 7; experiment F's scenarios after the start-up console, 36 of 36 and 20 of 20; and four first installs by `README.md`'s steps, three of them 11 of 11. The fourth passed 10 of 11: its comparison of window changes with the app's log counted from three seconds after the install command, and that time the install's own message came four seconds after it, before the app had started and could log anything. The comparison now starts at the app's start line, and both runs since passed.
- The scripts in `tests/WindowChecks` were made safe for a machine where the app is installed. Through `InstalledCopy.ps1`, the window and Explorer checks ask an installed copy that is running to quit with its own `--quit` and start it again at the end, also after an error, as the log checks already did; the Explorer checks give the note file type back to it and put `settings.json` back byte for byte. `Run-InstallChecks.ps1` stops unless it is run with `-ReplaceInstalled`, and puts back the development registration only if there was one. `tests/SandboxChecks/inside/WindowChecks.ps1` ran the window, motion, Explorer and log checks in Windows Sandbox with the app installed and running there, twice: after each script the installed copy was running, owned the file type and had its settings byte for byte, 8 of 8. There the log checks passed 8 of 8 both times and the window checks 27 of 27, then 26 of 27, the cursor once not in the text as the note opened. The motion check's frames averaged 30 milliseconds there, though Microsoft's page on configuring Windows Sandbox says it has the graphics card by default, and one Explorer check, a second File Explorer window coming to the front by itself, failed both times there.
- So the window, motion and Explorer checks also ran on the development machine's own desktop, at level 3, with no input simulated, once the screen was found unlocked and no Sandbox running: window checks 27 of 27, File Explorer checks 25 of 25, motion checks 19, 20 and 20 of 20. The miss was two frames over 33.4 milliseconds against a limit of one, at 16.5 milliseconds a frame on average, as in Phase 4. After each script the installed copy was running, owned the file type and had its settings byte for byte.
- Install, on the development machine, at level 2: `Run-InstallChecks.ps1 -ReplaceInstalled`, without administrator rights, 13 of 13. It quit and uninstalled the owner's 0.1.0, keeping `settings.json`, installed the published build, opened and saved a note with it, and uninstalled it; the export after uninstall matched the one before install, 14 lines, the log files now among them. Then the published build was installed with `--install --quiet`. It runs; its product version and the Installed apps entry read `1.0.0-alpha.0.0.0`; the note file type and the start with Windows point at it; its log has a start line with the version and the commit and no error line; and `settings.json` is unchanged byte for byte.

## 8. Risks

Riskiest first. Each has the Phase 1 experiment that tests it and the fallback if the experiment fails.

| # | Risk | Experiment | Fallback |
| --- | --- | --- | --- |
| 1 | Finding the active tab's folder and starting rename mode through Explorer's documented objects may not work on Windows 11 tabs, or the new file may not be visible in time | A: two windows, several tabs each, both ways of creating | Create the file, select it, and tell the user to press F2. Or rely on the `New` menu entry, which the owner already chose as an extra in question 8, as the only way in |
| 2 | WinUI 3 may not draw a borderless, see-through window with a tilting paper and soft shadow smoothly | E: borderless see-through window with a dragged, tilting rectangle; frame timing measured | Build the note window in WPF and keep the rest. Or drop the transparent margin: an opaque rounded window with lift and shadow drawn inside it, no tilt |
| 3 | The hidden extension or the icon may not behave per user, or Explorer may show the extension with `File name extensions` on | B: register under HKCU with `NeverShowExt` and a placeholder icon | Windows' own `.lnk` and `.url` types hide their extensions this way, so failure is unlikely. If it fails, show the extension and change the plan's wording |
| 4 | Windows' text previewer may not pick up a new extension marked as text, or may mangle UTF-8 without a byte order mark or emoji | D: register a test extension as text and try every case | Write with a byte order mark if that alone fixes it. Otherwise a small preview handler of our own, after asking the owner |
| 5 | `#` may not sort where expected, or `!` may beat it | C: real names in a real Explorer window plus `StrCmpLogicalW` | Change the default prefix, since it is a setting |
| 6 | Registering the hotkey only while Explorer is active may miss the first keypress right after switching | A, as a side check | A low-level keyboard hook that passes every key through except the hotkey while Explorer is active, which is what PowerToys does |
| 7 | The .NET 11 SDK and Windows App SDK tooling may not build cleanly on this machine | Setup step of Phase 1 | Fall back to the .NET 10 SDK already compatible with the installed runtime, and note the difference from PowerToys |

Outcome after Phase 1, by risk number:

1. Resolved. The active tab is found by Z order and rename mode starts through the view's select call, in front or behind other windows. Both creation routes work. See section 11, A.
2. Resolved. WinUI 3 runs the see-through, tilting window at 60 frames per second with no slow frame. See section 11, E.
3. Resolved. The extension stays hidden with extensions switched on, the icon shows at both sizes, nothing asked for elevation. See section 11, B.
4. Resolved. Windows' own previewer shows every case, with no byte order mark needed. See section 11, D.
5. Resolved. `#` sorts below `!` and above everything else tested; the default stays. See section 11, C.
6. Built in Phase 5 as planned, with the foreground event and RegisterHotKey. Whether the first keypress right after switching to File Explorer is caught needs real keys, so it is on the owner's list of hand checks. Then experiment F found the real risk to be the foreground event itself: it was missing for some changes and named a window that never came to the front for others, and the hotkey stayed released while File Explorer was in front for up to two and a half minutes. Resolved without the fallback: the app now decides from the window really in front, read at each event and every 200 milliseconds (section 5.7). A press right after Alt+Tab into File Explorer made a note 10 of 10 in experiment F.
7. Resolved. The .NET 11 SDK 11.0.101 built the WinUI 3 probe with Windows App SDK 2.7.2 and WinUIEx 2.9.3, the versions PowerToys pins, with no warnings, from the command line alone.

## 9. Build Order

| Phase | What done means |
| --- | --- |
| 1 Small experiments | Tools installed, `git init` done with a `.gitignore` that re-includes what the global excludes hide. Every experiment in section 8 has a written result in section 11. Every registry entry and scratch file the experiments made is removed |
| 2 Note files | `ExplorerNote.Core` builds and every test in section 7 marked `runs by itself` under Names and Files passes. Done 2026-12-26: 109 of 109 |
| 3 Sticky note window | The window shows the note in the chosen look, saves on the autosave delay, click outside and Esc, renames from the title, refuses to maximize by every route, and reports failed saves. Done 2026-12-26 for everything a script can check: 26 of 26 window checks pass. The keyboard and mouse routes wait for the owner |
| 4 Movement | Lift, tilt and settle measured as smooth, all off when Windows animations are off, and dragging never closes. Done 2026-12-26 for everything a script can check: 20 of 20 motion checks pass, with two unexplained misses noted in section 7. How a real drag feels, and that it never closes the note, wait for the owner |
| 5 Hotkey and Explorer | The file type is registered for development, the hotkey creates a note in the active tab and starts rename mode, the prefix returns, and every row of the places table behaves as written. Done 2026-12-27 for everything a script can check: 25 of 25 File Explorer checks pass. The keys themselves, the desktop, network and OneDrive folders, and other programs' Open and Save dialogs wait for the owner |
| 6 Install, uninstall, tests | `--install` and `--uninstall` leave matching registry exports, notes survive uninstall, every test in section 7 is run, and `README.md` exists. Done 2026-12-27: install checks 13 of 13 with matching exports, every automated test run, `README.md` written. Opening a note in Notepad after uninstall, and the Settings > Apps button, wait for the owner |
| 7 PowerToys instructions | `docs/POWERTOYS-SUBMISSION.md` exists, is ignored by git, and every unknown in it is a visible `TODO:`. Done 2026-12-27: written from both official pages as they read that day; `git check-ignore` names this repository's `.gitignore`; three `TODO:` questions for the PowerToys team. It also records that PowerToys closed a similar File Explorer idea, #30279, as out of scope, so the proposal answers that |

## 10. Tools to Install

Found on this machine on 2026-12-26: no .NET SDK, Visual Studio Community 2026 version 18.11 with the C++ desktop workload only, git 2.56.0, GitHub CLI 2.103.3, winget 1.30.320, Windows App Runtime 2.x present.

| Tool | Exact name | Version | How | Why |
| --- | --- | --- | --- | --- |
| .NET SDK | Microsoft .NET SDK 11.0, winget id `Microsoft.DotNet.SDK.11` | 11.0.101, the version PowerToys pins | `winget install --id Microsoft.DotNet.SDK.11 --exact` | Builds everything. Without it no C# compiles |
| Visual Studio workload | `.NET desktop development`, id `Microsoft.VisualStudio.Workload.ManagedDesktop` | Whatever Visual Studio 2026 18.11 ships | Visual Studio Installer, Modify, or `setup.exe modify --add Microsoft.VisualStudio.Workload.ManagedDesktop` | Debugging and designer support for C# |
| Visual Studio component | `Windows App SDK C# Templates`, id `Microsoft.VisualStudio.Component.WindowsAppSdkSupport.CSharp` | Same | Same installer, `--add Microsoft.VisualStudio.Component.WindowsAppSdkSupport.CSharp` | WinUI 3 project support. PowerToys' own `.vsconfig` lists it |

The Visual Studio Installer asks for administrator rights. That is the tool install, not the app; the app itself never does.

Status on 2026-12-26: all three are installed, each after the owner's yes in the decisions file. The SDK came through `winget`, which asked Windows for administrator rights by itself. The Visual Studio Installer refused to run its `--passive` mode without administrator rights (exit code 5007, "Commands with --quiet or --passive should be run elevated from the beginning"), changed nothing, and succeeded when started elevated with the same arguments. `vswhere` now reports both the workload and the component on Visual Studio 18.11.3.

The .NET SDK alone builds and runs the project from the command line with `dotnet build`. The Visual Studio pieces add debugging.

## 11. Experiment Results

Experiments A to E ran on 2026-12-26 on the machine described in section 10; F and G ran on 2026-12-27 in Windows Sandbox, and their own entries say how. A to D and the WPF half of E used PowerShell and the registry only, before the .NET SDK was installed. The WinUI 3 half of E ran after the install, as a small C# program. The scripts and their raw results are under `experiments/`, one folder per experiment, with a shared helper in `experiments/shared/`. Every registry entry and scratch file they created was removed afterward; a registry snapshot taken before the first experiment and one taken after the cleanup are identical.

### A: the active tab, a new note, rename mode

**Tried.** Two Explorer windows with two tabs each, all on scratch folders. Tabs were added through Explorer's own `Add New Tab` button by UI Automation and sent to their folders with the window object's documented `Navigate2` call. Each tab was selected in turn and the script asked which tab was active. Then it created an empty `#New Note.xnote` in the active tab's folder, asked the view to select it in edit mode, and ended the rename in four ways by posting messages to the rename box itself: a new name and Enter, a new name and Esc, Enter alone, and a name that collides once the prefix returns. A first run that simulated keystrokes was discarded, because simulated keystrokes go to whatever window is in front; the second run touches only its own windows. Also tried: Windows' own `New` menu handler for the type, the desktop view, This PC and the Recycle Bin in a tab, and a folder with write access denied.

**Happened.**

- Every tab reports as visible, so visibility cannot tell tabs apart. The active tab is the `ShellTabWindowClass` child that comes first in Z order under the Explorer window. This was right in four out of four switches.
- The view listed the new file about one second after it was created: 376 to 1061 milliseconds over six tries. Until then the select call reports the item as missing.
- Select with the edit flag opened the rename box with the whole name selected and no extension shown, even while the Explorer window was behind another window.
- Enter with the name `Groceries` produced `Groceries.xnote`: Explorer keeps the hidden extension. The folder watcher reported one rename event. A plain rename then gave `#Groceries.xnote`.
- Esc, and Enter with the name unchanged, closed the box with no rename event and left `#New Note 2.xnote` and `#New Note 3.xnote` as they were.
- A second `Groceries` while `#Groceries.xnote` existed produced `Groceries.xnote` again, so the step that adds the prefix must handle a taken name.
- Windows' `New` menu handler, initialized on the folder and given the active view as its site, created `New Explorer Note (experiment).xnote` and opened the rename box by itself. Without the site it created the file and started no rename.
- The desktop view is reachable through `ShellWindows.FindWindowSW` with the desktop flag and reports the desktop folder as a normal path. No file was created there.
- This PC and the Recycle Bin report a GUID path and `IsFileSystem` false, and the window's `LocationURL` is empty for both.
- Creating a file in a folder with write access denied threw `UnauthorizedAccessException` and left nothing behind.

**Means for the design.** Section 5.7 now says: active tab by Z order, polling for up to three seconds, rename end detected by the box closing plus the watcher, prefix collision handled with ` (2)`. Both creation routes work. The hotkey creates the file itself so that the placeholder already carries the prefix; the `New` menu entry stays as the mouse route, where Windows runs the rename on its own.

**Evidence.** `experiments/a-active-tab-rename/result-run2.md` for the final run, `result.md` for the discarded first run, and a capture of the window in rename mode in the same folder, kept out of git because it shows this machine's folder names.

### B: hidden extension and icon

**Tried.** Registered `.xnote` and the ProgID `ExplorerNote.Experiment` under `HKCU\Software\Classes` with `NeverShowExt`, a generated placeholder icon with 16, 32, 48 and 256 pixel frames, and a stub opener that logs its arguments. Explorer's `File name extensions` option was on. The process was not elevated.

**Happened.**

- The shell's display name for `#Test note.xnote` is `#Test note`; for a `.txt` beside it, `Plain text.txt`. The Explorer view and a window capture agree.
- Type column: `Explorer Note (experiment)`. The icon at 16 and 32 pixels is the yellow placeholder.
- The item's default verb, which is what a double-click runs, started the stub with the full path of the note.
- A rename through the shell object kept the extension, and experiment A showed the same for an in-place rename.
- Windows added on its own: `Explorer\FileExts\.xnote` with empty `OpenWithList` and `OpenWithProgids` subkeys, a `MuiCache` value for the stub, and an `ApplicationAssociationToasts` value named `ExplorerNote.Experiment_.xnote`. Section 6 now lists all three for the app as well.
- The preview handler association already resolved to Windows' text previewer, which experiment D then confirmed in use.

**Means for the design.** Per-user registration works as planned. No wording changed. One registry row was added to section 6.

**Evidence.** `experiments/b-hidden-extension/result.md`, with icon and window captures in the same folder, not in git.

### C: sort order

**Tried.** Sixteen files and two folders whose names start with `#`, `!`, `_`, `.`, `(`, `[`, `@`, digits and letters, in a scratch folder. An Explorer window sorted by name ascending, read back through the view's own item order, compared with `StrCmpLogicalW`.

**Happened.** Folders first, whatever their names. Then the files in this order:

1. `!bang.txt`
2. `# spaced hash.txt`
3. `#2 second hash.txt`
4. `#hash note.txt`
5. `(paren.txt`
6. `.dot.txt`
7. `@at.txt`
8. `[bracket.txt`
9. `_underscore.txt`
10. `1digit.txt`
11. `9digit.txt`
12. `10digit.txt`
13. `apple.txt`
14. `lower.txt`
15. `Upper.txt`
16. `Zebra.txt`

`StrCmpLogicalW` gives the identical order. `!` sorts before `#`. `#` sorts before every other tested character, including `_`, `.`, `(`, `[`, `@` and digits.

**Means for the design.** `#` keeps the default. A user who wants notes above files that start with `!` can set the prefix to `!`. The automated sort tests use `StrCmpLogicalW`, which matched the real window exactly.

**Evidence.** `experiments/c-sort-order/result.md`.

### D: preview pane

**Tried.** With `.xnote` registered as in B, with `PerceivedType` text and `Content Type` text/plain, eight notes in a scratch folder: empty, accents, emoji, a 2000 character line, 400 lines, UTF-8 with a byte order mark, LF line endings, CRLF line endings, plus a `.txt` for comparison. Each was selected in an Explorer window with the preview pane on, and the text shown in the pane was read back through UI Automation and compared with the file. Then one note was selected while another program held it open, in four sharing modes.

**Happened.**

- The association query names `{1531d583-8375-4d3f-b5fb-d23bbd169f22}`, `Windows TXT Previewer`, served by `shell32.dll`. The pane's previewer window belonged to `prevhost.exe` and was a `RICHEDIT50W` control. For the `.txt` the previewer window belonged to `PowerToys.MonacoPreviewHandler`. The note was drawn by Windows' own previewer and not by PowerToys.
- All eight notes matched their files character for character once line endings were normalized. The byte order mark was not shown. Emoji render as monochrome glyphs in that previewer. The long line wraps and the long note scrolls.
- Held open by a reader that allows shared reading and writing: still shown. Held open by a writer, in any sharing mode including full sharing: the pane showed nothing.

**Means for the design.** No byte order mark. CRLF line endings. No custom preview handler. The note window must never keep a write handle open: it reads and closes when it opens, and writes through the temporary file only at save time. Sections 5.1, 5.3 and 5.6 say so.

**Evidence.** `experiments/d-preview-pane/result.md` and a contact sheet of the pane for every case in the same folder, not in git.

### E: a see-through window that tilts

**Tried.** The same window twice, once per toolkit: a 280 by 280 pale yellow paper with a soft drop shadow, inside a 40 pixel transparent margin, with no frame. For four seconds, on every frame, the window moved along a circle while the paper scaled up 3 percent, tilted up to 3 degrees with the motion, and its shadow grew, then settled for the last 200 milliseconds. Each frame's time was taken from the toolkit's own once-per-frame event on the main thread, the harder path, since the app will run its lift and tilt on the compositor instead.

- WPF: a window with `AllowsTransparency`, timed from the moment it loaded, so its startup frames count.
- WinUI 3: a window made see-through the way PowerToys' shared `TransparentWindow` does it (section 3), with a composition drop shadow, built with the .NET 11 SDK against Windows App SDK 2.7.2 and WinUIEx 2.9.3. It rested for 700 milliseconds before the four timed seconds, so its startup frames do not count. During the rest, a screen capture of the window's rectangle was compared with one taken just before the window appeared.

**Happened.**

| | WPF | WinUI 3 |
| --- | --- | --- |
| Frames | 239 | 240 |
| Average frame time | 16.75 ms, 59.7 per second | 16.67 ms, 60.0 per second |
| 95th percentile | 18.2 ms | 16.82 ms |
| Worst frame | 82.66 ms | 17.57 ms |
| Frames over 33.4 ms, two screen refreshes | 2, both at startup | 0 |

- The WinUI 3 window's margin was truly see-through: all 256 sampled pixels in its four corners matched what was behind the window before it appeared. The paper's center read exactly `#FFF5B8`.
- The soft shadow is drawn and blends with what is behind: over a white window behind the note's left edge, the ten pixels beside the paper fade from `#FBFBFB` to `#F0F0F0`.
- The screen was at 125 percent scaling, and the window sized itself correctly to 450 by 450 physical pixels for 360 by 360 at 100 percent.
- The Visual Studio components were not needed for any of this; the SDK alone built and ran it.

**Means for the design.** WinUI 3 stays the toolkit, and the WPF fallback is not needed. The note window copies the PowerToys recipe for a see-through window. The startup frames are left for Phase 4 to measure, where the real window's lift starts on a click rather than at launch.

**Evidence.** `experiments/e-transparent-window/result-wpf.md` and `result-winui.md`. The WinUI 3 probe is `experiments/e-transparent-window/winui/`, run by `Run-WinUI.ps1`. A capture of the window at rest is in the same folder, kept out of git because it shows what was on this machine's screen behind the note.

### F: what the owner saw, reproduced

**Tried.** On 2026-12-27, in Windows Sandbox (section 7, the probe), with the release build `0.1.0+25f172a` and `"detailedLog": true`. The app was installed with `--install --quiet`, or, for the first-install runs, by `README.md`'s steps. A script pressed real keys and clicked for real, and polled the active window every 50 milliseconds beside the app's log; `tests/SandboxChecks/Compare-FrontLog.ps1` rebuilds from the log which window the app believed was active and sets it beside the poll. The scripts are `tests/SandboxChecks/inside/Hotkey.ps1`, `Notes.ps1` and `FirstInstall.ps1`, with `HotkeyAgain.ps1` and `NotesAgain.ps1` for the parts the first full runs could not show. Each scenario ran 10 times unless said otherwise. Every run's results, app log and poll are under `tests/SandboxChecks/results/`, out of git; the latest run of each script is in `tests/SandboxChecks/<script>-result.md`.

**R5, the hotkey stops making notes: reproduced, two ways, each seen in both the log and the poll.**

1. A window that takes the front for a moment and goes. About a second after the first File Explorer window of a session opened, a console window of the Sandbox's own `rgnupdt` program appeared and was gone again 50 to 70 milliseconds later. The app handled the foreground event for the console and let the hotkey go. The poll then showed File Explorer in front again, but no foreground event for it reached the app. In two sessions the app held no hotkey for 155 and 154 seconds, until the next change of the active window, and every one of 30 presses in each session made nothing and left no line in the log. In a third session the same console came while a title was being typed: the event for File Explorer did come that time, but the console had taken the typed title and the Enter that followed opened the note instead. The probe's third run (section 7) missed a new File Explorer window the same way.
2. A note window that does not come to the front. A note opened with Enter in File Explorer stayed behind it in 29 of 31 tries in the `Notes` session, and so did 1 of 10 opened by double-click. For each of these 30 Windows still sent the app a foreground event naming the note, so the app let the hotkey go while File Explorer stayed in front, until the next real change: 1 to 6 seconds in the checks, which moved on at once, and 44 seconds once. In every one of the 10 first-install runs a double-clicked note stayed behind File Explorer the same way, and the app believed it in front for about 15 seconds, until the check closed it. Both presses made in File Explorer in that state made no note.

Every other way back to File Explorer brought the hotkey back, 10 of 10 each: the Rename message of R4 closing, Properties closing, the delete confirmation closing, Windows' Open with window closing, a note window closing, Alt+Tab, File Explorer's taskbar button, minimizing it and then its taskbar button, a new window and then closing it, a new tab and then closing it, and File Explorer restarting. In the new tab, which shows Home, the press made no note and said why, as designed. In every session the app's process was the same from start to end and its log had no error line.

**R5 case 1: the window is Windows' Open with picker.** Opening a file whose type has no program brings up `OpenWith.exe -Embedding`, a window of class `Open With`; the owner's screenshot shows the picker's `Search in Microsoft Store` link with the ring it shows while it looks for apps. It is Windows' own, not a PowerToys tool. Closing it brought the hotkey back 10 of 10. In 10 first installs by `README.md`'s steps it never appeared. In 9 the only new window in the minute after the install was the terminal; in one, Windows' text input host and a frame window of File Explorer appeared 28 seconds after the install, and the hotkey worked afterward. A double-clicked note brought only the note window and Windows' text input host. What opened it on the owner's machine is not known. Way 1 above shows how a window that closes can leave the hotkey dead.

**R5 case 2: not reproduced once the hotkey was alive.** In two sessions way 1 had left the hotkey dead before the first press, and all 60 presses made nothing. A third session first waited for the Sandbox's console to come and go and went to the desktop and back with Win+D; then ten rounds of three folders made all 30 notes, each named with its typed title.

**R5 case 3: not reproduced.** In 10 first-install sessions, presses in a window opened after the install, in each of two windows open before it, in the new one again, and in it once more after a note had been opened and closed made a note, 50 of 50.

**R5 case 4: not reproduced in 20 tries.** A note open in front, or open behind File Explorer, deleted there, stayed deleted after it closed, 10 of 10 each. Not tried: typing in a note after its file was deleted, when the next save puts the file back by design (section 5.4). The variant with the note closed could not be judged: the script's Delete key removed nothing in 20 tries, for a reason not found.

**R4, the Rename message: reproduced every time a title reached the rename box after the hotkey, 54 of 54.** In one more try the console of way 1 took the title first. The cause, measured in 7 tries with a watcher of the check's own: File Explorer renamed the note 3 to 21 milliseconds after Enter, and the app's rename, which adds the prefix back, followed 0 to 4 milliseconds after File Explorer's. File Explorer, still finishing its own rename, no longer finds the name it gave and shows `The file or folder does not exist.` The message came 52 to 144 milliseconds after the app's rename, in 12 more cases timed from the log and the poll. The note ended with its prefix every time.

Two more faults came with it. When the next note was made in the same folder within about a second, it took the same placeholder name, `#New Note`, and File Explorer did not list it within the app's three seconds: its name never opened for typing, and the notification said to press F2. That happened after 4 of the 5 messages in one folder in the settled run, and 14 times in the first full session. And the watcher a new note starts lives 60 seconds and acts on any rename of its placeholder name, so a later note with the same name within the minute had its rename handled twice; the second time logged `The note was not found.`, for 9 of 12 names.

**R6, no taskbar icon: reproduced.** Asked for its icon, big or small, the note window answers none, and its window class has none; the taskbar shows Windows' plain program icon. Its taskbar button is named after the program, `ExplorerNote`, not the note.

**R7, a note opens behind: reproduced.** With the app running, notes opened with Enter stayed behind File Explorer 29 times in 31 (way 2 above), and notes opened by double-click came to the front 9 times in 10 in the `Notes` session but stayed behind in all 10 first-install runs, where each was the first note that copy of the app opened. With the app not running, 3 of 5 double-clicked notes came to the front; one never opened within 10 seconds and nothing started, as the log shows, so the double-click may have missed the note; one was not run. A note took 450 to 1053 milliseconds to show with the app running, and 1309 to 1566 with it not running.

**R9, a click on the note's taskbar button closes it: reproduced, 10 of 10.** With the note behind File Explorer, the mouse hook saw the press on a window of the taskbar's process, outside the app's own windows, and closed the note after saving it.

**The first plan's hand checks, with real keys.** 32: 2 of 3 titled notes were named `#` and the title, shown with no extension and the type `Explorer Note`; in the third the name did not open for typing within three seconds and the notification said to press F2. 33: Alt+Tab into File Explorer and an immediate press made a note 10 of 10, once with that same notification. 34: in another program the press made no note and the program got Ctrl+Shift+Alt+N, 10 of 10. 35: on the desktop a note appeared 3 of 3; its name was seen open for typing once. 36: in This PC no note, and the notification `Open a folder first.` was handed to Windows, 3 of 3. 41: in another program's Save dialog nothing came from Explorer Note, 3 of 3.

**The leads, as of this experiment.**

1. Confirmed: the app follows events and never looks again. Ways 1 and 2 above.
2. Still open. Every notification the app gave was taken by Windows; whether Windows showed it was not checked.
3. Still open. No press reached the app while another window was in front: the keys are not held then. The reverse mistake was seen, the app believing File Explorer was in front for 50 to 250 milliseconds while a dialog was, but no press fell in such a moment.
4. Still open. No stall of the window thread was seen; nothing measured it directly.
5. Confirmed in section 7 for work queued on the window thread. Not seen in use: no error line and no change of process in any session.
6. The window is Windows' Open with picker. What opened it on the owner's machine is still open.
7. Not reproduced, 10 sessions.
8. Ruled out for the routes tried: deleting an open note in front or behind did not bring its file back, 20 of 20.

**Means for the design.** The hotkey must not depend on being told about every change of the active window (section 5.7). The prefix must not be added while File Explorer is still renaming, and a placeholder's watcher must act only on its own note (section 5.7, the rename). A note must come to the front when it opens, and a click outside must close it only when it is the active window (section 5.4).

### G: hiding the prefix

**Tried.** On 2026-12-27, in Windows Sandbox, with File Explorer alone: the app installed, so notes have their type and hidden extension, then asked to quit. `tests/SandboxChecks/inside/HidePrefix.ps1`, run three times, the first two cut short by faults of the script, with the same results wherever they overlapped; the last run's table is `tests/SandboxChecks/hideprefix-result.md`, and its pictures are with the run's results, out of git. Orders are read as experiment C read them, from a real File Explorer window sorted by name, through the view's own item order, and set beside `StrCmpLogicalW`. Three ideas, and the app itself with the best one:

1. A prefix that draws nothing or nearly nothing. 18 notes named `<prefix>zz <code>`, one for each of `#`, `!`, a space, and 15 characters that draw little or nothing, beside the files `!bang`, `#hash`, `(paren`, `0zero`, `_under`, `apple` and `Zebra`. For each: where it sorts, how much wider it makes a name in File Explorer's list font (Segoe UI 9 pt, measured with Windows' own text drawing), whether that font has a glyph for it, and how a console listing shows it.
2. A shown name from `desktop.ini`. Microsoft documents `SHSetLocalizedName`, which gives a file a shown name from a string in a program's resources; it writes a `[LocalizedFileNames]` entry into the folder's `desktop.ini`. A note got one that way, with a string from `shell32.dll`, and another got a plain text entry in the same section, `zz plain`. Then each was renamed, once in File Explorer and once by a program, as the app renames.
3. Sorting by type, which File Explorer offers for any folder, to keep notes together with no prefix at all.

**Happened.**

- File Explorer and `StrCmpLogicalW` gave the same order. Seven of the characters sort before `!`: a space, the Mongolian vowel separator (U+180E), the ideographic space (U+3000), the no-break space (U+00A0), the figure space (U+2007), the hair space (U+200A) and the zero width space (U+200B), in that order. The others sort after `Zebra`, at the end: the soft hyphen, the zero width non-joiner and joiner, the word joiner, U+FEFF, the Braille blank and the three Hangul fillers.
- Of the seven, only the zero width space draws nothing: 0 pixels, and the list font has its glyph. The picture shows `zz 200B` flush with the other names. The spaces leave a gap of 2 to 8 pixels, and U+180E and U+3000, which the font lacks, draw a box.
- A console listing, `dir /b`, showed every name as it is, in UTF-8, the Sandbox console's code page; it lists in the file system's own order, which puts the zero width space notes after every name that starts with a letter.
- `SHSetLocalizedName` returned `S_OK`. It created `desktop.ini` as a hidden system file and made the folder read-only, the folder attribute that tells File Explorer to read `desktop.ini`. The plain text entry worked as well: File Explorer showed `zz plain` for `#zz plain.xnote`.
- File Explorer sorts by the shown name. `#zz plain` shown as `zz plain` moved to the end, after `Zebra.txt`; the one shown as `Documents` sat between `apple.txt` and `mm middle.txt`. Hiding the prefix this way gives up the very place it buys.
- Renamed in File Explorer, the rename box held the shown name, `zz plain`; typing `yy typed` over it renamed the file to `yy typed.xnote`, without its `#`, and left the old entry in `desktop.ini`. Renamed by a program, the entry no longer matched, so File Explorer showed the real name, `#zz api moved`, and the stale entry stayed.
- Sorted by type, the notes stood together, `Groceries` and `Recipes` as `Explorer Note`, between a CSV file and a PNG image: grouped, not first.
- The app, with `"prefix": "\u200b"` in `settings.json`, JSON's way of writing the zero width space, and no change to its code: three presses of the hotkey, each title typed, made `Groceries`, `Budget` and `Zoo trip`, each name starting with U+200B, with no dialog. In File Explorer they read `Budget`, `Groceries` and `Zoo trip`, with nothing in front. After a refresh they sorted first, above `!bang.txt`, `#hash.txt` and `#Old note`. Before it, all three were at the bottom of the list: File Explorer adds a new item at the end of a sorted list and sorts it in at the next refresh, whatever its prefix; `#` notes did the same in this run's first round.
- Anything else Microsoft documents for a file's shown name runs code inside File Explorer, such as a property handler or a namespace extension, which section 1 rules out. Not tried.

**Means for the design.** The app does not change, and `#` stays the default, as the owner decided. A shown name from `desktop.ini` fails all three tests: the note loses its place, a rename loses the shown name and leaves a stale entry, and it needs a hidden file in every folder with notes and changes the folder's attributes. The zero width space passes all three: it sorts notes above everything else, survives a rename because the app adds it back as it adds `#`, and needs no other file; a user can set it today in the settings. Its costs: it cannot be typed, except as `\u200b` in the settings; a note and a file of the same name without it look identical; a console lists such notes last, not first; and git shows such names quoted, with the bytes in octal, as `core.quotePath` documents for any name with bytes above 0x80. Not tried: File Explorer's search and type-to-select with such names, OneDrive and zip files. Decision 53 asks the owner which default to keep.

**Evidence.** `tests/SandboxChecks/hideprefix-result.md`; the pictures `g-prefix.png`, `g-localized-before.png`, `g-localized-after.png`, `g-type.png`, `g-app.png` and `g-app-refreshed.png` with the run's results, out of git.