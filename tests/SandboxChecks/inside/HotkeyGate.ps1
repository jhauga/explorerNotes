# The hotkey gate, with real keys and clicks and the app's detailed log on. It does not wait for the Sandbox's start-up
# console to come and go, so the first presses meet experiment F's way 1. Then:
# - way 2: a note opened with Enter stays behind File Explorer, and the hotkey is pressed in File Explorer;
# - each route away from File Explorer and back: a press while away makes nothing, and the key recorder gets the keys;
#   a press after coming back makes a note;
# - This PC, a zip folder and a read-only folder: no note, a reason in the log and a notification, and the next press in
#   a normal folder makes one;
# - File Explorer not answering, its threads suspended: the press ends with "did not answer" within a few seconds, and
#   the next press, once it answers again, makes a note;
# - a soak: at least 100 presses across two windows, two tabs and three folders, routes mixed in, a title typed each time.
# Every press in File Explorer must make exactly one note, in the folder of the active tab, and no other press any. The
# gate also needs the same app process at the end and no error line in the log. $Times comes from Run-Inside.ps1.

. (Join-Path $PSScriptRoot 'Repro.ps1')
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class SbThreads {
    [DllImport("kernel32.dll", SetLastError = true)] public static extern IntPtr OpenThread(uint access, bool inherit, uint threadId);
    [DllImport("kernel32.dll", SetLastError = true)] public static extern uint SuspendThread(IntPtr thread);
    [DllImport("kernel32.dll", SetLastError = true)] public static extern uint ResumeThread(IntPtr thread);
    [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr handle);
}
'@

Disable-SmartAppControl
Set-DetailedLog
$app = Install-App
Add-Result 'Setup' 'The app is installed with --install --quiet and runs' ($null -ne $app) ((Get-LogSince 0 'start:') -join ' ')
[void](Request-Host 'minimized')
$poll = New-Object FrontWatcher
$poll.Start()

$root = Join-Path $Scratch 'gate'
$folders = @{}
foreach ($f in 'f1', 'f2', 'f3') { $folders[$f] = Join-Path $root $f; New-Item -ItemType Directory -Force $folders[$f] | Out-Null }
$all = @($folders.Values)
$tally = @{ InExplorer = 0; Good = 0; Elsewhere = 0; ElsewhereMade = 0; Titled = 0 }

function Get-Counts { $c = @{}; foreach ($f in $all) { $c[$f] = (Get-Notes $f).Count }; $c }

# A press in File Explorer: exactly one new note, in the folder expected, and none anywhere else. With -Title, the
# title is typed and Enter pressed, and File Explorer's Rename message, if it comes, is closed.
function Test-ExplorerPress([IntPtr]$window, [string]$folder, [string]$area, [string]$check, [string]$title) {
    $before = Get-Counts
    $p = Invoke-NotePress $window $folder
    Start-Sleep -Milliseconds 200
    $after = Get-Counts
    $others = @($all | Where-Object { $_ -ne $folder -and $after[$_] -ne $before[$_] })
    $exactlyOne = ($after[$folder] - $before[$folder]) -eq 1 -and $others.Count -eq 0
    $script:tally.InExplorer++
    if ($exactlyOne) { $script:tally.Good++ }
    $named = ''
    if ($title -and $p.Box) {
        [void](Send-ToWindow $window { $N::Text($title) })
        Start-Sleep -Milliseconds 120
        [void](Send-ToWindow $window { Send-Keys $NoMods $VkEnter })
        $script:dialog = $null
        if (Wait-Until { $script:dialog = @(Get-ExplorerDialogs | Where-Object { $N::Title($_) -eq 'Rename' }) | Select-Object -First 1; $null -ne $script:dialog } 1500) {
            [void](Set-Front ([IntPtr]$script:dialog)); [void](Send-Keys $NoMods $VkEnter)
            [void](Wait-Until { $N::GetForegroundWindow() -eq $window } 2000)
        }
        $ok = Wait-Until { Test-Path -LiteralPath (Join-Path $folder "#$title.xnote") } 3000
        if ($ok) { $script:tally.Titled++ }
        $named = "; named #${title}: $ok"
    }
    elseif ($p.Box) { [void](Send-Keys $NoMods $VkEscape) }
    Add-Result $area $check $exactlyOne "$(Format-Press $p); exactly one new note there and none elsewhere: $exactlyOne$named"
    $exactlyOne
}

