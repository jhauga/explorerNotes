# Explorer Note: Plan

Written 2026-12-26. The owner answered the ten questions in section 2 the same day and chose the recommended option everywhere, and approved this file as a whole on 2026-12-26. Where this file and the prompt that produced it disagree about design, this file wins.

## 1. Summary

Explorer Note puts sticky notes in Windows File Explorer.

A note is a small text file with its own icon and a hidden extension. It looks like a sticky note in a folder, not like a document. You use it like this:

1. In File Explorer, press Ctrl+Shift+Alt+N.
2. A new note appears in the folder you are looking at. Its name is already selected, so you type a title and press Enter.
3. Double-click the note. A small sticky note window opens, showing the title in bold on the first line, then an empty line, then the cursor. Type whatever you want.
4. Click anywhere outside the note, or press Esc. The note saves and closes.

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
  ExplorerNote.slnx                  Visual Studio solution
  global.json                        the .NET SDK version, pinned as PowerToys pins it, and the test runner
  Directory.Build.props              target framework and warning settings, copied from PowerToys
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
      Window/                        the sticky note window, its click-outside watcher, its movement (NoteMotion), and a
                                     debug-only motion check
      Shell/                         talks to Explorer: active tab, create and rename
      Hotkey/                        hears the hotkey only while Explorer is active
      Registration/                  file type, start with Windows, uninstall entry
      Settings/                      the JSON settings file
      Tray/                          notification area icon and menu
      Strings/en-us/Resources.resw   every piece of text the user sees
  tests/
    ExplorerNote.Core.Tests/         automated tests for the Core library
    ExplorerNote.Core.FakeWriter/    a helper the tests end partway through a save
    WindowChecks/                    scripts that drive the real app: Run-WindowChecks.ps1, Run-MotionChecks.ps1,
                                     Run-ExplorerChecks.ps1 and Run-InstallChecks.ps1, with their latest results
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

**Closing**: a mouse button pressed outside the window closes it, after the same save and rename a press of Esc runs. It is detected by Windows' documented low-level mouse hook, which sees every press without changing it, so the click still reaches what was clicked. A press on any window of the app's own process counts as inside: the note, its see-through margin, and menus it opens, such as the right-click menu in the text. Dragging never closes: a drag starts inside the window, and only presses are watched, not releases. Alt+Tab and other focus loss without a click leave the note open. A close from outside, such as Alt+F4 or the taskbar's Close, follows the same rules.

The note stays in the taskbar and in Alt+Tab, labeled with its title, so a note left open behind other windows can be found again. PowerToys' own overlays hide from both, but they close themselves; a note does not.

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

- The hotkey is registered with Windows' `RegisterHotKey` only while a File Explorer window (class `CabinetWClass`) or the desktop (`Progman` or `WorkerW`), owned by `explorer.exe`, is the active window, and released the moment anything else becomes active. Windows' documented foreground event (`SetWinEventHook` with `EVENT_SYSTEM_FOREGROUND`) drives the switch. Outside File Explorer the keys reach whatever program is active, untouched. If another program already holds the combination, a notification says so once.
- `ExplorerNote.exe --new-note` does what the hotkey does, in the File Explorer window that is active or was active last. The tray menu's `New note here` does the same.
- Default Ctrl+Shift+Alt+N, read from settings.
- Where the new note goes: the app lists Explorer's open folder views through the documented `ShellWindows` object and keeps the entries whose window is the active window. On Windows 11 one window holds several tabs and each tab is its own entry in that list. The active tab is the entry whose tab window (class `ShellTabWindowClass`) comes first in Z order among the window's children. Experiment A confirmed this on every switch and showed that visibility flags do not tell tabs apart, since every tab reports as visible. The folder path comes from that entry's view.
- Rename mode: after creating the file, the app asks the same view to select the new item and put it in edit mode, through the view's documented select-item call with the edit flag. The view lists a new file about one second after it is created (experiment A measured 0.4 to 1.1 seconds), so the app asks every 50 milliseconds for up to three seconds. Edit mode opens even when the Explorer window is not in front.
- Second way, confirmed in experiment A: Windows' own `New` menu handler, initialized on the folder and given the active view as its site, creates the file and starts the rename by itself. The hotkey does not use it, because the file it creates has a fixed name with no prefix. It is what runs when the user clicks `New > Explorer Note` with the mouse, and Windows handles that rename alone.
- A note made through `New > Explorer Note` gets Windows' own name, `New Explorer Note`, and Windows runs its rename without telling the app, so such a note has no prefix unless the user types one.
- Detecting the end of the rename: a file watcher on the folder. A rename event with the new name means finished; the app then adds the prefix if the new name lacks it. The rename box closing with no rename event means cancelled or unchanged; experiment A saw no event for Esc and none for Enter with the name untouched. No event within 60 seconds also counts as cancelled. In both cases the file keeps its placeholder name, which already has the prefix. If adding the prefix would collide with an existing file, the app appends ` (2)` and so on; experiment A produced exactly this case by typing a title twice.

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

