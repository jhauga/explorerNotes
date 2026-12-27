# Reproduces what the owner saw of the rename and of the note window, with real keys and clicks and the app's detailed
# log on:
# - R4: a title typed over #New Note and Enter; whether File Explorer's Rename message appears, and the time between
#   File Explorer's rename and the app's, from a watcher of this script's own;
# - R5 case 4: deleting a note that is closed, open in front, and open behind another window;
# - R7: double-clicking a note with the app running and with it not running: which window is in front, how long it took;
# - R9 and R6: a note behind another window, its taskbar button clicked; the taskbar's picture; the window's icons.
# $Times comes from Run-Inside.ps1.

. (Join-Path $PSScriptRoot 'Repro.ps1')
# A rerun of some parts only: NotesAgain.ps1 sets $Subset to part names: 'r4', 'delete', 'open', 'taskbar'.
if (-not (Get-Variable Subset -ErrorAction SilentlyContinue)) { $Subset = @() }
function Test-Part([string]$name) { -not $Subset.Count -or $Subset -contains $name }
Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.IO;
public sealed class RenameLog {
    public readonly List<string> Lines = new List<string>();
    readonly FileSystemWatcher _watcher;
    public RenameLog(string folder) {
        _watcher = new FileSystemWatcher(folder) { NotifyFilter = NotifyFilters.FileName };
        _watcher.Renamed += (s, e) => { lock (Lines) Lines.Add(string.Format("{0:HH:mm:ss.fff}|{1}|{2}", DateTime.Now, e.OldName, e.Name)); };
        _watcher.EnableRaisingEvents = true;
    }
    public string[] Take() { lock (Lines) { var a = Lines.ToArray(); Lines.Clear(); return a; } }
}
'@

Disable-SmartAppControl
Set-DetailedLog
$app = Install-App
Add-Result 'Setup' 'The app is installed with --install --quiet and runs' ($null -ne $app) ((Get-LogSince 0 'start:') -join ' ')
[void](Request-Host 'minimized')
$root = Join-Path $Scratch 'notes'
$poll = New-Object FrontWatcher
$poll.Start()

function Select-In($view, [string]$name) {
    $item = $view.Window.Document.Folder.ParseName($name)
    $view.Window.Document.SelectItem($item, 1 -bor 4 -bor 8 -bor 16)
    Start-Sleep -Milliseconds 300
}
function Get-DialogText([IntPtr]$dialog) {
    $e = $Auto::FromHandle($dialog)
    (@($e.FindAll($Tree::Descendants, [System.Windows.Automation.Condition]::TrueCondition) | ForEach-Object { $_.Current.Name } | Where-Object { $_ }) -join ' / ')
}
# Sandbox sessions show a console of their own rgnupdt program a moment after the first File Explorer window opens, which
# leaves the hotkey dead (experiment F, way 1). A run that is to test something else waits that out and goes to the
# desktop and back with Win+D, real keys, so the app sees File Explorer become active again.
function Wait-Settled([IntPtr]$window) {
    Start-Sleep -Seconds 8
    [void](Set-Front $window)
    [void](Send-Keys ([uint16[]]@($VkLWin)) $VkD); Start-Sleep -Milliseconds 1200
    [void](Send-Keys ([uint16[]]@($VkLWin)) $VkD); Start-Sleep -Milliseconds 1200
    $back = Wait-Until { $N::GetForegroundWindow() -eq $window } 3000
    Add-Result 'Setup' 'Settled before the test: File Explorer in front again, and the app holds the hotkey' ($back -and (Test-AppHoldsHotkey)) "File Explorer in front: $back"
}
function Close-Note {
    $w = Get-NoteWindow
    if ($w -ne [IntPtr]::Zero) { [void](Set-Front $w); [void](Send-Keys $NoMods $VkEscape); [void](Wait-Until { (Get-NoteWindow) -eq [IntPtr]::Zero } 4000) }
}