# A press anywhere else: no note in any folder.
function Test-ElsewherePress([IntPtr]$window, [string]$area, [string]$check, [string]$extra = '') {
    $before = Get-Counts
    $p = Invoke-NotePress $window $folders.f1 -NoRenameBox -wait 1200
    $after = Get-Counts
    $made = @($all | Where-Object { $after[$_] -ne $before[$_] }).Count -gt 0
    $script:tally.Elsewhere++
    if ($made) { $script:tally.ElsewhereMade++ }
    Add-Result $area $check (-not $made -and $p.Sent -gt 0) "$(Format-Press $p); a note made anywhere: $made$extra"
}

function Select-In($view, [string]$name) {
    $item = $view.Window.Document.Folder.ParseName($name)
    $view.Window.Document.SelectItem($item, 1 -bor 4 -bor 8 -bor 16)
    Start-Sleep -Milliseconds 300
}

$recorder = Start-KeyRecorder (Join-Path $Results 'gate-recorder-keys.txt')
function Get-RecorderKeys { if (Test-Path $recorder.File) { @(Get-Content $recorder.File) } else { @() } }

# ----- Way 1: presses right after the first File Explorer window opens -----
$w1 = Open-Explorer $folders.f1
for ($i = 1; $i -le 5; $i++) {
    Start-Sleep -Milliseconds 600
    [void](Test-ExplorerPress $w1.Hwnd $folders.f1 'Way 1' "Press $i in the first seconds of the session" '')
}

# ----- Way 2: a note opened with Enter stays behind File Explorer -----
[System.IO.File]::WriteAllText((Join-Path $folders.f1 '#Behind.xnote'), 'Behind', $utf8)
[void](Wait-Until { $null -ne (Find-ExplorerItem $w1.Hwnd '#Behind') } 5000)
for ($i = 1; $i -le $Times; $i++) {
    try {
        [void](Set-Front $w1.Hwnd)
        Select-In $w1 '#Behind.xnote'
        [void](Send-ToWindow $w1.Hwnd { Send-Keys $NoMods $VkEnter })
        [void](Wait-Until { (Get-NoteWindow) -ne [IntPtr]::Zero } 6000)
        Start-Sleep -Milliseconds 700
        $behind = $N::GetForegroundWindow() -eq $w1.Hwnd
        if ($behind) { [void](Test-ExplorerPress $w1.Hwnd $folders.f1 'Way 2' "A note behind File Explorer, then a press in File Explorer, try $i" '') }
        else { Add-Result 'Way 2' "A note behind File Explorer, try $i" $null "the note came to the front this time: $(Get-WindowInfo $N::GetForegroundWindow())" }
        $note = Get-NoteWindow
        if ($note -ne [IntPtr]::Zero) { [void](Set-Front $note); [void](Send-Keys $NoMods $VkEscape); [void](Wait-Until { (Get-NoteWindow) -eq [IntPtr]::Zero } 4000) }
    }
    catch { Add-Result 'Way 2' "Try $i" $false $_.Exception.Message }
}

