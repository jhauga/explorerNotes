# The folder the app works in, its current folder, after the two ways it starts from a folder of the user's: installed
# from the app folder by a terminal working there, as README.md says, and started by a double-clicked note. While a
# program works in a folder, Windows does not let that folder be deleted or renamed, and the app runs until sign-out.
# $Times is not used.

. (Join-Path $PSScriptRoot 'Repro.ps1')
Disable-SmartAppControl
if (-not (Test-Path $AppExe)) { Copy-Item $AppSource $AppFolder -Recurse }
[void](Request-Host 'minimized')

function Get-Folders { (@(Get-Process ExplorerNote -ErrorAction SilentlyContinue | ForEach-Object { "process $($_.Id) $($_.Path), working in '$($M::WorkingFolder($_.Id))'" })) -join '; ' }
function Remove-Folder([string]$path) { try { Remove-Item -LiteralPath $path -Recurse -Force -ErrorAction Stop; 'deleted' } catch { "not deleted: $($_.Exception.Message)" } }
function Stop-App {
    if (Get-AppProcess) { [void](Start-Process $InstalledExe -ArgumentList '--quit' -PassThru).WaitForExit(10000); [void](Wait-Until { -not (Get-AppProcess) } 8000) }
}

# ----- Installed from the app folder, by a terminal working there -----
try {
    $console = Start-Process powershell.exe -WorkingDirectory $AppFolder -ArgumentList '-NoProfile', '-Command', '.\ExplorerNote.exe --install --quiet' -PassThru
    [void]$console.WaitForExit(60000)
    [void](Wait-Until { $null -ne (Get-AppProcess) } 10000)
    Start-Sleep -Seconds 3
    $folders = Get-Folders
    $app = Get-AppProcess
    $inAppFolder = $null -ne $app -and $M::WorkingFolder($app.Id).TrimEnd('\') -ieq $AppFolder
    $removed = Remove-Folder $AppFolder
    Add-Result 'Install' 'The installed app does not work in the folder it was installed from, so that folder can be deleted' ($null -ne $app -and -not $inAppFolder -and $removed -eq 'deleted') "$folders; the terminal has ended: $($console.HasExited); the app folder: $removed"
    if ($removed -ne 'deleted') {
        Stop-App
        Add-Result 'Install' 'With the app quit, the app folder' $null (Remove-Folder $AppFolder)
    }
}
catch { Add-Result 'Install' 'Installed from the app folder' $false $_.Exception.Message }

# ----- Started by a double-clicked note, with the app not running -----
try {
    Stop-App
    $noteFolder = Join-Path $Scratch 'cwd\Projects'
    New-Item -ItemType Directory -Force $noteFolder | Out-Null
    [System.IO.File]::WriteAllText((Join-Path $noteFolder '#Plan.xnote'), 'plan', $utf8)
    $view = Open-Explorer $noteFolder
    Start-Sleep -Seconds 4
    $itemRect = (Find-ExplorerItem $view.Hwnd '#Plan').Current.BoundingRectangle
    [void](Set-Front $view.Hwnd)
    [void](Invoke-Click ($itemRect.X + 40) ($itemRect.Y + $itemRect.Height / 2) -Times 2)
    $opened = Wait-Until { (Get-NoteWindow) -ne [IntPtr]::Zero -and $N::IsWindowVisible((Get-NoteWindow)) } 10000
    Start-Sleep -Seconds 1
    $note = Get-NoteWindow
    if ($note -ne [IntPtr]::Zero) { [void](Set-Front $note); [void](Send-Keys $NoMods $VkEscape); [void](Wait-Until { (Get-NoteWindow) -eq [IntPtr]::Zero } 4000) }
    Close-Explorer $view
    Start-Sleep -Seconds 2
    $folders = Get-Folders
    $app = Get-AppProcess
    $inNoteFolder = $null -ne $app -and $M::WorkingFolder($app.Id).TrimEnd('\') -ieq $noteFolder
    $renamed = try { Rename-Item -LiteralPath $noteFolder -NewName 'Projects old' -ErrorAction Stop; 'renamed' } catch { "not renamed: $($_.Exception.Message)" }
    Add-Result 'Double-click' "The app, started by a double-clicked note, does not work in the note's folder, so that folder can be renamed" ($opened -and $null -ne $app -and -not $inNoteFolder -and $renamed -eq 'renamed') "note opened: $opened; $folders; the note's folder: $renamed"
    if ($renamed -ne 'renamed') {
        Stop-App
        $after = try { Rename-Item -LiteralPath $noteFolder -NewName 'Projects old' -ErrorAction Stop; 'renamed' } catch { "not renamed: $($_.Exception.Message)" }
        Add-Result 'Double-click' "With the app quit, the note's folder" $null $after
    }
}
catch { Add-Result 'Double-click' 'Started by a double-clicked note' $false $_.Exception.Message }
$errors = @(Get-LogSince 0 | Where-Object { $_ -cmatch ' ERROR ' })
Add-Result 'Setup' 'No error line in the log' ($errors.Count -eq 0) "$($errors.Count) error lines"
