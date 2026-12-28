# Settings and log

## Settings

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

## The log

Explorer Note keeps a record of what it did, in `%LOCALAPPDATA%\ExplorerNote\explorer-note.log`. It says when Explorer Note started and stopped, what happened each time you pressed the key combination, and any error. It never holds what you wrote in a note, but it does hold the names of your notes and of the folders they are in. It stays small: when it grows past about 1 MB, the older part moves to `explorer-note.old.log`. Uninstalling deletes both.

To have it record every step, for example while you track down a problem, set `detailedLog` to `true` in the [settings](#settings). Set it back to `false` afterward.