# ----- Routes, both ways: a press while away makes nothing, and one after coming back makes a note -----
[System.IO.File]::WriteAllText((Join-Path $folders.f1 'a.txt'), 'route', $utf8)
[System.IO.File]::WriteAllText((Join-Path $folders.f1 'unknown.zzz'), 'route', $utf8)
[void](Wait-Until { $null -ne (Find-ExplorerItem $w1.Hwnd 'a.txt') } 5000)
$away = [ordered]@{
    'the key recorder, by Alt+Tab' = { [void](Set-Front $recorder.Hwnd); $recorder.Hwnd }
    'Properties' = { Select-In $w1 'a.txt'; [void](Send-Keys ([uint16[]]@($VkAlt)) $VkEnter); $script:d = $null; [void](Wait-Until { $script:d = @(Get-ExplorerDialogs | Where-Object { $N::Title($_) -match 'Properties' }) | Select-Object -First 1; $null -ne $script:d } 5000); [IntPtr]$script:d }
    'the delete confirmation' = { Select-In $w1 'a.txt'; [void](Send-Keys ([uint16[]]@($VkShift)) $VkDelete); $script:d = $null; [void](Wait-Until { $script:d = @(Get-ExplorerDialogs) | Select-Object -First 1; $null -ne $script:d } 5000); [IntPtr]$script:d }
    'the Open with window' = { Select-In $w1 'unknown.zzz'; [void](Send-Keys $NoMods $VkEnter); $script:d = $null; [void](Wait-Until { $f = $N::GetForegroundWindow(); if ($f -ne $w1.Hwnd -and $f -ne [IntPtr]::Zero -and $N::ClassName($f) -ne 'CabinetWClass') { $script:d = $f }; $null -ne $script:d } 15000); [IntPtr]$script:d }
}
foreach ($route in $away.Keys) {
    for ($i = 1; $i -le [Math]::Min($Times, 5); $i++) {
        try {
            [void](Set-Front $w1.Hwnd); Start-Sleep -Milliseconds 300
            $there = & $away[$route]
            if (-not $there -or $there -eq [IntPtr]::Zero) { Add-Result 'Routes' "Away in $route, try $i" $false 'it did not open'; continue }
            [void](Wait-Until { $N::GetForegroundWindow() -eq $there } 3000)
            Start-Sleep -Milliseconds 400
            $keysBefore = (Get-RecorderKeys).Count
            Test-ElsewherePress $there 'Routes' "A press in $route, try $i" ''
            if ($route -match 'recorder') {
                Start-Sleep -Milliseconds 300
                $got = (Get-RecorderKeys | Select-Object -Skip $keysBefore) -join ' | '
                Add-Result 'Routes' "The key recorder got the keys, try $i" ($got -match 'N, Shift, Control, Alt') $got
                [void](Send-Keys ([uint16[]]@($VkAlt)) $VkTab)
            }
            elseif ($route -match 'Open with') { [void](Set-Front $there); [void](Send-Keys ([uint16[]]@($VkAlt)) $VkF4) }
            else { [void](Set-Front $there); [void](Send-Keys $NoMods $VkEscape) }
            $back = Wait-Until { $N::GetForegroundWindow() -eq $w1.Hwnd } 4000
            if (-not $back) { Get-Process OpenWith -ErrorAction SilentlyContinue | Stop-Process -Force; [void](Set-Front $w1.Hwnd) }
            Start-Sleep -Milliseconds 300
            [void](Test-ExplorerPress $w1.Hwnd $folders.f1 'Routes' "Back from $route by itself: $back, then a press, try $i" '')
        }
        catch { Add-Result 'Routes' "$route, try $i" $false $_.Exception.Message }
    }
}

# ----- Places that cannot hold a note, then a normal folder -----
$zip = Join-Path $root 'archive.zip'
Compress-Archive -Path (Join-Path $folders.f1 'a.txt') -DestinationPath $zip -Force
$readOnly = Join-Path $root 'read-only'
New-Item -ItemType Directory -Force $readOnly | Out-Null
& icacls.exe $readOnly /deny "$($env:USERNAME):(WD,AD)" | Out-Null
$places = [ordered]@{ 'This PC' = 'shell:MyComputerFolder'; 'a zip folder' = $zip; 'a read-only folder' = $readOnly }
foreach ($place in $places.Keys) {
    for ($i = 1; $i -le [Math]::Min($Times, 3); $i++) {
        try {
            [void](Set-Front $w1.Hwnd)
            $w1.Window.Navigate2($places[$place]); Start-Sleep -Seconds 2
            $mark = Get-LogMark
            Test-ElsewherePress $w1.Hwnd 'Places' "A press in $place, try $i"
            $why = (Get-LogSince $mark 'no note|notice') -join ' / '
            Add-Result 'Places' "The reason is logged and told, try $i" ($why -match 'no note' -and $why -match 'notice:') $why
            $w1.Window.Navigate2($folders.f1); Start-Sleep -Seconds 2
            [void](Test-ExplorerPress $w1.Hwnd $folders.f1 'Places' "Then a press in a normal folder, try $i" '')
        }
        catch { Add-Result 'Places' "$place, try $i" $false $_.Exception.Message }
    }
}
& icacls.exe $readOnly /remove:d "$($env:USERNAME)" | Out-Null

