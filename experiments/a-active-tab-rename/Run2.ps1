# Experiment A, second run. Same questions as Run.ps1, answered without simulated keystrokes:
# tabs are added and switched through UI Automation, folders are navigated with Navigate2, and the rename box
# receives its text and its Enter or Esc through messages posted to that one window.
# Needs Register.ps1 from experiment B. Scratch folders under %LOCALAPPDATA%\Temp\ExplorerNoteExperiments.

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\shared\ExplorerInterop.ps1')
Add-Type -AssemblyName System.Drawing
$Nat = [ExplorerNoteExperiments.Native]
$log = New-Object System.Collections.Generic.List[string]
function Log([string]$s) { $script:log.Add($s); Write-Host $s }

$root = Join-Path $env:LOCALAPPDATA 'Temp\ExplorerNoteExperiments'
$fa = Join-Path $root 'rename-a'; $fb = Join-Path $root 'rename-b'; $fs = Join-Path $root 'sort'; $fp = Join-Path $root 'preview'
foreach ($f in $fa, $fb) { New-Item -ItemType Directory -Force $f | Out-Null; Get-ChildItem $f -Force | Remove-Item -Force }
$previousForeground = $Nat::GetForegroundWindow()
Close-ExplorerViewsUnder $root; Start-Sleep -Milliseconds 500

function Add-TabOn($win, [string]$path) {
    $before = @(Get-ExplorerViews | Where-Object { $_.Hwnd -eq $win.Hwnd } | ForEach-Object { $_.TabHwnd })
    Add-ExplorerTab $win.Hwnd
    $deadline = (Get-Date).AddSeconds(8); $t = $null
    while (-not $t -and (Get-Date) -lt $deadline) { Start-Sleep -Milliseconds 300; $t = Get-ExplorerViews | Where-Object { $_.Hwnd -eq $win.Hwnd -and $before -notcontains $_.TabHwnd } | Select-Object -First 1 }
    if (-not $t) { throw 'tab did not appear' }
    $t.Window.Navigate2($path)
    Start-Sleep -Milliseconds 1200
    Get-ExplorerViews | Where-Object { $_.TabHwnd -eq $t.TabHwnd } | Select-Object -First 1
}

# The active tab of a window: the ShellTabWindowClass child that is first in Z order.
function Get-ActiveTabOf([IntPtr]$topHwnd) {
    $tabs = @($Nat::ChildrenInZOrder($topHwnd) | Where-Object { $Nat::ClassName($_) -eq 'ShellTabWindowClass' })
    if ($tabs.Count -eq 0) { return $null }
    Get-ExplorerViews | Where-Object { $_.TabHwnd -eq $tabs[0] } | Select-Object -First 1
}

# The rename box: an Edit window whose parent chain reaches this tab through the items view.
function Get-RenameBox([IntPtr]$tabHwnd) {
    foreach ($e in $Nat::FindChildrenByClass($tabHwnd, 'Edit')) {
        $p = $Nat::GetParent($e)
        if ($Nat::ClassName($p) -eq 'CtrlNotifySink' -and $Nat::ClassName($Nat::GetParent($p)) -eq 'DirectUIHWND' -and $Nat::IsWindowVisible($e)) { return $e }
    }
    return [IntPtr]::Zero
}

function Wait-RenameBox([IntPtr]$tabHwnd, [bool]$present, [int]$ms = 4000) {
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    while ($sw.ElapsedMilliseconds -lt $ms) {
        $e = Get-RenameBox $tabHwnd
        if (($e -ne [IntPtr]::Zero) -eq $present) { return $e }
        Start-Sleep -Milliseconds 50
    }
    Get-RenameBox $tabHwnd
}

function Save-PrintWindow([IntPtr]$hwnd, [string]$path) {
    $r = New-Object ExplorerNoteExperiments.Native+RECT
    $Nat::GetWindowRect($hwnd, [ref]$r) | Out-Null
    $bmp = New-Object System.Drawing.Bitmap ($r.right - $r.left), ($r.bottom - $r.top)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $hdc = $g.GetHdc()
    $Nat::PrintWindow($hwnd, $hdc, 2) | Out-Null
    $g.ReleaseHdc($hdc); $g.Dispose()
    $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
}

function Start-Rename($view, [string]$fileName, [string]$label) {
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    [System.IO.File]::WriteAllBytes((Join-Path $view.Path $fileName), [byte[]]@())
    $hr = 1; $tries = 0
    while ($hr -ne 0 -and $sw.ElapsedMilliseconds -lt 5000) { $tries++; $hr = $Nat::SelectItemForEdit($view.Window, $fileName, $true); if ($hr -ne 0) { Start-Sleep -Milliseconds 50 } }
    $appeared = $sw.ElapsedMilliseconds
    $box = Wait-RenameBox $view.TabHwnd $true 2000
    $text = ''
    if ($box -ne [IntPtr]::Zero) { $sb = New-Object System.Text.StringBuilder 512; $Nat::GetWindowTextW($box, $sb, 512) | Out-Null; $text = $sb.ToString() }
    Log "$label created '$fileName', SelectItem(SVSI_EDIT) hr=0x$($hr.ToString('X8')) after $appeared ms, $tries call(s); rename box=$box text='$text'"
    $box
}