- One background process per user. It is started by Windows at sign-in, as the owner chose in question 9, or by double-clicking a note, and keeps running after its note closes so the hotkey keeps working, until `Quit`. The first copy holds a named mutex and listens on a named pipe that only the same user can open (`PipeOptions.CurrentUserOnly`). A second copy, such as the one Windows starts for a double-clicked note, passes its command through the pipe, lets the first copy bring the note to the front with `AllowSetForegroundWindow`, and ends.
- Command line: a note's path opens it; no arguments or `--background` runs in the background; `--new-note` acts like the hotkey; `--quit` ends the running copy; `--register` and `--unregister` add and remove the file type for development (section 6); `--install` and `--uninstall` install the app for the current user and remove it (section 6), with `--quiet`, `--keep-settings` and `--remove-settings`.
- The published app is self-contained: about 530 files and 243 MB, since it carries its own .NET runtime and Windows App SDK, so nothing else needs installing. `--install` copies it from the folder it runs in.
- The tray icon menu holds `New note here` (acts like the hotkey), `Open settings file` (opens it with whatever program opens `.txt` files), `About`, `Quit`. The tray icon is put back if File Explorer restarts.
- Settings: `%LOCALAPPDATA%\ExplorerNote\settings.json`, created with defaults on first run and read again whenever it changes. Fields: `prefix`, `hotkey`, `startWithWindows`. The paper color is the owner's choice from question 3 and has no setting in the first version. A field that cannot be used, such as a prefix with a character Windows refuses or an unknown key combination, falls back to its default with a notification. PowerToys stores module settings as JSON under `%LOCALAPPDATA%\Microsoft\PowerToys\<module>\settings.json`, so the shape carries over.
- Logs: none in release builds, decided in Phase 6. The app's notifications and the note's own messages tell the user what went wrong, and a log folder would be one more thing left on the machine. Debug builds write `debug.log` and `crash.log` beside the program, in the build output folder. Every log line goes through one call, `DebugLog.Write`, so the PowerToys version can send it to PowerToys' own `Logger` in `src/common/ManagedCommon`, which every managed module there uses.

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

## 6. Install and Uninstall

Everything created outside this repository is listed here before it is created. The app's `--install` switch writes the entries, `--uninstall` removes them. Experiments in Phase 1 use the same list with a test extension and remove their entries when they end.

| Kind | Path | Value | Created by | Removed by |
| --- | --- | --- | --- | --- |
| Folder | `%LOCALAPPDATA%\Programs\ExplorerNote\` | the app's files | `--install`, run from the published app folder, copies that folder here; run from here, it copies nothing | not by `--uninstall`, which runs from this folder and cannot delete it; uninstall says so and names the folder for the owner to delete |
| Folder | `%LOCALAPPDATA%\ExplorerNote\` | `settings.json` | first run | `--uninstall` asks whether to keep the settings; `--keep-settings` or `--remove-settings` answers ahead. Removing deletes `settings.json`, then the folder only if nothing else is in it |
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
| Folders | `C:\ProgramData\Microsoft\Windows\WER\ReportArchive\AppCrash_ExplorerNote.exe_*` | eight crash reports | Windows Error Reporting, when the debug build crashed on 2026-12-26: seven times while Phase 3 was being fixed (three opening a note, four closing one), and once in Phase 4, when the motion check kept moving a note that had closed | after: not foreseen. Kept, as Windows' own records. Windows Error Reporting may send such reports to Microsoft, depending on this machine's diagnostic data setting |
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
| Window | Esc and a click outside save and close; Alt+Tab does not | | yes |
| Movement | Lift, tilt both ways, straighten when held still, settle, read from the screen against a white backdrop | yes, with a script | how it feels |
| Movement | Frames while dragging: 60 a second, at most one over 33.4 milliseconds | yes, with a script | |
| Movement | The setting turned off while the note is held drops the effects at once; picked up with it off, no effects; back on, effects return | yes, with a script | the Settings app's own switch |
| Movement | Dragging never closes the note | | yes |
| Explorer | The file type registers under HKEY_CURRENT_USER and a double-click opens the note in the running app | yes, with a script | |
| Explorer | One note at a time: the same note comes forward, another one closes the first after saving | yes, with a script | |
| Explorer | Renamed, changed or deleted by another program while open | yes, with a script | |
| Explorer | The hotkey is held only while File Explorer is active | yes, with a script, by trying to register the same keys | pressing the keys |
| Explorer | A new note lands in the active tab of the active window and opens its name; the prefix returns after a rename | yes, with a script | |
| Explorer | A read-only folder, This PC and a zip folder create nothing and say why | yes, with a script | the notification itself |
| Explorer | The desktop, a network share, a OneDrive folder, the Open and Save dialogs of other programs | | yes |
| Hotkey | Does nothing outside Explorer and the keys reach that program | | yes |
| Hotkey | Lands in the active tab with two windows and several tabs open | | yes |
| Hotkey | This PC and a read-only folder create nothing and say why | | yes |
| Install | Registry export before install matches export after uninstall | yes, with a script | |
| Install | Installs without administrator rights, the installed app opens and saves a note, uninstall leaves the note as plain text | yes, with a script | |
| Install | After uninstall, the note opens in Notepad | | yes |
| Install | Settings > Apps lists Explorer Note and its Uninstall button works | the entry, with a script | the button |
| Preview | Each case in section 5.6 shows in the pane | | yes |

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
6. Built in Phase 5 as planned, with the foreground event and RegisterHotKey. Whether the first keypress right after switching to File Explorer is caught needs real keys, so it is on the owner's list of hand checks.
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

All five experiments ran on 2026-12-26 on the machine described in section 10. A to D and the WPF half of E used PowerShell and the registry only, before the .NET SDK was installed. The WinUI 3 half of E ran after the install, as a small C# program. The scripts and their raw results are under `experiments/`, one folder per experiment, with a shared helper in `experiments/shared/`. Every registry entry and scratch file they created was removed afterward; a registry snapshot taken before the first experiment and one taken after the cleanup are identical.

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
