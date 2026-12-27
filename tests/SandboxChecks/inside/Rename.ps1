# The rename, with real typing and the app's detailed log on: from each press of the hotkey until three seconds after
# the title is finished, no window of class #32770 owned by File Explorer may exist, and the note must end with the
# right name. Nine variants, $Times rounds of each, mixed: Enter; a click elsewhere to finish; Esc; Enter with the name
# unchanged; Ctrl+A then a title; a title already taken; a title typed with its own #; the desktop; a second tab.
# Each try also records the time from the press to the name being open for typing, whether File Explorer's list shows
# the final name, and whether the hotkey still works. Then five presses with the title typed at once, without waiting
# for the name to open, show where keys typed in that gap go.

. (Join-Path $PSScriptRoot 'Repro.ps1')
Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;

// Looks every 10 milliseconds, on a thread of its own, for any window of class #32770 that File Explorer owns.
public sealed class DialogSpy {
    public delegate bool EnumProc(IntPtr hwnd, IntPtr lParam);
    [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc proc, IntPtr lParam);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr hwnd);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr hwnd, out uint processId);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassNameW(IntPtr hwnd, StringBuilder name, int max);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowTextW(IntPtr hwnd, StringBuilder text, int max);
    readonly List<string> _seen = new List<string>();
    readonly HashSet<IntPtr> _known = new HashSet<IntPtr>();
    readonly HashSet<uint> _explorers;
    volatile bool _stop;
    Thread _worker;
    public DialogSpy(uint[] explorers) { _explorers = new HashSet<uint>(explorers); }
    public void Start() {
        _worker = new Thread(() => {
            while (!_stop) {
                EnumWindows((h, l) => {
                    uint p; GetWindowThreadProcessId(h, out p);
                    if (_explorers.Contains(p) && IsWindowVisible(h)) {
                        var c = new StringBuilder(64); GetClassNameW(h, c, 64);
                        if (c.ToString() == "#32770" && !_known.Contains(h)) {
                            _known.Add(h); var t = new StringBuilder(256); GetWindowTextW(h, t, 256);
                            lock (_seen) _seen.Add(DateTime.Now.ToString("HH:mm:ss.fff") + " '" + t + "'");
                        }
                    }
                    return true;
                }, IntPtr.Zero);
                Thread.Sleep(10);
            }
        });
        _worker.IsBackground = true;
        _worker.Start();
    }
    public string[] Take() { lock (_seen) { var a = _seen.ToArray(); _seen.Clear(); return a; } }
    public void Stop() { _stop = true; _worker.Join(1000); }
}
'@

Disable-SmartAppControl
Set-DetailedLog
$app = Install-App
Add-Result 'Setup' 'The app is installed with --install --quiet and runs' ($null -ne $app) ((Get-LogSince 0 'start:') -join ' ')
[void](Request-Host 'minimized')
$root = Join-Path $Scratch 'rename'
$r1 = Join-Path $root 'r1'; $r2 = Join-Path $root 'r2'
New-Item -ItemType Directory -Force $r1, $r2 | Out-Null
$desktop = [Environment]::GetFolderPath('Desktop')
$view = Open-Explorer $r1
Start-Sleep -Seconds 8
# A second tab, on r2; the first tab stays on r1.
[void](Set-Front $view.Hwnd)
[void](Send-ToWindow $view.Hwnd { Send-Keys ([uint16[]]@($VkControl)) $VkT }); Start-Sleep -Milliseconds 1500
[void](Send-ToWindow $view.Hwnd { Send-Keys ([uint16[]]@($VkControl)) $VkL }); Start-Sleep -Milliseconds 300
[void](Send-ToWindow $view.Hwnd { $N::Text($r2) }); [void](Send-ToWindow $view.Hwnd { Send-Keys $NoMods $VkEnter })
[void](Wait-Until { @(Get-Views | Where-Object { $_.Hwnd -eq $view.Hwnd -and $_.Path -ieq $r2 }).Count -gt 0 } 5000)
[void](Send-ToWindow $view.Hwnd { Send-Keys ([uint16[]]@($VkControl)) $VkTab }); Start-Sleep -Milliseconds 800
$explorers = [uint32[]]@(Get-Process explorer | ForEach-Object { [uint32]$_.Id })
$spy = New-Object DialogSpy (, $explorers)
$spy.Start()