# ----- File Explorer not answering -----
function Set-ExplorerFrozen([bool]$frozen) {
    $count = 0
    foreach ($p in Get-Process explorer -ErrorAction SilentlyContinue) {
        foreach ($t in $p.Threads) {
            $h = [SbThreads]::OpenThread(0x0002, $false, [uint32]$t.Id)
            if ($h -ne [IntPtr]::Zero) { if ($frozen) { [void][SbThreads]::SuspendThread($h) } else { [void][SbThreads]::ResumeThread($h) }; [void][SbThreads]::CloseHandle($h); $count++ }
        }
    }
    $count
}
for ($i = 1; $i -le [Math]::Min($Times, 3); $i++) {
    try {
        [void](Set-Front $w1.Hwnd); Start-Sleep -Milliseconds 500
        $before = Get-Counts
        $mark = Get-LogMark
        $threads = Set-ExplorerFrozen $true
        $sent = Send-Keys $NoteChord $VkN
        $answer = Wait-Until { (Get-LogSince $mark) -match 'did not answer' } 8000
        $lines = (Get-LogSince $mark 'hotkey|no note|answer') -join ' / '
        [void](Set-ExplorerFrozen $false)
        Start-Sleep -Seconds 2
        $made = @($all | Where-Object { (Get-Notes $_).Count -ne $before[$_] }).Count -gt 0
        Add-Result 'Not answering' "File Explorer frozen ($threads threads), then a press, try $i" ($answer -and -not $made) "sent $sent; the log said it did not answer: $answer; a note made: $made; log: $lines"
        [void](Set-Front $w1.Hwnd); Start-Sleep -Milliseconds 500
        [void](Test-ExplorerPress $w1.Hwnd $folders.f1 'Not answering' "Once it answers again, a press, try $i" '')
    }
    catch { [void](Set-ExplorerFrozen $false); Add-Result 'Not answering' "Try $i" $false $_.Exception.Message }
}

