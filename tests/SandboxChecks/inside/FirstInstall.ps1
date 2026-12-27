# Reproduces R5 cases 1 and 3 on a clean machine, once per Sandbox:
# - two File Explorer windows are open before the install;
# - the app is installed by README.md's steps: its folder opened in File Explorer, a terminal in that folder, and
#   .\ExplorerNote.exe --install typed there, then the message answered;
# - every new top-level window is recorded for a minute afterward, with its program and command line (case 1);
# - the hotkey is pressed in a new window, then in each old one, then in the new one again (case 3);
# - a note is double-clicked, and the new windows are recorded again.
# The only difference from a clean machine is a settings file written beforehand with the detailed log on.

. (Join-Path $PSScriptRoot 'Repro.ps1')
Disable-SmartAppControl
Set-DetailedLog
Copy-Item $AppSource $AppFolder -Recurse
[void](Request-Host 'minimized')
$root = Join-Path $Scratch 'first'
foreach ($f in 'old1', 'old2', 'new1') { New-Item -ItemType Directory -Force (Join-Path $root $f) | Out-Null }
[System.IO.File]::WriteAllText((Join-Path $root 'new1\#First.xnote'), 'First note', $utf8)
$poll = New-Object FrontWatcher
$poll.Start()

# Records every visible top-level window that was not there at the start, until the time is up.
function Watch-NewWindows([IntPtr[]]$known, [int]$seconds, [string]$when) {
    $seen = @{}
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    while ($sw.Elapsed.TotalSeconds -lt $seconds) {
        foreach ($w in $N::TopWindows()) {
            if ($known -contains $w -or $seen.ContainsKey([int64]$w)) { continue }
            $id = $N::ProcessOf($w)
            $cmd = try { (Get-CimInstance Win32_Process -Filter "ProcessId = $id").CommandLine } catch { '' }
            $seen[[int64]$w] = "$(Get-Date -Format 'HH:mm:ss.fff') $(Get-WindowInfo $w -WithTitle), command line: $cmd"
        }
        Start-Sleep -Milliseconds 250
    }
    Add-Result 'R5 case 1' "New top-level windows $when" $null "$($seen.Count): $(($seen.Values | Sort-Object) -join ' | ')"
    @($seen.Keys)
}

$old1 = Open-Explorer (Join-Path $root 'old1')
$old2 = Open-Explorer (Join-Path $root 'old2')

# README.md, Install, steps 1 to 3.
$appView = Open-Explorer $AppFolder
$terminal = Get-Command wt.exe -ErrorAction SilentlyContinue
# Keys typed into a new console here reached it but started nothing in the first try, so the terminal is given the
# README's command itself: the same command, run in a terminal in the app folder.
$known = @($N::TopWindows())
$installStart = Get-Date
$console = Start-Process powershell.exe -ArgumentList '-NoExit', '-NoProfile', '-Command', '.\ExplorerNote.exe --install' -WorkingDirectory $AppFolder -PassThru
Add-Result 'Install' 'A terminal in the app folder runs .\ExplorerNote.exe --install' ($null -ne $console) "Open in Terminal is in the Sandbox: $([bool]$terminal) (Windows Terminal is not installed there). Windows PowerShell started in the app folder ran the command"
$typed = 'none, the terminal ran the command'
$script:message = $null
$shown = Wait-Until { $script:message = @($N::TopWindows() | Where-Object { $N::ClassName($_) -eq '#32770' -and (Get-Process -Id $N::ProcessOf($_) -ErrorAction SilentlyContinue).ProcessName -eq 'ExplorerNote' }) | Select-Object -First 1; $null -ne $script:message } 30000
$text = if ($shown) { (@($Auto::FromHandle([IntPtr]$script:message).FindAll($Tree::Descendants, [System.Windows.Automation.Condition]::TrueCondition) | ForEach-Object { $_.Current.Name } | Where-Object { $_ }) -join ' / ') } else { '' }
Add-Result 'Install' 'The install message' $shown "events typed: $typed; after $([int]((Get-Date) - $installStart).TotalMilliseconds) ms: $text"
if ($shown) { [void](Set-Front ([IntPtr]$script:message)); [void](Send-Keys $NoMods $VkEnter) }
$app = $null
[void](Wait-Until { $script:app = Get-Process ExplorerNote -ErrorAction SilentlyContinue | Where-Object { $_.Path -ieq $InstalledExe } | Select-Object -First 1; $null -ne $script:app } 10000)
Add-Result 'Install' 'The installed app runs' ($null -ne $script:app) "$(if ($script:app) { "process $($script:app.Id)" }); file type opens with: $((Get-ItemProperty 'HKCU:\Software\Classes\ExplorerNote.Note\shell\open\command' -ErrorAction SilentlyContinue).'(default)')"