# ----- R4: the Rename message -----
$r4 = Join-Path $root 'r4'
New-Item -ItemType Directory -Force $r4 | Out-Null
$renames = New-Object RenameLog $r4
$view = Open-Explorer $r4
if ((Get-Variable Settle -ErrorAction SilentlyContinue) -and $Settle -and (Test-Part 'r4')) { Wait-Settled $view.Hwnd }
$shownCount = 0
for ($i = 1; $i -le $(if (Test-Part 'r4') { $Times } else { 0 }); $i++) {
    try {
        [void](Set-Front $view.Hwnd)
        $mark = Get-LogMark
        [void]$renames.Take()
        $p = Invoke-NotePress $view.Hwnd $r4
        if (-not $p.Box) { Add-Result 'R4' "Try $i" $false "no rename box: $(Format-Press $p)"; continue }
        $title = "Title $i"
        [void](Send-ToWindow $view.Hwnd { $N::Text($title) })
        Start-Sleep -Milliseconds 150
        $enter = Get-Date
        [void](Send-ToWindow $view.Hwnd { Send-Keys $NoMods $VkEnter })
        $script:dialog = $null
        $shown = Wait-Until { $script:dialog = @(Get-ExplorerDialogs | Where-Object { $N::Title($_) -eq 'Rename' }) | Select-Object -First 1; $null -ne $script:dialog } 3000
        $text = ''
        if ($shown) {
            $shownCount++
            $text = Get-DialogText ([IntPtr]$script:dialog)
            if ($i -eq 1 -or $shownCount -eq 1) { $r = New-Object SbMore+Rect; [void]$M::GetWindowRect([IntPtr]$script:dialog, [ref]$r); $M::Capture($r, (Join-Path $Results 'r4-rename-message.png')) }
            [void](Set-Front ([IntPtr]$script:dialog)); [void](Send-Keys $NoMods $VkEnter)
        }
        $final = Wait-Until { Test-Path -LiteralPath (Join-Path $r4 "#$title.xnote") } 4000
        Start-Sleep -Milliseconds 300
        $events = $renames.Take()
        $explorerRename = $events | Where-Object { ($_ -split '\|')[2] -eq "$title.xnote" } | Select-Object -First 1
        $appRename = $events | Where-Object { ($_ -split '\|')[1] -eq "$title.xnote" } | Select-Object -First 1
        $gap = if ($explorerRename -and $appRename) { ([datetime]::ParseExact(($appRename -split '\|')[0], 'HH:mm:ss.fff', $null) - [datetime]::ParseExact(($explorerRename -split '\|')[0], 'HH:mm:ss.fff', $null)).TotalMilliseconds } else { $null }
        $sinceEnter = if ($explorerRename) { ([datetime]::ParseExact(($explorerRename -split '\|')[0], 'HH:mm:ss.fff', $null) - $enter).TotalMilliseconds } else { $null }
        Add-Result 'R4' "Try $i" (-not $shown) "Rename message shown: $shown$(if ($text) { " ($text)" }); final name #${title}: $final; File Explorer's rename $sinceEnter ms after Enter; the app's rename $gap ms after File Explorer's; renames seen: $($events -join ' ; '); log: $((Get-LogSince $mark 'renamed|prefix|rename') -join ' / ')"
    }
    catch { Add-Result 'R4' "Try $i" $false $_.Exception.Message }
}
Add-Result 'R4' 'Summary' ($shownCount -eq 0) "the Rename message appeared in $shownCount of $Times tries"
Close-Explorer $view

