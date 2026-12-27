# Reproduces what the owner saw of the hotkey, with real keys and clicks and the app's detailed log on:
# - R5 case 2: notes in three folders in a row, a title typed each time;
# - lead 1: after a note is made, leaving File Explorer and coming back by each route, with a press after each;
# - the first plan's hand checks 32 to 36 and 41.
# Every press records whether a note appeared, whether its name opened for typing, whether the app held the keys just
# before, whether the app's process was the same one, and the app's log lines. A poll of the active window every 50
# milliseconds runs throughout and is set beside the app's own record of each change. $Times comes from Run-Inside.ps1.

. (Join-Path $PSScriptRoot 'Repro.ps1')
# A rerun of some parts only: HotkeyAgain.ps1 sets $Subset to part names: 'r5c2', 'hand', and the names of routes.
if (-not (Get-Variable Subset -ErrorAction SilentlyContinue)) { $Subset = @() }
function Test-Part([string]$name) { -not $Subset.Count -or $Subset -contains $name }
Disable-SmartAppControl
Set-DetailedLog
$app = Install-App
Add-Result 'Setup' 'The app is installed with --install --quiet and runs' ($null -ne $app) ((Get-LogSince 0 'start:') -join ' ')
[void](Request-Host 'minimized')

$root = Join-Path $Scratch 'hotkey'
$poll = New-Object FrontWatcher
$poll.Start()
$mark0 = Get-LogMark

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
function Wait-RenameDialog([int]$ms = 3000) {
    $script:dialog = $null
    [void](Wait-Until { $script:dialog = @(Get-ExplorerDialogs | Where-Object { $N::Title($_) -eq 'Rename' }) | Select-Object -First 1; $null -ne $script:dialog } $ms)
    $script:dialog
}

# Types a title into the open rename box and presses Enter; closes the Rename message if it appears. Returns what happened.
function Complete-Title([IntPtr]$window, [string]$folder, [string]$title) {
    [void](Send-ToWindow $window { $N::Text($title) })
    Start-Sleep -Milliseconds 150
    [void](Send-ToWindow $window { Send-Keys $NoMods $VkEnter })
    $dialog = Wait-RenameDialog 2500
    if ($dialog) {
        [void](Set-Front ([IntPtr]$dialog))
        [void](Send-Keys $NoMods $VkEnter)
        [void](Wait-Until { -not @(Get-ExplorerDialogs | Where-Object { $_ -eq $dialog }).Count } 3000)
    }
    $final = Wait-Until { Test-Path -LiteralPath (Join-Path $folder "#$title.xnote") } 4000
    "dialog: $([bool]$dialog); final name #${title}: $final; notes now: $((Get-Notes $folder) -join ', ')"
}

function Go-To([IntPtr]$window, [string]$folder) {
    [void](Send-ToWindow $window { Send-Keys ([uint16[]]@($VkControl)) $VkL })
    Start-Sleep -Milliseconds 300
    [void](Send-ToWindow $window { $N::Text($folder) })
    [void](Send-ToWindow $window { Send-Keys $NoMods $VkEnter })
    Wait-Until { @(Get-Views | Where-Object { $_.Hwnd -eq $window -and $_.Path -ieq $folder }).Count -gt 0 } 5000
}