# ----- Soak: two windows, two tabs, three folders, routes mixed in, a title typed each time -----
[void](Set-Front $w1.Hwnd)
[void](Send-ToWindow $w1.Hwnd { Send-Keys ([uint16[]]@($VkControl)) $VkT }); Start-Sleep -Milliseconds 1500
[void](Send-ToWindow $w1.Hwnd { Send-Keys ([uint16[]]@($VkControl)) $VkL }); Start-Sleep -Milliseconds 300
[void](Send-ToWindow $w1.Hwnd { $N::Text($folders.f2) }); [void](Send-ToWindow $w1.Hwnd { Send-Keys $NoMods $VkEnter })
[void](Wait-Until { @(Get-Views | Where-Object { $_.Hwnd -eq $w1.Hwnd -and $_.Path -ieq $folders.f2 }).Count -gt 0 } 5000)
$w1Tab = 'f2'
$w2 = Open-Explorer $folders.f3
foreach ($f in $all) { [System.IO.File]::WriteAllText((Join-Path $f 'p.txt'), 'properties', $utf8) }
Start-Sleep -Seconds 2
# The folder a File Explorer window shows in its active tab, from its title, which File Explorer sets to that folder's
# name, followed by " and 1 more tab" when the window has more than one: a reading of File Explorer's own, apart from
# how the app finds the active tab.
function Get-TabFolder([IntPtr]$window) {
    $title = ($N::Title($window) -replace ' - File Explorer$', '') -replace ' and \d+ more tabs?$', ''
    if ($folders.ContainsKey($title)) { $folders[$title] } else { $null }
}
$soakPresses = [Math]::Max(100, $Times * 10)
$soakGood = 0; $soakTried = 0; $skipped = 0
for ($i = 1; $i -le $soakPresses; $i++) {
    try {
        # Where this press goes, and how the script gets there.
        switch ($i % 4) {
            0 { [void](Set-Front $recorder.Hwnd); Start-Sleep -Milliseconds 200; [void](Send-Keys ([uint16[]]@($VkAlt)) $VkTab); [void](Wait-Until { $N::GetForegroundWindow() -in $w1.Hwnd, $w2.Hwnd } 2000) }
            1 { [void](Set-Front $w2.Hwnd) }
            2 { [void](Set-Front $w1.Hwnd); [void](Send-ToWindow $w1.Hwnd { Send-Keys ([uint16[]]@($VkControl)) $VkTab }); Start-Sleep -Milliseconds 700 }
            3 {
                [void](Set-Front $w1.Hwnd)
                $tabFolder = Get-TabFolder $w1.Hwnd
                $tab = @(Get-Views | Where-Object { $_.Hwnd -eq $w1.Hwnd -and $_.Path -ieq $tabFolder }) | Select-Object -First 1
                if ($tab) {
                    Select-In $tab 'p.txt'
                    [void](Send-Keys ([uint16[]]@($VkAlt)) $VkEnter); Start-Sleep -Milliseconds 900
                    $d = @(Get-ExplorerDialogs | Where-Object { $N::Title($_) -match 'Properties' }) | Select-Object -First 1
                    if ($d) { [void](Set-Front ([IntPtr]$d)); [void](Send-Keys $NoMods $VkEscape) }
                    [void](Wait-Until { $N::GetForegroundWindow() -eq $w1.Hwnd } 2000)
                }
            }
        }
        Start-Sleep -Milliseconds 300
        $front = $N::GetForegroundWindow()
        $folder = if ($front -eq $w2.Hwnd -or $front -eq $w1.Hwnd) { Get-TabFolder $front } else { $null }
        if (-not $folder) { Add-Result 'Soak' "Press $i" $null "not in one of the check's File Explorer folders before the press: $(Get-WindowInfo $front -WithTitle); skipped"; $skipped++; if ($skipped -le 30) { $soakPresses++ }; continue }
        $soakTried++
        if (Test-ExplorerPress $front $folder 'Soak' "Press $i in $(Split-Path $folder -Leaf)" "Soak $i") { $soakGood++ }
        if ($i % 10 -eq 0) { foreach ($f in $all) { Get-ChildItem $f -Filter '#New Note*.xnote' -Force | Remove-Item -Force -ErrorAction SilentlyContinue } }
    }
    catch { Add-Result 'Soak' "Press $i" $false $_.Exception.Message }
}
Add-Result 'Soak' 'Summary' ($soakGood -eq $soakTried -and $soakTried -ge 100) "$soakGood of $soakTried presses made exactly one note in the right folder; $skipped times the script was not in one of its File Explorer folders before a press and tried again"

# ----- The gate -----
$changes = $poll.Stop()
$app2 = Get-AppProcess
$errors = @(Get-LogSince 0 | Where-Object { $_ -cmatch ' ERROR ' })
$same = $null -ne $app2 -and $app2.Id -eq $app.Id
$met = $tally.Good -eq $tally.InExplorer -and $tally.ElsewhereMade -eq 0 -and $same -and $errors.Count -eq 0
Add-Result 'Gate' 'Every press in File Explorer made exactly one note in the right folder; none elsewhere; the same process; no error line' $met "presses in File Explorer: $($tally.InExplorer), each with exactly one note in the right folder: $($tally.Good); presses elsewhere: $($tally.Elsewhere), of which made a note: $($tally.ElsewhereMade); titles typed and named: $($tally.Titled); same process from start to end: $same ($($app.Id), $(if ($app2) { $app2.Id } else { 'none' })); error lines: $($errors.Count) $(($errors | Select-Object -First 3) -join ' / ')"
Save-Evidence 'gate' $changes
try { $recorder.Process.Kill() } catch { }