# ----- R5 case 4: deleting a note -----
$del = Join-Path $root 'delete'
New-Item -ItemType Directory -Force $del | Out-Null
$view = Open-Explorer $del
$cameBack = @{ closed = 0; front = 0; behind = 0 }
foreach ($variant in 'closed', 'front', 'behind') {
    for ($i = 1; $i -le $(if (Test-Part 'delete') { $Times } else { 0 }); $i++) {
        $name = "#Delete $variant $i.xnote"
        $path = Join-Path $del $name
        try {
            [System.IO.File]::WriteAllText($path, "Text of $variant $i", $utf8)
            # File Explorer lists a new file about a second after it is made.
            if (-not (Wait-Until { $null -ne (Find-ExplorerItem $view.Hwnd ($name -replace '\.xnote$', '')) } 6000)) { throw 'the note is not in the file list' }
            [void](Set-Front $view.Hwnd)
            $how = ''
            if ($variant -ne 'closed') {
                Select-In $view $name
                [void](Send-ToWindow $view.Hwnd { Send-Keys $NoMods $VkEnter })
                $opened = Wait-Until { (Get-NoteWindow) -ne [IntPtr]::Zero } 6000
                Start-Sleep -Milliseconds 1000
                $how = "note opened: $opened; "
            }
            if ($variant -eq 'front') {
                # The owner goes back to File Explorer with a click on it, away from the note, which opened centered on
                # the mouse pointer, then selects the note and presses Delete.
                $note = Get-NoteWindow
                [void](Set-Front $note)
                $nr = New-Object SbMore+Rect; [void]$M::GetWindowRect($note, [ref]$nr)
                $w = New-Object SbMore+Rect; [void]$M::GetWindowRect($view.Hwnd, [ref]$w)
                $x = if ($nr.Left - $w.Left -gt 120) { $w.Left + 60 } else { $w.Right - 60 }
                [void](Invoke-Click $x ($w.Bottom - 80))
                $closed = Wait-Until { (Get-NoteWindow) -eq [IntPtr]::Zero } 3000
                Select-In $view $name
                $how += "after a click on File Explorer, note closed: $closed; "
            }
            if ($variant -eq 'behind') {
                # The owner goes back to File Explorer without a click, so the note stays open behind it.
                [void](Set-Front $view.Hwnd)
                Select-In $view $name
                $how += "note still open behind File Explorer: $((Get-NoteWindow) -ne [IntPtr]::Zero); "
            }
            [void](Set-Front $view.Hwnd)
            [void](Send-ToWindow $view.Hwnd { Send-Keys $NoMods $VkDelete })
            $script:ask = $null
            if (Wait-Until { $script:ask = @(Get-ExplorerDialogs) | Select-Object -First 1; $null -ne $script:ask } 1500) {
                $how += "Windows asked: '$($N::Title([IntPtr]$script:ask))'; "
                [void](Set-Front ([IntPtr]$script:ask)); [void](Send-Keys $NoMods $VkEnter)
            }
            $gone = Wait-Until { -not (Test-Path -LiteralPath $path) } 3000
            if ($variant -eq 'behind') {
                # Later the owner clicks somewhere else, here on the empty part of File Explorer's file list, which is a
                # click outside the note.
                $w = New-Object SbMore+Rect; [void]$M::GetWindowRect($view.Hwnd, [ref]$w)
                [void](Invoke-Click (($w.Left + $w.Right) / 2) ($w.Bottom - 80))
                [void](Wait-Until { (Get-NoteWindow) -eq [IntPtr]::Zero } 4000)
                $how += "after a click elsewhere, note closed: $((Get-NoteWindow) -eq [IntPtr]::Zero); "
            }
            Close-Note
            Start-Sleep -Seconds 2
            $back = Test-Path -LiteralPath $path
            if ($back) { $cameBack[$variant]++ }
            Add-Result 'R5 case 4' "Delete a note $variant, try $i" ($gone -and -not $back) "${how}gone after Delete: $gone; back 2 seconds after the note closed: $back"
            Remove-Item -LiteralPath $path -Force -ErrorAction SilentlyContinue
        }
        catch { Add-Result 'R5 case 4' "Delete a note $variant, try $i" $false $_.Exception.Message; Close-Note }
    }
}
Add-Result 'R5 case 4' 'Summary' (($cameBack.Values | Measure-Object -Sum).Sum -eq 0) "notes that came back after being deleted: closed $($cameBack.closed), open in front $($cameBack.front), open behind $($cameBack.behind), of $Times each"
Close-Explorer $view

# ----- R7: a note opened by double-click -----
$open = Join-Path $root 'open'
New-Item -ItemType Directory -Force $open | Out-Null
$view = Open-Explorer $open
$missAfterOpen = 0; $pressAfterOpen = 0
foreach ($variant in 'running', 'not running') {
    $count = if (-not (Test-Part 'open')) { 0 } elseif ($variant -eq 'running') { $Times } else { [Math]::Min($Times, 5) }
    $front = 0
    for ($i = 1; $i -le $count; $i++) {
        $name = "#Open $variant $i"
        try {
            [System.IO.File]::WriteAllText((Join-Path $open "$name.xnote"), "Text $i", $utf8)
            if ($variant -eq 'not running') {
                $running = Get-AppProcess
                if ($running) { [void](Start-Process $InstalledExe -ArgumentList '--quit' -PassThru).WaitForExit(10000); [void](Wait-Until { -not (Get-AppProcess) } 8000) }
            }
            [void](Set-Front $view.Hwnd)
            Start-Sleep -Milliseconds 1200
            $item = Find-ExplorerItem $view.Hwnd $name
            if (-not $item) { throw 'the note is not in the file list' }
            $r = $item.Current.BoundingRectangle
            $start = Get-Date
            $taken = Invoke-Click ($r.X + 40) ($r.Y + $r.Height / 2) -Times 2
            $shown = Wait-Until { (Get-NoteWindow) -ne [IntPtr]::Zero -and $N::IsWindowVisible((Get-NoteWindow)) } 10000
            $ms = ((Get-Date) - $start).TotalMilliseconds
            Start-Sleep -Milliseconds 1000
            $note = Get-NoteWindow
            $isFront = $shown -and $N::GetForegroundWindow() -eq $note
            if ($isFront) { $front++ }
            $order = "note at $($M::ZIndex($note)), File Explorer at $($M::ZIndex($view.Hwnd)) in the order of windows, 0 on top"
            # When the note stays behind, File Explorer is still in front: the hotkey pressed there now should make a note.
            $then = ''
            if (-not $isFront -and $N::GetForegroundWindow() -eq $view.Hwnd) {
                $p = Invoke-NotePress $view.Hwnd $open
                if ($p.Box) { [void](Send-Keys $NoMods $VkEscape) }
                if (-not $p.Made) { $script:missAfterOpen++ }
                $script:pressAfterOpen++
                $then = "; then the hotkey in File Explorer, still in front: $(Format-Press $p)"
            }
            Add-Result 'R7' "Double-click with the app $variant, try $i" $isFront "events taken: $taken; note shown: $shown after $([int]$ms) ms; in front: $isFront; front is $(Get-WindowInfo $N::GetForegroundWindow()); $order$then"
            Close-Note
        }
        catch { Add-Result 'R7' "Double-click with the app $variant, try $i" $false $_.Exception.Message; Close-Note }
    }
    Add-Result 'R7' "Summary with the app $variant" ($front -eq $count) "the note was the active window in $front of $count"
}
Add-Result 'R5 after R7' 'The hotkey in File Explorer right after a double-clicked note stayed behind it' ($missAfterOpen -eq 0) "$pressAfterOpen presses, $missAfterOpen made no note"
if (-not (Get-AppProcess)) { Start-Process $InstalledExe -ArgumentList '--background'; [void](Wait-Until { $null -ne (Get-AppProcess) } 8000) }