# ----- R5 case 2: three folders in a row, a title typed each time -----
foreach ($f in 'a', 'b', 'c') { New-Item -ItemType Directory -Force (Join-Path $root $f) | Out-Null }
$misses = 0; $dialogs = 0; $presses = 0
$view = Open-Explorer (Join-Path $root 'a')
if ((Get-Variable Settle -ErrorAction SilentlyContinue) -and $Settle) { Wait-Settled $view.Hwnd }
for ($round = 1; $round -le $(if (Test-Part 'r5c2') { $Times } else { 0 }); $round++) {
    foreach ($f in 'a', 'b', 'c') {
        $folder = Join-Path $root $f
        try {
            if (-not (Set-Front $view.Hwnd)) { throw 'File Explorer could not be brought to the front' }
            if (-not (@(Get-Views | Where-Object { $_.Hwnd -eq $view.Hwnd -and $_.Path -ieq $folder }).Count)) {
                if (-not (Go-To $view.Hwnd $folder)) { throw "File Explorer did not go to $f" }
            }
            Start-Sleep -Milliseconds 300
            $p = Invoke-NotePress $view.Hwnd $folder
            $presses++
            $outcome = ''
            if ($p.Box) { $outcome = Complete-Title $view.Hwnd $folder "Round $round $f"; if ($outcome -match 'dialog: True') { $dialogs++ } }
            if (-not $p.Made) { $misses++ }
            Add-Result 'R5 case 2' "Round $round, folder $f" $p.Made "$(Format-Press $p); $outcome"
        }
        catch { Add-Result 'R5 case 2' "Round $round, folder $f" $false $_.Exception.Message }
    }
}
Add-Result 'R5 case 2' 'Summary' ($misses -eq 0) "$presses presses, $misses made no note; the Rename message appeared $dialogs times"
Close-Explorer $view

# ----- Lead 1: leave File Explorer and come back by each route, then press -----
$routes = Join-Path $root 'routes'
New-Item -ItemType Directory -Force $routes | Out-Null
[System.IO.File]::WriteAllText((Join-Path $routes 'a.txt'), 'route', $utf8)
[System.IO.File]::WriteAllText((Join-Path $routes 'unknown.zzz'), 'route', $utf8)
[System.IO.File]::WriteAllText((Join-Path $routes '#Route note.xnote'), 'Route note text', $utf8)
$recorder = Start-KeyRecorder (Join-Path $Results 'hotkey-recorder-keys.txt')
$e1 = Open-Explorer $routes
Add-Result 'Routes' 'Setup' ([bool]$recorder.Hwnd) "File Explorer: $(Get-WindowInfo $e1.Hwnd); key recorder: $(Get-WindowInfo $recorder.Hwnd)"

function Select-In($view, [string]$name) {
    $item = $view.Window.Document.Folder.ParseName($name)
    $view.Window.Document.SelectItem($item, 1 -bor 4 -bor 8 -bor 16)
    Start-Sleep -Milliseconds 300
}
function Clear-NewNotes { Get-ChildItem $routes -Filter '#New Note*.xnote' -Force -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue }
# A taskbar button shared by several File Explorer windows opens their thumbnails instead of a window, so every other
# File Explorer window is closed first, and anything else this check left open.
function Close-OtherExplorers {
    foreach ($v in @(Get-Views | Where-Object { $_.Hwnd -ne $e1.Hwnd })) { Close-Explorer $v }
    Get-Process OpenWith -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    [void](Wait-Until { @(Get-Views | Where-Object { $_.Hwnd -ne $e1.Hwnd }).Count -eq 0 } 3000)
}
function Find-ExplorerButton { Get-TaskbarButtons | Where-Object { $_.Name -match 'File Explorer|routes' } | Select-Object -First 1 }