function Get-TabFolder { $title = ($N::Title($view.Hwnd) -replace ' - File Explorer$', '') -replace ' and \d+ more tabs?$', ''; if ($title -eq 'r2') { $r2 } elseif ($title -eq 'r1') { $r1 } else { $null } }
function Switch-Tab([string]$want) { for ($k = 0; $k -lt 3 -and (Get-TabFolder) -ne $want; $k++) { [void](Send-ToWindow $view.Hwnd { Send-Keys ([uint16[]]@($VkControl)) $VkTab }); Start-Sleep -Milliseconds 700 }; (Get-TabFolder) -eq $want }
function Remove-Placeholders([string]$folder) { Get-ChildItem $folder -Filter '#New Note*.xnote' -Force -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue }
function Find-DesktopBox { @($N::TopWindows() | Where-Object { $N::ClassName($_) -in 'Progman', 'WorkerW' } | Where-Object { $M::EditBox($_) }) | Select-Object -First 1 }

$variants = 'Enter', 'a click elsewhere', 'Esc', 'Enter with the name unchanged', 'Ctrl+A then a title', 'a title already taken', 'a title with its own #', 'the desktop', 'a second tab'
$good = 0; $tries = 0; $readyTimes = @(); $listedCount = 0; $listedTries = 0
for ($round = 1; $round -le $Times; $round++) {
    foreach ($variant in $variants) {
        $tries++
        try {
            $onDesktop = $variant -eq 'the desktop'
            $folder = if ($variant -eq 'a second tab') { $r2 } elseif ($onDesktop) { $desktop } else { $r1 }
            [void](Set-Front $view.Hwnd)
            if (-not $onDesktop -and -not (Switch-Tab $folder)) { throw "could not show $(Split-Path $folder -Leaf) in the window" }
            $title = switch ($variant) {
                'Enter' { "Enter $round" } 'a click elsewhere' { "Click $round" } 'Esc' { "Esc $round" } 'Ctrl+A then a title' { "All $round" }
                'a title already taken' { "Taken $round" } 'a title with its own #' { "#Own $round" } 'the desktop' { "Desk $round" } 'a second tab' { "Tab $round" } default { '' } }
            $expected = switch ($variant) {
                'Esc' { '#New Note.xnote' } 'Enter with the name unchanged' { '#New Note.xnote' } 'a title already taken' { "#Taken $round (2).xnote" }
                'a title with its own #' { "#Own $round.xnote" } default { "#$title.xnote" } }
            if ($variant -eq 'a title already taken') { [System.IO.File]::WriteAllText((Join-Path $folder "#Taken $round.xnote"), 'already here', $utf8); Start-Sleep -Milliseconds 1200 }
            $front = $view.Hwnd
            if ($onDesktop) {
                [void](Send-Keys ([uint16[]]@($VkLWin)) $VkD)
                [void](Wait-Until { $N::ClassName($N::GetForegroundWindow()) -in 'Progman', 'WorkerW' } 3000)
                $front = $N::GetForegroundWindow(); Start-Sleep -Milliseconds 500
            }
            $mark = Get-LogMark
            [void]$spy.Take()
            $before = Get-Notes $folder
            $pressed = Get-Date
            [void](Send-ToWindow $front { Send-Keys $NoteChord $VkN })
            $script:boxWindow = $null
            $ready = Wait-Until { $script:boxWindow = if ($onDesktop) { Find-DesktopBox } elseif ($N::RenameBox($front) -ne [IntPtr]::Zero) { $front } else { $null }; $null -ne $script:boxWindow } 5000
            $readyMs = [int]((Get-Date) - $pressed).TotalMilliseconds
            if ($ready) { $readyTimes += $readyMs }
            $made = @(Get-Notes $folder | Where-Object { $before -notcontains $_ }) -join ', '
            if (-not $ready) { throw "the name did not open for typing within 5 seconds; new notes: $made" }
            Start-Sleep -Milliseconds 150
            switch ($variant) {
                'Esc' { [void](Send-ToWindow $front { $N::Text($title) }); [void](Send-ToWindow $front { Send-Keys $NoMods $VkEscape }) }
                'Enter with the name unchanged' { [void](Send-ToWindow $front { Send-Keys $NoMods $VkEnter }) }
                'Ctrl+A then a title' { [void](Send-ToWindow $front { Send-Keys ([uint16[]]@($VkControl)) ([uint16]0x41) }); [void](Send-ToWindow $front { $N::Text($title) }); [void](Send-ToWindow $front { Send-Keys $NoMods $VkEnter }) }
                'a click elsewhere' {
                    [void](Send-ToWindow $front { $N::Text($title) }); Start-Sleep -Milliseconds 150
                    $w = New-Object SbMore+Rect; [void]$M::GetWindowRect($front, [ref]$w)
                    [void](Invoke-Click ($w.Right - 90) ($w.Bottom - 90))
                }
                default { [void](Send-ToWindow $front { $N::Text($title) }); Start-Sleep -Milliseconds 100; [void](Send-ToWindow $front { Send-Keys $NoMods $VkEnter }) }
            }
            $finished = Get-Date
            $named = Wait-Until { Test-Path -LiteralPath (Join-Path $folder $expected) } 4000
            Start-Sleep -Milliseconds ([Math]::Max(0, 3000 - [int]((Get-Date) - $finished).TotalMilliseconds))
            $dialogs = $spy.Take()
            $names = (Get-Notes $folder) -join ', '
            $wrongName = $variant -notin 'Esc', 'Enter with the name unchanged' -and (Test-Path -LiteralPath (Join-Path $folder "$($title -replace '^#', '').xnote"))
            $listed = $null
            if (-not $onDesktop -and $named) { $listedTries++; $listed = $null -ne (Find-ExplorerItem $view.Hwnd ($expected -replace '\.xnote$', '')); if ($listed) { $listedCount++ } }
            $ok = $named -and $dialogs.Count -eq 0 -and -not $wrongName
            if ($ok) { $good++ }
            $log = (Get-LogSince $mark 'rename|prefix|not found|ERROR') -join ' / '
            Add-Result 'Rename' "$variant, round $round" $ok "name open for typing $readyMs ms after the press; final name ${expected}: $named; dialogs: $(if ($dialogs.Count) { $dialogs -join ', ' } else { 'none' }); listed under its final name: $listed; notes now: $names; log: $log"
            if ($onDesktop) { Get-ChildItem $desktop -Filter '*.xnote' | Remove-Item -Force -ErrorAction SilentlyContinue; [void](Send-Keys ([uint16[]]@($VkLWin)) $VkD); Start-Sleep -Milliseconds 800 }
            if ($variant -in 'Esc', 'Enter with the name unchanged') { Start-Sleep -Milliseconds 1500; Remove-Placeholders $folder }
        }
        catch { Add-Result 'Rename' "$variant, round $round" $false $_.Exception.Message; [void](Send-Keys $NoMods $VkEscape) }
    }
}
$sorted = @($readyTimes | Sort-Object)
$median = if ($sorted.Count) { $sorted[[int][Math]::Floor($sorted.Count / 2)] } else { 0 }
Add-Result 'Rename' 'Summary' ($good -eq $tries) "$good of $tries tries with no dialog and the right final name; name open for typing after the press: median $median ms, from $($sorted[0]) to $($sorted[-1]) ms; listed under the final name: $listedCount of $listedTries"

