# Install checks

Run on 2026-12-27 13:25 by Run-InstallChecks.ps1: 13 of 13 passed. There was no development registration to put back.

| Area | Check | Result | Detail |
| --- | --- | --- | --- |
| Install | Runs for this user without administrator rights | passed | exit code 0; this check ran as an administrator: False |
| Install | Copies the app to the install folder | passed | %LOCALAPPDATA%\Programs\ExplorerNote |
| Install | Registers the note file type for the installed app | passed | "%LOCALAPPDATA%\Programs\ExplorerNote\ExplorerNote.exe" "%1" |
| Install | Starts with Windows, as the settings say | passed | "%LOCALAPPDATA%\Programs\ExplorerNote\ExplorerNote.exe" --background |
| Install | Appears in Settings > Apps with its uninstall command | passed | Explorer Note 1.0.0-alpha.0.0.0 |
| Install | The installed app is running | passed |  |
| Install | A double-clicked note opens in the installed app and saves | passed | 'Milk\r\nEggs\r\nBread' |
| Uninstall | Ends the running app and finishes | passed | exit code 0 |
| Uninstall | Removes the settings when asked to | passed |  |
| Uninstall | Leaves the note where it was, as plain text | passed | scratch\install\#Groceries.xnote |
| Uninstall | The note type no longer opens with the app; any text editor reads the file | passed |  |
| Uninstall | Leaves its own folder for the user, as it says | passed | %LOCALAPPDATA%\Programs\ExplorerNote |
| Exports | The export after uninstall matches the export before install | passed | 14 lines, the same |

## What install added, as the export after install shows it

- `[HKEY_CURRENT_USER\Software\Classes\.xnote]`
- `  '' = ExplorerNote.Note`
- `  'Content Type' = text/plain`
- `  'PerceivedType' = text`
- `[HKEY_CURRENT_USER\Software\Classes\.xnote\ShellNew]`
- `  'NullFile' = `
- `[HKEY_CURRENT_USER\Software\Classes\ExplorerNote.Note]`
- `  '' = Explorer Note`
- `  'FriendlyTypeName' = Explorer Note`
- `  'NeverShowExt' = `
- `[HKEY_CURRENT_USER\Software\Classes\ExplorerNote.Note\DefaultIcon]`
- `  '' = %LOCALAPPDATA%\Programs\ExplorerNote\note.ico`
- `[HKEY_CURRENT_USER\Software\Classes\ExplorerNote.Note\shell]`
- `[HKEY_CURRENT_USER\Software\Classes\ExplorerNote.Note\shell\open]`
- `[HKEY_CURRENT_USER\Software\Classes\ExplorerNote.Note\shell\open\command]`
- `  '' = "%LOCALAPPDATA%\Programs\ExplorerNote\ExplorerNote.exe" "%1"`
- `[HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\.xnote]`
- `[HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\.xnote\OpenWithList]`
- `[HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\.xnote\OpenWithProgids]`
- `  'ExplorerNote.Note' = `
- `[HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Uninstall\ExplorerNote]`
- `  'DisplayIcon' = %LOCALAPPDATA%\Programs\ExplorerNote\note.ico`
- `  'DisplayName' = Explorer Note`
- `  'DisplayVersion' = 1.0.0-alpha.0.0.0`
- `  'InstallLocation' = %LOCALAPPDATA%\Programs\ExplorerNote`
- `  'NoModify' = 1`
- `  'NoRepair' = 1`
- `  'UninstallString' = "%LOCALAPPDATA%\Programs\ExplorerNote\ExplorerNote.exe" --uninstall`
- `HKCU:\Software\Microsoft\Windows\CurrentVersion\Run 'ExplorerNote' = "%LOCALAPPDATA%\Programs\ExplorerNote\ExplorerNote.exe" --background`
- `HKCU:\Software\Microsoft\Windows\CurrentVersion\ApplicationAssociationToasts 'ExplorerNote.Note_.xnote' = 0`
- `HKCU:\Software\Classes\Local Settings\Software\Microsoft\Windows\Shell\MuiCache '%LOCALAPPDATA%\Programs\ExplorerNote\ExplorerNote.exe.ApplicationCompany' = ExplorerNote`
- `HKCU:\Software\Classes\Local Settings\Software\Microsoft\Windows\Shell\MuiCache '%LOCALAPPDATA%\Programs\ExplorerNote\ExplorerNote.exe.FriendlyAppName' = ExplorerNote`
- `explorer-note.log : present`
- `install folder : present`