$leave = [ordered]@{
    'the Rename message closing' = {
        $p = Invoke-NotePress $e1.Hwnd $routes
        if (-not $p.Box) { return "no rename box to type in: $(Format-Press $p)" }
        $t = 'Popup ' + (Get-Random -Maximum 99999)
        Complete-Title $e1.Hwnd $routes $t
    }
    'Properties closing' = {
        Select-In $e1 'a.txt'
        [void](Send-ToWindow $e1.Hwnd { Send-Keys ([uint16[]]@($VkAlt)) $VkEnter })
        $script:props = $null
        $shown = Wait-Until { $script:props = @(Get-ExplorerDialogs | Where-Object { $N::Title($_) -match 'Properties' }) | Select-Object -First 1; $null -ne $script:props } 5000
        if ($shown) { [void](Set-Front ([IntPtr]$script:props)); [void](Send-Keys $NoMods $VkEscape) }
        "Properties shown: $shown"
    }
    'the delete confirmation closing' = {
        Select-In $e1 'a.txt'
        [void](Send-ToWindow $e1.Hwnd { Send-Keys ([uint16[]]@($VkShift)) $VkDelete })
        $script:confirm = $null
        $shown = Wait-Until { $script:confirm = @(Get-ExplorerDialogs) | Select-Object -First 1; $null -ne $script:confirm } 5000
        $title = if ($shown) { $N::Title([IntPtr]$script:confirm) } else { '' }
        if ($shown) { [void](Set-Front ([IntPtr]$script:confirm)); [void](Send-Keys $NoMods $VkEscape) }
        "confirmation shown: $shown '$title'; a.txt still there: $(Test-Path (Join-Path $routes 'a.txt'))"
    }
    'the Open with window closing' = {
        $before = @($N::TopWindows())
        Select-In $e1 'unknown.zzz'
        [void](Send-ToWindow $e1.Hwnd { Send-Keys $NoMods $VkEnter })
        $script:picker = $null
        $start = Get-Date
        # The window comes to the front; it is taken from there, since listing visible windows did not find it.
        [void](Wait-Until { $f = $N::GetForegroundWindow(); if ($f -ne $e1.Hwnd -and $f -ne [IntPtr]::Zero -and $N::ClassName($f) -ne 'CabinetWClass') { $script:picker = $f }; $null -ne $script:picker } 20000)
        if (-not $script:picker) { return 'no new window appeared within 20 seconds' }
        $after = [int]((Get-Date) - $start).TotalMilliseconds
        $pickerId = $N::ProcessOf([IntPtr]$script:picker)
        $cmd = (Get-CimInstance Win32_Process -Filter "ProcessId = $pickerId").CommandLine
        $info = "$(Get-WindowInfo ([IntPtr]$script:picker) -WithTitle) after $after ms, command line: $cmd"
        if ($i -eq 1) { $r = New-Object SbMore+Rect; [void]$M::GetWindowRect([IntPtr]$script:picker, [ref]$r); $M::Capture($r, (Join-Path $Results 'r5-open-with-window.png')) }
        Start-Sleep -Milliseconds 1500
        [void](Set-Front ([IntPtr]$script:picker))
        [void](Send-Keys ([uint16[]]@($VkAlt)) $VkF4)
        $closed = Wait-Until { -not $N::IsWindowVisible([IntPtr]$script:picker) } 4000
        if (-not $closed) { Stop-Process -Id $pickerId -Force -ErrorAction SilentlyContinue }
        "new window: $info; closed by Alt+F4: $closed"
    }
    'a note window closing' = {
        Select-In $e1 '#Route note.xnote'
        [void](Send-ToWindow $e1.Hwnd { Send-Keys $NoMods $VkEnter })
        $script:noteWindow = [IntPtr]::Zero
        $shown = Wait-Until { $script:noteWindow = Get-NoteWindow; $script:noteWindow -ne [IntPtr]::Zero } 6000
        Start-Sleep -Milliseconds 800
        $front = $shown -and $N::GetForegroundWindow() -eq $script:noteWindow
        if ($shown) { [void](Set-Front $script:noteWindow); [void](Send-Keys $NoMods $VkEscape); [void](Wait-Until { (Get-NoteWindow) -eq [IntPtr]::Zero } 4000) }
        "note shown: $shown; note in front by itself: $front"
    }
    'Alt+Tab' = {
        $away = Set-Front $recorder.Hwnd
        Start-Sleep -Milliseconds 300
        [void](Send-Keys ([uint16[]]@($VkAlt)) $VkTab)
        "away in the key recorder: $away"
    }
    'its taskbar button' = {
        $away = Set-Front $recorder.Hwnd
        Start-Sleep -Milliseconds 300
        $button = Find-ExplorerButton
        if (-not $button) { return "away: $away; no taskbar button for File Explorer among: $((Get-TaskbarButtons | ForEach-Object Name) -join ', ')" }
        $r = $button.Rect
        $taken = Invoke-Click ($r.X + $r.Width / 2) ($r.Y + $r.Height / 2)
        "away: $away; clicked '$($button.Name)', events taken: $taken"
    }
    'minimize, then its taskbar button' = {
        [void](Send-ToWindow $e1.Hwnd { Send-Keys ([uint16[]]@($VkLWin)) $VkDown })
        $min = Wait-Until { $M::IsIconic($e1.Hwnd) } 2000
        if (-not $min) { [void](Send-Keys ([uint16[]]@($VkLWin)) $VkDown); $min = Wait-Until { $M::IsIconic($e1.Hwnd) } 2000 }
        Start-Sleep -Milliseconds 300
        $button = Find-ExplorerButton
        if (-not $button) { return "minimized: $min; no taskbar button" }
        $r = $button.Rect
        $taken = Invoke-Click ($r.X + $r.Width / 2) ($r.Y + $r.Height / 2)
        "minimized: $min; clicked '$($button.Name)', events taken: $taken"
    }
    'a new window, then closing it' = {
        [void](Send-ToWindow $e1.Hwnd { Send-Keys ([uint16[]]@($VkControl)) $VkN })
        $script:e2 = $null
        [void](Wait-Until { $f = $N::GetForegroundWindow(); $f -ne $e1.Hwnd -and $N::ClassName($f) -eq 'CabinetWClass' } 6000)
        $e2 = $N::GetForegroundWindow()
        Start-Sleep -Milliseconds 800
        $p = Invoke-NotePress $e2 $routes
        if ($p.Box) { [void](Send-Keys $NoMods $VkEscape) }
        Start-Sleep -Milliseconds 300
        [void](Send-ToWindow $e2 { Send-Keys ([uint16[]]@($VkControl)) $VkW })
        "in the new window: $(Format-Press $p)"
    }
    'a new tab, then closing it' = {
        [void](Send-ToWindow $e1.Hwnd { Send-Keys ([uint16[]]@($VkControl)) $VkT })
        Start-Sleep -Milliseconds 1500
        $p = Invoke-NotePress $e1.Hwnd $routes -NoRenameBox -wait 2500
        Start-Sleep -Milliseconds 300
        [void](Send-ToWindow $e1.Hwnd { Send-Keys ([uint16[]]@($VkControl)) $VkW })
        Start-Sleep -Milliseconds 800
        "in the new tab, which shows Home: $(Format-Press $p)"
    }
    'File Explorer restarting' = {
        Get-Process explorer -ErrorAction SilentlyContinue | Stop-Process -Force
        $back = Wait-Until { $M::FindWindowW('Shell_TrayWnd', $null) -ne [IntPtr]::Zero -and (Get-Process explorer -ErrorAction SilentlyContinue) } 15000
        if (-not $back) { Start-Process explorer.exe; $back = Wait-Until { $M::FindWindowW('Shell_TrayWnd', $null) -ne [IntPtr]::Zero } 15000 }
        Start-Sleep -Seconds 2
        $script:e1 = Open-Explorer $routes
        "the shell came back by itself: $back"
    }
}