# 1. Two windows, two tabs each, through UI Automation and Navigate2.
$w1 = Open-ExplorerOn $fa; Start-Sleep -Milliseconds 1200
$w1b = Add-TabOn $w1 $fb
$w2 = Open-ExplorerOn $fs; Start-Sleep -Milliseconds 1200
$w2b = Add-TabOn $w2 $fp
Log 'Views:'
Get-ExplorerViews | Where-Object { $_.Path -like "$root*" } | ForEach-Object { Log ("  window {0} tab {1} path={2}" -f $_.Hwnd, $_.TabHwnd, (Split-Path $_.Path -Leaf)) }
Log "Foreground now: $($Nat::GetForegroundWindow()); window 1 = $($w1.Hwnd), window 2 = $($w2.Hwnd)"

# 2. Active tab by Z order, through tab switches done by UI Automation.
foreach ($pair in @(@($w1, 'rename-a'), @($w1, 'rename-b'), @($w2, 'sort'), @($w2, 'preview'))) {
    Select-ExplorerTab $pair[0].Hwnd $pair[1]; Start-Sleep -Milliseconds 700
    $a = Get-ActiveTabOf $pair[0].Hwnd
    Log "Selected tab '$($pair[1])' in window $($pair[0].Hwnd): Z order says active tab is '$(Split-Path $a.Path -Leaf)' ($(if ((Split-Path $a.Path -Leaf) -eq $pair[1]) { 'correct' } else { 'WRONG' }))"
}

# 3. Rename flow in window 1, tab rename-b, with the window in the background first.
Select-ExplorerTab $w1.Hwnd 'rename-b'; Start-Sleep -Milliseconds 500
$view = Get-ActiveTabOf $w1.Hwnd
$Nat::BringToFront($w2.Hwnd) | Out-Null; Start-Sleep -Milliseconds 500
Log "Window 1 in background (foreground=$($Nat::GetForegroundWindow()))"
$box = Start-Rename $view '#New Note bg.xnote' '  background:'
if ($box -ne [IntPtr]::Zero) { $Nat::PostMessageW($box, 0x100, [IntPtr]0x1B, [IntPtr]::Zero) | Out-Null; Wait-RenameBox $view.TabHwnd $false | Out-Null }

# Now with window 1 in front.
$Nat::BringToFront($w1.Hwnd) | Out-Null; Start-Sleep -Milliseconds 600
Log "Window 1 in front (foreground=$($Nat::GetForegroundWindow()))"
$watcher = New-Object System.IO.FileSystemWatcher $view.Path, '*.xnote'
$watcher.EnableRaisingEvents = $true
$events = New-Object System.Collections.ArrayList
$sub1 = Register-ObjectEvent $watcher Renamed -Action { $null = $Event.MessageData.Add("renamed '$($Event.SourceEventArgs.OldName)' to '$($Event.SourceEventArgs.Name)'") } -MessageData $events
$sub2 = Register-ObjectEvent $watcher Created -Action { $null = $Event.MessageData.Add("created '$($Event.SourceEventArgs.Name)'") } -MessageData $events

# 3a. Finished rename: text set in the box, then Enter posted to the box.
$events.Clear()
$box = Start-Rename $view '#New Note.xnote' '  finished:'
Save-PrintWindow $w1.Hwnd (Join-Path $PSScriptRoot 'rename-mode.png')
if ($box -ne [IntPtr]::Zero) {
    $Nat::SendMessageW($box, 0x000C, [IntPtr]::Zero, 'Groceries') | Out-Null   # WM_SETTEXT
    $Nat::PostMessageW($box, 0x0100, [IntPtr]0x0D, [IntPtr]::Zero) | Out-Null  # WM_KEYDOWN VK_RETURN
    $Nat::PostMessageW($box, 0x0101, [IntPtr]0x0D, [IntPtr]::Zero) | Out-Null  # WM_KEYUP
    $gone = Wait-RenameBox $view.TabHwnd $false
    Start-Sleep -Milliseconds 600
    Log "  finished: box after Enter=$gone; files: $((Get-ChildItem $view.Path -Force | ForEach-Object { $_.Name }) -join '; '); events: $($events -join ' | ')"
    $renamed = Get-ChildItem $view.Path -Filter '*.xnote' | Where-Object { $_.Name -notlike '#*' } | Select-Object -First 1
    if ($renamed) {
        Rename-Item $renamed.FullName ('#' + $renamed.Name); Start-Sleep -Milliseconds 600
        Log "  finished: prefix added back as '#$($renamed.Name)'; view shows: $((Get-ViewItemsInOrder $view | ForEach-Object { $_.Display }) -join '; ')"
    }
}