# Case 1: every new window for a minute.
$newWindows = Watch-NewWindows $known 60 'in the minute after the install'

# Case 3: the hotkey in a new window, then in each old one, then in the new one again.
$new1 = Open-Explorer (Join-Path $root 'new1')
$order = @(@{ Name = 'the new window'; View = $new1; Folder = 'new1' }, @{ Name = 'the first window open before the install'; View = $old1; Folder = 'old1' },
    @{ Name = 'the second window open before the install'; View = $old2; Folder = 'old2' }, @{ Name = 'the new window again'; View = $new1; Folder = 'new1' })
foreach ($step in $order) {
    try {
        $front = Set-Front $step.View.Hwnd
        Start-Sleep -Milliseconds 500
        $p = Invoke-NotePress $step.View.Hwnd (Join-Path $root $step.Folder)
        if ($p.Box) { [void](Send-Keys $NoMods $VkEscape) }
        Add-Result 'R5 case 3' "Hotkey in $($step.Name)" $p.Made "brought to the front: $front; $(Format-Press $p)"
    }
    catch { Add-Result 'R5 case 3' "Hotkey in $($step.Name)" $false $_.Exception.Message }
}

# A note double-clicked after the install, and the windows that come with it.
try {
    [void](Set-Front $new1.Hwnd)
    Start-Sleep -Milliseconds 800
    $known = @($N::TopWindows())
    $item = Find-ExplorerItem $new1.Hwnd '#First'
    if (-not $item) { throw 'the note is not in the file list' }
    $r = $item.Current.BoundingRectangle
    $taken = Invoke-Click ($r.X + 40) ($r.Y + $r.Height / 2) -Times 2
    $opened = Wait-Until { (Get-NoteWindow) -ne [IntPtr]::Zero } 10000
    Add-Result 'R5 case 1' 'A note double-clicked after the install' $opened "events taken: $taken; note window: $opened; front: $(Get-WindowInfo $N::GetForegroundWindow() -WithTitle)"
    [void](Watch-NewWindows $known 15 'in the 15 seconds after a note was double-clicked')
    $note = Get-NoteWindow
    if ($note -ne [IntPtr]::Zero) { [void](Set-Front $note); [void](Send-Keys $NoMods $VkEscape); [void](Wait-Until { (Get-NoteWindow) -eq [IntPtr]::Zero } 4000) }
    [void](Set-Front $new1.Hwnd)
    Start-Sleep -Milliseconds 500
    $p = Invoke-NotePress $new1.Hwnd (Join-Path $root 'new1')
    if ($p.Box) { [void](Send-Keys $NoMods $VkEscape) }
    Add-Result 'R5 case 3' 'Hotkey in the new window after the note closed' $p.Made (Format-Press $p)
}
catch { Add-Result 'R5 case 1' 'A note double-clicked after the install' $false $_.Exception.Message }

$changes = $poll.Stop()
# Only changes from the app's start line on: before it, such as the install's own message, the app cannot log any.
$startLine = @(Get-LogSince 0 'start:') | Select-Object -First 1
$appStarted = if ($startLine -match '^(\d\d:\d\d:\d\d\.\d{3}) ') { [datetime]::ParseExact($Matches[1], 'HH:mm:ss.fff', $null) } else { $installStart.AddSeconds(3) }
$cmp = Compare-FrontEvents $changes 0 $appStarted
Add-Result 'Lead 1' 'Every change of the active window has its event in the app''s log' ($cmp.Other -eq 0) "changes seen by the poll: $($cmp.Seen); active window lines in the app's log: $($cmp.Logged); changes with no log line within a second: $($cmp.Missed.Count), of which $($cmp.Own) right after this script's own switch and $($cmp.Other) otherwise: $(($cmp.Missed | Select-Object -First 25) -join ' | ')"
Add-Result 'Setup' 'Errors in the app''s log' ((Get-LogSince 0 'ERROR').Count -eq 0) "$((Get-LogSince 0 'ERROR').Count) error lines"
Save-Evidence 'first-install' $changes