$routeSummary = @()
foreach ($route in $leave.Keys) {
    if (-not (Test-Part $route)) { continue }
    $bad = 0
    for ($i = 1; $i -le $Times; $i++) {
        try {
            Close-OtherExplorers
            if (-not (Set-Front $e1.Hwnd)) { $script:e1 = Open-Explorer $routes }
            Start-Sleep -Milliseconds 300
            $how = & $leave[$route]
            $back = Wait-Until { $N::GetForegroundWindow() -eq $e1.Hwnd } 3000
            $frontNow = Get-WindowInfo $N::GetForegroundWindow()
            if (-not $back) { [void](Set-Front $e1.Hwnd) }
            Start-Sleep -Milliseconds 300
            $p = Invoke-NotePress $e1.Hwnd $routes
            if ($p.Box) { [void](Send-ToWindow $e1.Hwnd { Send-Keys $NoMods $VkEscape }) }
            if (-not $p.Made) { $bad++ }
            Add-Result 'Lead 1' "Back by $route, try $i" $p.Made "back in File Explorer by the route itself: $back (front then: $frontNow); $how; press: $(Format-Press $p)"
            Start-Sleep -Milliseconds 300
            Clear-NewNotes
        }
        catch { $bad++; Add-Result 'Lead 1' "Back by $route, try $i" $false $_.Exception.Message }
    }
    $routeSummary += "${route}: $($Times - $bad) of $Times"
}
Add-Result 'Lead 1' 'Summary: presses that made a note after each route' $null ($routeSummary -join '; ')