# 3b. Cancelled rename: text set, then Esc.
$events.Clear()
$box = Start-Rename $view '#New Note 2.xnote' '  cancelled:'
if ($box -ne [IntPtr]::Zero) {
    $Nat::SendMessageW($box, 0x000C, [IntPtr]::Zero, 'Half typed') | Out-Null
    $Nat::PostMessageW($box, 0x0100, [IntPtr]0x1B, [IntPtr]::Zero) | Out-Null
    $Nat::PostMessageW($box, 0x0101, [IntPtr]0x1B, [IntPtr]::Zero) | Out-Null
    $gone = Wait-RenameBox $view.TabHwnd $false
    Start-Sleep -Milliseconds 600
    Log "  cancelled: box after Esc=$gone; files: $((Get-ChildItem $view.Path -Force | ForEach-Object { $_.Name }) -join '; '); events: $($events -join ' | ')"
}

# 3c. Enter with nothing typed.
$events.Clear()
$box = Start-Rename $view '#New Note 3.xnote' '  unchanged:'
if ($box -ne [IntPtr]::Zero) {
    $Nat::PostMessageW($box, 0x0100, [IntPtr]0x0D, [IntPtr]::Zero) | Out-Null
    $Nat::PostMessageW($box, 0x0101, [IntPtr]0x0D, [IntPtr]::Zero) | Out-Null
    $gone = Wait-RenameBox $view.TabHwnd $false
    Start-Sleep -Milliseconds 600
    Log "  unchanged: box after Enter=$gone; files: $((Get-ChildItem $view.Path -Force | ForEach-Object { $_.Name }) -join '; '); events: $($events -join ' | ')"
}

# 3d. A title that collides with an existing note after the prefix returns.
$events.Clear()
$box = Start-Rename $view '#New Note 4.xnote' '  collision:'
if ($box -ne [IntPtr]::Zero) {
    $Nat::SendMessageW($box, 0x000C, [IntPtr]::Zero, 'Groceries') | Out-Null
    $Nat::PostMessageW($box, 0x0100, [IntPtr]0x0D, [IntPtr]::Zero) | Out-Null
    $Nat::PostMessageW($box, 0x0101, [IntPtr]0x0D, [IntPtr]::Zero) | Out-Null
    $gone = Wait-RenameBox $view.TabHwnd $false
    Start-Sleep -Milliseconds 600
    Log "  collision: Explorer renamed to 'Groceries.xnote' while '#Groceries.xnote' exists; files: $((Get-ChildItem $view.Path -Force | ForEach-Object { $_.Name }) -join '; '); events: $($events -join ' | ')"
}

# 4. The New menu entry, again, now with proper rename box detection.
$events.Clear()
$before = @(Get-ChildItem $view.Path -Force | ForEach-Object { $_.Name })
$r = $Nat::InvokeNewMenuEntry($view.Window, $view.Path, 'Explorer Note (experiment)', $true)
$box = Wait-RenameBox $view.TabHwnd $true 2500
Start-Sleep -Milliseconds 500
$after = @(Get-ChildItem $view.Path -Force | ForEach-Object { $_.Name })
Log "  New menu with site: new files: $(@($after | Where-Object { $before -notcontains $_ }) -join '; '); rename box=$box; events: $($events -join ' | ')"
$r | ForEach-Object { Log "    $_" }
if ($box -ne [IntPtr]::Zero) { $Nat::PostMessageW($box, 0x0100, [IntPtr]0x1B, [IntPtr]::Zero) | Out-Null; Wait-RenameBox $view.TabHwnd $false | Out-Null }

Unregister-Event $sub1.Name; Unregister-Event $sub2.Name; $watcher.Dispose()

# 5. This PC in a tab, navigated without keystrokes.
$w2b.Window.Navigate2('shell:MyComputerFolder'); Start-Sleep -Milliseconds 1500
$pc = Get-ExplorerViews | Where-Object { $_.TabHwnd -eq $w2b.TabHwnd } | Select-Object -First 1
try {
    $self = $pc.Window.Document.Folder.Self
    Log "This PC tab: Path='$($self.Path)' IsFileSystem=$($self.IsFileSystem) IsFolder=$($self.IsFolder) Name='$($self.Name)' LocationURL='$($pc.Window.LocationURL)' LocationName='$($pc.Window.LocationName)'"
} catch { Log "This PC tab: $($_.Exception.Message)" }
$w2b.Window.Navigate2('shell:RecycleBinFolder'); Start-Sleep -Milliseconds 1500
$pc = Get-ExplorerViews | Where-Object { $_.TabHwnd -eq $w2b.TabHwnd } | Select-Object -First 1
try { $self = $pc.Window.Document.Folder.Self; Log "Recycle Bin tab: Path='$($self.Path)' IsFileSystem=$($self.IsFileSystem) Name='$($self.Name)'" } catch { Log "Recycle Bin tab: $($_.Exception.Message)" }

$Nat::SetForegroundWindow($previousForeground) | Out-Null
Close-ExplorerViewsUnder $root
$lines = @('# Experiment A result, second run', '', "Run on $(Get-Date -Format 'yyyy-MM-dd HH:mm').", '', '```text') + @($log) + @('```')
$lines = $lines | ForEach-Object { $_.Replace($env:USERPROFILE, '%USERPROFILE%') }
[System.IO.File]::WriteAllLines((Join-Path $PSScriptRoot 'result-run2.md'), $lines, (New-Object System.Text.UTF8Encoding $false))