# ----- Keys typed before the name is open for typing -----
[void](Switch-Tab $r1)
[System.IO.File]::WriteAllText((Join-Path $r1 'a.txt'), 'a file to land on', $utf8)
Start-Sleep -Seconds 1
for ($i = 1; $i -le [Math]::Min($Times, 5); $i++) {
    try {
        [void](Set-Front $view.Hwnd)
        $known = @($N::TopWindows())
        $before = @(Get-ChildItem $r1 -Force | ForEach-Object Name)
        [void](Send-ToWindow $view.Hwnd { Send-Keys $NoteChord $VkN })
        [void](Send-ToWindow $view.Hwnd { $N::Text("Fast $i") })
        [void](Send-Keys $NoMods $VkEnter)
        Start-Sleep -Seconds 4
        $after = @(Get-ChildItem $r1 -Force | ForEach-Object Name)
        $newWindows = @($N::TopWindows() | Where-Object { $known -notcontains $_ } | ForEach-Object { Get-WindowInfo $_ -WithTitle })
        $box = $N::RenameBox($view.Hwnd) -ne [IntPtr]::Zero
        Add-Result 'Gap' "Title typed at once after press $i" $null "named #Fast ${i}: $(Test-Path -LiteralPath (Join-Path $r1 "#Fast $i.xnote")); new files: $(@($after | Where-Object { $before -notcontains $_ }) -join ', '); rename box still open: $box; new windows: $($newWindows -join ', ')"
        [void](Send-Keys $NoMods $VkEscape)
        Get-Process notepad -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
        Remove-Placeholders $r1
        Start-Sleep -Milliseconds 800
    }
    catch { Add-Result 'Gap' "Press $i" $false $_.Exception.Message }
}

# ----- The hotkey still works -----
[void](Set-Front $view.Hwnd); Start-Sleep -Milliseconds 400
$p = Invoke-NotePress $view.Hwnd $r1
if ($p.Box) { [void](Send-Keys $NoMods $VkEscape) }
Add-Result 'Rename' 'The hotkey still works at the end' $p.Made (Format-Press $p)
$spy.Stop()
$app2 = Get-AppProcess
$errors = @(Get-LogSince 0 | Where-Object { $_ -cmatch ' ERROR ' })
Add-Result 'Setup' 'The same app process from start to end, and no error line' ($null -ne $app2 -and $app2.Id -eq $app.Id -and $errors.Count -eq 0) "$($app.Id), $(if ($app2) { $app2.Id }); error lines: $($errors.Count); the app's own rename found no file: $(@(Get-LogSince 0 'The note was not found').Count) times"
Save-Evidence 'rename' @()