# ----- R9 and R6: the note's taskbar button, and its icon -----
$closedByButton = 0
for ($i = 1; $i -le $(if (Test-Part 'taskbar') { $Times } else { 0 }); $i++) {
    $name = "#Taskbar $i"
    try {
        [System.IO.File]::WriteAllText((Join-Path $open "$name.xnote"), "Text $i", $utf8)
        [void](Set-Front $view.Hwnd)
        Select-In $view "$name.xnote"
        [void](Send-ToWindow $view.Hwnd { Send-Keys $NoMods $VkEnter })
        if (-not (Wait-Until { (Get-NoteWindow) -ne [IntPtr]::Zero } 6000)) { throw 'the note did not open' }
        Start-Sleep -Milliseconds 1000
        $note = Get-NoteWindow
        [void](Set-Front $view.Hwnd)
        Start-Sleep -Milliseconds 500
        $behind = $N::GetForegroundWindow() -ne $note
        $icons = $M::Icons($note)
        $buttons = Get-TaskbarButtons
        # The note's button is named after the program, not the note: "ExplorerNote - 1 running window".
        $button = $buttons | Where-Object { $_.Name -match "Taskbar $i|^ExplorerNote" } | Select-Object -First 1
        if ($i -eq 1) { $tray = New-Object SbMore+Rect; [void]$M::GetWindowRect($M::FindWindowW('Shell_TrayWnd', $null), [ref]$tray); $M::Capture($tray, (Join-Path $Results 'r6-taskbar-with-note.png')) }
        if (-not $button) { throw "no taskbar button for the note among: $(($buttons | ForEach-Object Name) -join ', ')" }
        $b = $button.Rect
        $taken = Invoke-Click ($b.X + $b.Width / 2) ($b.Y + $b.Height / 2)
        Start-Sleep -Milliseconds 1500
        $stillOpen = (Get-NoteWindow) -ne [IntPtr]::Zero
        $nowFront = $stillOpen -and $N::GetForegroundWindow() -eq (Get-NoteWindow)
        if (-not $stillOpen) { $closedByButton++ }
        Add-Result 'R9' "Note behind File Explorer, its taskbar button clicked, try $i" ($stillOpen -and $nowFront) "behind before the click: $behind; button '$($button.Name)', events taken: $taken; note still open: $stillOpen; note in front: $nowFront; icons: $icons"
        Close-Note
    }
    catch { Add-Result 'R9' "Try $i" $false $_.Exception.Message; Close-Note }
}
Add-Result 'R9' 'Summary' ($closedByButton -eq 0) "the note closed when its taskbar button was clicked in $closedByButton of $Times tries"

$changes = $poll.Stop()
$cmp = Compare-FrontEvents $changes 0
Add-Result 'Lead 1' 'Every change of the active window has its event in the app''s log' ($cmp.Other -eq 0) "changes seen by the poll: $($cmp.Seen); active window lines in the app's log: $($cmp.Logged); changes with no log line within a second: $($cmp.Missed.Count), of which $($cmp.Own) right after this script's own switch and $($cmp.Other) otherwise: $(($cmp.Missed | Select-Object -First 25) -join ' | ')"
$app2 = Get-AppProcess
Add-Result 'Setup' 'Errors in the app''s log' ((Get-LogSince 0 'ERROR').Count -eq 0) "$((Get-LogSince 0 'ERROR').Count) error lines; app process at the end: $(if ($app2) { $app2.Id } else { 'none' })"
Save-Evidence 'notes' $changes
