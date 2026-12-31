# TODO

## Current

- [ ] Keys typed before a new note's name opens for typing go to File Explorer's file list,
  and the Enter after them opens whatever it picked. Keep those keys for the name, or open
  it sooner, and check it in Windows Sandbox with the title typed the instant the hotkey is
  pressed
  - From: Hotkey and Rename
- [ ] A new note is listed at the bottom of a folder sorted by name until the folder is
  refreshed. Try telling the shell that the folder changed once the prefix is back, and
  check in Windows Sandbox that the note sorts into place with no F5
  - From: Hotkey and Rename
- [ ] Prove the lookup that finds a new note when its placeholder name is gone and no
  rename of it was seen: make that happen in a Sandbox check, and confirm the note gets
  its prefix and that a note made before the press is never touched
  - From: Hotkey and Rename

## Hotkey and Rename

The moments right after the key press: the new note, its name opening for a title, and
the prefix coming back. The hotkey itself passed its gate in Windows Sandbox, 137 of 137
presses in File Explorer. What is left here changes how the app behaves, so it is a patch
version update, from `1.0.0-alpha.0.0.1` to `1.0.0-alpha.0.0.2`. Its three items were
queued into `## Current` on 2026-12-27.

## The Prefix

Hiding the `#` at the start of every note's name, from experiment G in `PLAN.md` section
11. A zero width space (U+200B) as the prefix draws nothing, keeps notes above every other
file once the folder is refreshed, and survives a rename, and the app already takes it as
a setting. Its costs are in the same section. Making it the default changes what new notes
are named, a minor version update, from `1.0.0-alpha.0.0.1` to `1.0.0-alpha.0.1.0`.
Keeping `#`, with or without a note in `README.md`, changes no code and applies no version
update.

- [ ] Owner: choose the default prefix: keep `#`; make the zero width space the default
  for new installs, with notes already made keeping their `#`; or keep `#` and have
  `README.md` say how to set the zero width space
- [ ] Check, with a zero width space as the prefix, File Explorer's search and its
  type-to-select in the file list, and a note in a OneDrive folder and in a zip file
- [ ] Carry out the owner's choice of prefix

## Owner Decisions

Choices that are the owner's, each with its default in place. Recording a choice changes
nothing. Carrying out one that differs from its default changes how the app behaves, a
patch version update, from `1.0.0-alpha.0.0.1` to `1.0.0-alpha.0.0.2`.

- [ ] Owner: a press on an open note's own taskbar button while the note is the active
  window: it closes the note, as now, or it does nothing
- [ ] Owner: a note that opens in front: it is a normal window afterward, as now, or it
  stays above other windows while it is open
- [ ] Owner: the log: always on, with every step only when `detailedLog` is on, as now, or
  no log file at all unless it is switched on
- [ ] Owner: the rule that keeps `docs/POWERTOYS-SUBMISSION.md` out of git: in
  `.gitignore`, as now, or in `.git/info/exclude`, which git never shares
- [ ] Owner: if this folder ever joins the list of the tool that keeps this file up to date,
  decide whether a versions rule holds its releases back. Nothing is written before then

## Hand Checks

What only a person at the real desktop can confirm: the rows of `PLAN.md` section 7 marked
for the owner, and what Windows Sandbox could not show. They change no code and apply no
version update.

- [ ] Owner: the note window by hand. Win+Up, Win+Left, Win+Right, Win+Z and a drag to each
  screen edge never change its size; Esc and a click outside save and close; Alt+Tab keeps
  it open; the right-click menu in the text; Enter, Up and Down between title and text; a
  two-line paste into the title keeps the first line; the corner grip's limits; the look
- [ ] Owner: the movement by hand. The lift, tilt and settle feel smooth, and turning
  Animation effects off in Settings turns them off, also while a note is open
- [ ] Owner: File Explorer by hand. The desktop, a network share or a OneDrive folder, other
  programs' Open and Save dialogs, File name extensions turned on, the preview pane, and
  each item of the tray menu
- [ ] Owner: the sticky note icon in Alt+Tab and in Installed apps
- [ ] Owner: `README.md` on a real computer: Download, Build the app folder and Open in
  Terminal, which Windows Sandbox could not walk; then the Uninstall button in Installed
  apps, and a note opened in Notepad afterward
- [ ] Owner: if Windows' Open with window appears by itself after an install, note what was
  opened just before it. The hotkey once stopped after such a window, and what opened it is
  not known

## Checks

The automated checks. A change to test code runs, so this section is a patch version
update, from `1.0.0-alpha.0.0.1` to `1.0.0-alpha.0.0.2`.

- [ ] Find the cause of the motion check's two misses in 11 runs, in `PLAN.md` section 7:
  once the first drag showed no lift or tilt on the screen, and once the paper read 1.28
  times its size

## Release and Download

Publishing a version: a GitHub release of the app with a download, which needs the owner's
yes. Pushing the source publishes no version. A release publishes the version the other
sections have reached, so this section applies no version update of its own.

- [ ] Owner: say yes to publishing a first alpha release on GitHub
- [ ] A download that needs no build: the published `ExplorerNote` app folder as a zip on
  the release, with its SHA-256, and the Download section of `README.md` offering it before
  the clone
- [ ] Smart App Control refuses to start the app, which is not signed, wherever it is on, as
  Windows Sandbox showed. Find out whether the release can be signed, and say in `README.md`
  what happens with Smart App Control on

## PowerToys Module

Moving Explorer Note into PowerToys as a module, as `PLAN.md` section 5.9 describes. Every
PowerToys module carries PowerToys' one version, so the move applies no version update
here.

- [ ] Replace the hotkey listening with PowerToys' own hotkey system, so the keys still
  reach every program but File Explorer
- [ ] Replace the settings file and the tray icon with a page in the PowerToys Settings app
- [ ] Register the note file type, and start with Windows, through PowerToys' installer and
  the module's switch
- [ ] Send the log through PowerToys' own logger
- [ ] Decide how the module behaves on Windows 10, which PowerToys supports, since finding
  the active tab needs File Explorer's tabs, which arrived in Windows 11