# ----- Hand checks 32 to 36 and 41 -----
$H3 = if (Test-Part 'hand') { [Math]::Min($Times, 3) } else { 0 }
$HT = if (Test-Part 'hand') { $Times } else { 0 }
if (-not (Set-Front $e1.Hwnd)) { $script:e1 = Open-Explorer $routes }

# 32: a title typed after the hotkey gives a note named with # and the title, shown with no extension.
for ($i = 1; $i -le $H3; $i++) {
    try {
        [void](Set-Front $e1.Hwnd)
        $p = Invoke-NotePress $e1.Hwnd $routes
        $title = "Groceries $i"
        $outcome = if ($p.Box) { Complete-Title $e1.Hwnd $routes $title } else { 'no rename box' }
        $item = $e1.Window.Document.Folder.ParseName("#$title.xnote")
        $shown = if ($item) { "shown as '$($item.Name)', type '$($item.Type)'" } else { 'not found' }
        Add-Result 'Hand check 32' "Try $i" ($p.Made -and $outcome -match "final name #${title}: True" -and $item -and $item.Name -eq "#$title") "$(Format-Press $p); $outcome; $shown"
    }
    catch { Add-Result 'Hand check 32' "Try $i" $false $_.Exception.Message }
}

# 33: Alt+Tab into File Explorer and press at once.
for ($i = 1; $i -le $HT; $i++) {
    try {
        Clear-NewNotes
        [void](Set-Front $recorder.Hwnd); Start-Sleep -Milliseconds 300
        [void](Send-Keys ([uint16[]]@($VkAlt)) $VkTab)
        $back = Wait-Until { $N::GetForegroundWindow() -eq $e1.Hwnd } 1500
        $p = Invoke-NotePress $e1.Hwnd $routes
        if ($p.Box) { [void](Send-Keys $NoMods $VkEscape) }
        Add-Result 'Hand check 33' "Try $i" $p.Made "back by Alt+Tab: $back; $(Format-Press $p)"
    }
    catch { Add-Result 'Hand check 33' "Try $i" $false $_.Exception.Message }
}

# 34: in another program the keys reach that program and no note is made.
for ($i = 1; $i -le $HT; $i++) {
    try {
        Clear-NewNotes
        [void](Set-Front $recorder.Hwnd); Start-Sleep -Milliseconds 300
        $keysBefore = if (Test-Path $recorder.File) { @(Get-Content $recorder.File).Count } else { 0 }
        $p = Invoke-NotePress $recorder.Hwnd $routes -wait 1500
        Start-Sleep -Milliseconds 300
        $keys = if (Test-Path $recorder.File) { @(Get-Content $recorder.File | Select-Object -Skip $keysBefore) -join ' | ' } else { '' }
        $got = $keys -match 'N, Shift, Control, Alt'
        Add-Result 'Hand check 34' "Try $i" ((-not $p.Made) -and $got -and $p.Log -notmatch 'hotkey pressed') "the key recorder got: $keys; $(Format-Press $p)"
    }
    catch { Add-Result 'Hand check 34' "Try $i" $false $_.Exception.Message }
}

# 35: on the desktop a note appears with its name open for typing; it is then deleted.
$desktop = [Environment]::GetFolderPath('Desktop')
for ($i = 1; $i -le $H3; $i++) {
    try {
        [void](Set-Front $e1.Hwnd)
        [void](Send-Keys ([uint16[]]@($VkLWin)) $VkD)
        $onDesktop = Wait-Until { $N::ClassName($N::GetForegroundWindow()) -in 'Progman', 'WorkerW' } 3000
        $front = $N::GetForegroundWindow()
        Start-Sleep -Milliseconds 500
        $p = Invoke-NotePress $front $desktop -NoRenameBox
        Start-Sleep -Milliseconds 1500
        $editing = @(@($N::TopWindows()) + @($front) | Where-Object { $N::ClassName($_) -in 'Progman', 'WorkerW' } | ForEach-Object { $M::EditBox($_) } | Where-Object { $_ }) -join ', '
        if ($p.Made) { [void](Send-Keys $NoMods $VkEscape); Start-Sleep -Milliseconds 300; Remove-Item -LiteralPath (Join-Path $desktop $p.Note) -Force -ErrorAction SilentlyContinue }
        [void](Send-Keys ([uint16[]]@($VkLWin)) $VkD)
        Add-Result 'Hand check 35' "Try $i" ($onDesktop -and $p.Made) "desktop active: $onDesktop; name open for typing: $editing; $(Format-Press $p)"
    }
    catch { Add-Result 'Hand check 35' "Try $i" $false $_.Exception.Message }
}

# 36: in This PC no note is made and a notification says why.
for ($i = 1; $i -le $H3; $i++) {
    try {
        if (-not (Set-Front $e1.Hwnd)) { $script:e1 = Open-Explorer $routes }
        $e1.Window.Navigate2('shell:MyComputerFolder')
        Start-Sleep -Seconds 2
        $p = Invoke-NotePress $e1.Hwnd $routes -NoRenameBox -wait 2000
        Add-Result 'Hand check 36' "Try $i" ((-not $p.Made) -and $p.Log -match 'no note' -and $p.Log -match 'notice: Open a folder first.*taken by Windows: True') (Format-Press $p)
        $e1.Window.Navigate2($routes)
        Start-Sleep -Seconds 2
    }
    catch { Add-Result 'Hand check 36' "Try $i" $false $_.Exception.Message }
}

# 41: in another program's Save dialog nothing comes from Explorer Note.
for ($i = 1; $i -le $H3; $i++) {
    try {
        $before = @($N::TopWindows())
        $saver = Start-Process powershell.exe -ArgumentList '-NoProfile', '-Command', 'Add-Type -AssemblyName System.Windows.Forms; [void](New-Object Windows.Forms.SaveFileDialog).ShowDialog()' -PassThru
        $script:saveDialog = $null
        [void](Wait-Until { $script:saveDialog = @($N::TopWindows() | Where-Object { $N::ProcessOf($_) -eq $saver.Id -and $N::ClassName($_) -eq '#32770' }) | Select-Object -First 1; $null -ne $script:saveDialog } 15000)
        if (-not $script:saveDialog) { throw 'no Save dialog' }
        [void](Set-Front ([IntPtr]$script:saveDialog)); Start-Sleep -Milliseconds 500
        $p = Invoke-NotePress ([IntPtr]$script:saveDialog) $routes -NoRenameBox -wait 1500
        [void](Send-Keys $NoMods $VkEscape)
        [void]$saver.WaitForExit(5000); if (-not $saver.HasExited) { $saver.Kill() }
        Add-Result 'Hand check 41' "Try $i" ((-not $p.Made) -and $p.Log -notmatch 'hotkey pressed') (Format-Press $p)
    }
    catch { Add-Result 'Hand check 41' "Try $i" $false $_.Exception.Message }
}

# ----- Every change of the active window, set beside the app's record of it -----
$changes = $poll.Stop()
$cmp = Compare-FrontEvents $changes $mark0
Add-Result 'Lead 1' 'Every change of the active window has its event in the app''s log' ($cmp.Other -eq 0) "changes seen by the poll: $($cmp.Seen); active window lines in the app's log: $($cmp.Logged); changes with no log line within a second: $($cmp.Missed.Count), of which $($cmp.Own) right after this script's own switch and $($cmp.Other) otherwise: $(($cmp.Missed | Select-Object -First 25) -join ' | ')"
$app2 = Get-AppProcess
Add-Result 'Setup' 'The same app process ran from start to end' ($null -ne $app2 -and $app2.Id -eq $app.Id) "start $($app.Id), end $(if ($app2) { $app2.Id } else { 'none' }); errors in the log: $((Get-LogSince 0 'ERROR').Count)"
Save-Evidence 'hotkey' $changes
try { $recorder.Process.Kill() } catch { }
