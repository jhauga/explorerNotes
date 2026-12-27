# The note window with real clicks and keys, and the app's detailed log on:
# - opened by double-click, $Times * 2 times with the app running and 5 with it not running, and $Times times with Enter
#   in File Explorer: it is the front window, and text typed at once lands in it;
# - opened by double-click $Times times with the mouse moving while it opens: which call took the front, and never behind;
# - the focus rule: open, Alt+Tab away, click the desktop, click another window: it stays open; click its taskbar button:
#   it comes forward and stays open; click outside: it saves and closes, and the click reaches what was clicked;
# - a drag that ends outside the note does not close it;
# - the window answers the icon request for both sizes, and a picture of the taskbar is saved;
# - the hotkey makes a note with a note open behind File Explorer, and after it closes.

. (Join-Path $PSScriptRoot 'Repro.ps1')
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class NwNative {
    [StructLayout(LayoutKind.Sequential)] public struct Point { public int X, Y; }
    [StructLayout(LayoutKind.Sequential)] public struct MouseInput { public int Dx; public int Dy; public uint Data; public uint Flags; public uint Time; public IntPtr Extra; }
    [StructLayout(LayoutKind.Sequential)] public struct KeyboardInput { public ushort Vk; public ushort Scan; public uint Flags; public uint Time; public IntPtr Extra; }
    [StructLayout(LayoutKind.Explicit)] public struct InputUnion { [FieldOffset(0)] public MouseInput Mouse; [FieldOffset(0)] public KeyboardInput Keyboard; }
    [StructLayout(LayoutKind.Sequential)] public struct Input { public uint Type; public InputUnion U; }
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassNameW(IntPtr hwnd, System.Text.StringBuilder name, int max);
    static string ClassName(IntPtr h) { var sb = new System.Text.StringBuilder(256); GetClassNameW(h, sb, 256); return sb.ToString(); }
    [DllImport("user32.dll")] public static extern IntPtr WindowFromPoint(Point p);
    [DllImport("user32.dll")] public static extern IntPtr GetAncestor(IntPtr hwnd, uint flags);
    [DllImport("user32.dll")] public static extern int GetSystemMetrics(int index);
    [DllImport("user32.dll", SetLastError = true)] public static extern uint SendInput(uint count, Input[] inputs, int size);
    // A point on the screen where the desktop itself shows, or (-1, -1).
    public static Point DesktopPoint(uint[] explorers) {
        int w = GetSystemMetrics(0), h = GetSystemMetrics(1);
        for (int y = 40; y < h - 80; y += 37) for (int x = w - 40; x > 40; x -= 53) {
            var p = new Point { X = x, Y = y };
            IntPtr top = GetAncestor(WindowFromPoint(p), 2);
            string cls = ClassName(top);
            if (cls == "Progman" || cls == "WorkerW") return p;
        }
        return new Point { X = -1, Y = -1 };
    }
    static Input Mouse(int x, int y, uint flags) {
        int w = GetSystemMetrics(0), h = GetSystemMetrics(1);
        var input = new Input { Type = 0 };
        input.U.Mouse = new MouseInput { Dx = (int)Math.Round(x * 65535.0 / (w - 1)), Dy = (int)Math.Round(y * 65535.0 / (h - 1)), Flags = flags | 0x8000 | 0x0001 };
        return input;
    }
    // A real drag: press at one point, move there in steps, let go.
    public static uint Drag(int x1, int y1, int x2, int y2) {
        uint taken = 0;
        taken += SendInput(1, new[] { Mouse(x1, y1, 0) }, Marshal.SizeOf(typeof(Input)));
        taken += SendInput(1, new[] { Mouse(x1, y1, 0x0002) }, Marshal.SizeOf(typeof(Input)));
        for (int i = 1; i <= 20; i++) {
            System.Threading.Thread.Sleep(15);
            taken += SendInput(1, new[] { Mouse(x1 + (x2 - x1) * i / 20, y1 + (y2 - y1) * i / 20, 0) }, Marshal.SizeOf(typeof(Input)));
        }
        taken += SendInput(1, new[] { Mouse(x2, y2, 0x0004) }, Marshal.SizeOf(typeof(Input)));
        return taken;
    }
    // A hand resting on the mouse: moves of one pixel there and back, every 20 milliseconds, for the given time.
    public static uint Nudge(int ms) {
        uint taken = 0;
        int step = 1;
        var watch = System.Diagnostics.Stopwatch.StartNew();
        while (watch.ElapsedMilliseconds < ms) {
            var input = new Input { Type = 0 };
            input.U.Mouse = new MouseInput { Dx = step, Dy = 0, Flags = 0x0001 };
            taken += SendInput(1, new[] { input }, Marshal.SizeOf(typeof(Input)));
            step = -step;
            System.Threading.Thread.Sleep(20);
        }
        return taken;
    }
}
'@

Disable-SmartAppControl
Set-DetailedLog
$app = Install-App
Add-Result 'Setup' 'The app is installed with --install --quiet and runs' ($null -ne $app) ((Get-LogSince 0 'start:') -join ' ')
[void](Request-Host 'minimized')
$folder = Join-Path $Scratch 'window'
New-Item -ItemType Directory -Force $folder | Out-Null
$recorder = Start-KeyRecorder (Join-Path $Results 'window-recorder-keys.txt')
$view = Open-Explorer $folder
Start-Sleep -Seconds 8
$explorers = [uint32[]]@(Get-Process explorer | ForEach-Object { [uint32]$_.Id })

function Select-In($v, [string]$name) {
    $item = $v.Window.Document.Folder.ParseName($name)
    $v.Window.Document.SelectItem($item, 1 -bor 4 -bor 8 -bor 16)
    Start-Sleep -Milliseconds 300
}
function New-TestNote([string]$name, [string]$text) {
    [System.IO.File]::WriteAllText((Join-Path $folder "$name.xnote"), $text, $utf8)
    if (-not (Wait-Until { $null -ne (Find-ExplorerItem $view.Hwnd $name) } 6000)) { throw "$name is not in the file list" }
}
function Close-Note {
    $w = Get-NoteWindow
    if ($w -ne [IntPtr]::Zero) { [void](Set-Front $w); [void](Send-Keys $NoMods $VkEscape); [void](Wait-Until { (Get-NoteWindow) -eq [IntPtr]::Zero } 4000) }
}
function Get-NoteText([string]$name) { [System.IO.File]::ReadAllText((Join-Path $folder "$name.xnote")) }
# File Explorer's list shows only the rows on screen to UI Automation, so each try removes its note and the folder stays short.
function Remove-TestNotes { Start-Sleep -Milliseconds 300; Get-ChildItem $folder -Filter '*.xnote' -Force -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue }

# Opens a note the given way and records whether it is the front window and whether text typed at once lands in it.
function Test-Open([string]$how, [string]$area, [int]$i) {
    $name = "#$area $i"
    New-TestNote $name ''
    [void](Set-Front $view.Hwnd)
    Start-Sleep -Milliseconds 400
    $mark = Get-LogMark
    $start = Get-Date
    if ($how -eq 'Enter') {
        Select-In $view "$name.xnote"
        [void](Send-ToWindow $view.Hwnd { Send-Keys $NoMods $VkEnter })
    }
    else {
        $r = (Find-ExplorerItem $view.Hwnd $name).Current.BoundingRectangle
        [void](Invoke-Click ($r.X + 40) ($r.Y + $r.Height / 2) -Times 2)
    }
    $moved = if ($how -eq 'nudged') { "; mouse moves while it opened: $([NwNative]::Nudge(1500))" } else { '' }
    $shown = Wait-Until { (Get-NoteWindow) -ne [IntPtr]::Zero -and $N::IsWindowVisible((Get-NoteWindow)) } 10000
    $ms = [int]((Get-Date) - $start).TotalMilliseconds
    $note = Get-NoteWindow
    $front = $shown -and (Wait-Until { $N::GetForegroundWindow() -eq $note } 2000)
    $script:lastAbove = $shown -and ($M::ZIndex($note) -lt $M::ZIndex($view.Hwnd))
    $typed = $false
    if ($front) {
        Start-Sleep -Milliseconds 400
        [void]$N::Text("typed $i")
        Start-Sleep -Milliseconds 300
        [void](Send-Keys $NoMods $VkEscape)
        [void](Wait-Until { (Get-NoteWindow) -eq [IntPtr]::Zero } 4000)
        $typed = (Get-NoteText $name) -match "typed $i"
    }
    else { Close-Note }
    $order = if ($shown -and -not $front) { "; front was $(Get-WindowInfo $N::GetForegroundWindow()), the note at $($M::ZIndex($note)) in the order of windows" } else { '' }
    $script:lastLog = @(Get-LogSince $mark 'note opened|brought|passed|in front' | ForEach-Object { $_ -replace '^(\S+)\s+\S+\s+', '$1 ' })
    $log = $script:lastLog -join ' / '
    # With the mouse moving, the note may come up on top without focus (PLAN.md 5.8), so that try passes if it is above File Explorer.
    $passed = if ($how -eq 'nudged') { $front -and $typed -or ($shown -and -not $front -and $script:lastAbove) } else { $front -and $typed }
    Add-Result $area "Try $i" $passed "shown after $ms ms$moved; shown: $shown; the front window: $front; typed text in the note: $typed; above File Explorer: $($script:lastAbove)$order; log: $log"
    Remove-TestNotes
    $passed
}

# ----- In front -----
$counts = [ordered]@{}
function Count-Opens([string]$how, [string]$area, [int]$times) {
    $good = 0
    for ($i = 1; $i -le $times; $i++) {
        try { if (Test-Open $how $area $i) { $good++ } }
        catch { Add-Result $area "Try $i" $false $_.Exception.Message; Close-Note; Remove-TestNotes }
    }
    $good
}
$counts['double-click, app running'] = Count-Opens 'double-click' 'Running' ($Times * 2)
$counts['Enter, app running'] = Count-Opens 'Enter' 'Enter' $Times

# The mouse moving while the note opens, input that by Microsoft's page ends a handed-on right: which call took the front.
$nudged = [ordered]@{ 'taken by the running copy' = 0; 'taken by the double-clicked copy' = 0; 'on top without focus' = 0; 'behind or not shown' = 0 }
for ($i = 1; $i -le $Times; $i++) {
    $script:lastLog = @(); $script:lastAbove = $false
    try { [void](Test-Open 'nudged' 'Nudged' $i) }
    catch { Add-Result 'Nudged' "Try $i" $false $_.Exception.Message; Close-Note; Remove-TestNotes }
    $said = $script:lastLog -join ' '
    $who = if ($said -match 'note opened: Windows let it take the front: True; in front: True') { 'taken by the running copy' }
    elseif ($said -match 'from this copy: True; in front: True') { 'taken by the double-clicked copy' }
    elseif ($script:lastAbove) { 'on top without focus' }
    else { 'behind or not shown' }
    $nudged[$who]++
}
Add-Result 'Nudged' 'Summary' ($nudged['behind or not shown'] -eq 0) "of $Times notes opened while the mouse moved, the front $(($nudged.Keys | ForEach-Object { "$_ $($nudged[$_])" }) -join '; ')"
$notRunning = 0
for ($i = 1; $i -le 5; $i++) {
    try {
        if (Get-AppProcess) { [void](Start-Process $InstalledExe -ArgumentList '--quit' -PassThru).WaitForExit(10000); [void](Wait-Until { -not (Get-AppProcess) } 8000) }
        if (Test-Open 'double-click' 'Not running' $i) { $notRunning++ }
    }
    catch { Add-Result 'Not running' "Try $i" $false $_.Exception.Message; Close-Note }
}
$counts['double-click, app not running'] = $notRunning
Add-Result 'In front' 'Summary' (($counts['double-click, app running'] -eq $Times * 2) -and ($counts['Enter, app running'] -eq $Times) -and ($notRunning -eq 5)) "in front with typed text in it: $(($counts.Keys | ForEach-Object { "$_ $($counts[$_])" }) -join '; '), of $($Times * 2), $Times and 5"
if (-not (Get-AppProcess)) { Start-Process $InstalledExe -ArgumentList '--background'; [void](Wait-Until { $null -ne (Get-AppProcess) } 8000) }

# ----- The icon, and a picture of the taskbar -----
try {
    New-TestNote '#Icon' 'icon'
    Select-In $view '#Icon.xnote'; [void](Send-ToWindow $view.Hwnd { Send-Keys $NoMods $VkEnter })
    [void](Wait-Until { (Get-NoteWindow) -ne [IntPtr]::Zero } 6000); Start-Sleep -Milliseconds 800
    $icons = $M::Icons((Get-NoteWindow))
    $tray = New-Object SbMore+Rect; [void]$M::GetWindowRect($M::FindWindowW('Shell_TrayWnd', $null), [ref]$tray)
    $M::Capture($tray, (Join-Path $Results 'r6-taskbar-after.png'))
    $button = (Get-TaskbarButtons | Where-Object { $_.Name -match '^ExplorerNote|Icon' } | Select-Object -First 1).Name
    Add-Result 'Icon' 'The note window answers with its icon, big and small' ($icons -match 'big icon: True; small: True') "$icons; taskbar button: $button"
    Close-Note
    Remove-TestNotes
}
catch { Add-Result 'Icon' 'The note window answers with its icon' $false $_.Exception.Message; Close-Note }

# ----- Focus before closing -----
function Get-NoteButton { Get-TaskbarButtons | Where-Object { $_.Name -match '^ExplorerNote' } | Select-Object -First 1 }
for ($i = 1; $i -le $Times; $i++) {
    try {
        $name = "#Focus $i"
        New-TestNote $name 'focus'
        [void](Set-Front $view.Hwnd); Start-Sleep -Milliseconds 300
        $r = (Find-ExplorerItem $view.Hwnd $name).Current.BoundingRectangle
        [void](Invoke-Click ($r.X + 40) ($r.Y + $r.Height / 2) -Times 2)
        [void](Wait-Until { (Get-NoteWindow) -ne [IntPtr]::Zero } 6000)
        $note = Get-NoteWindow
        $active = Wait-Until { $N::GetForegroundWindow() -eq $note } 3000
        Start-Sleep -Milliseconds 400
        [void](Send-Keys ([uint16[]]@($VkAlt)) $VkTab)
        $away = Wait-Until { $N::GetForegroundWindow() -ne $note } 2000
        Start-Sleep -Milliseconds 400
        $afterAltTab = (Get-NoteWindow) -ne [IntPtr]::Zero
        $p = [NwNative]::DesktopPoint($explorers)
        if ($p.X -ge 0) { [void](Invoke-Click $p.X $p.Y) }
        Start-Sleep -Milliseconds 700
        $afterDesktop = (Get-NoteWindow) -ne [IntPtr]::Zero
        $rr = New-Object SbMore+Rect; [void]$M::GetWindowRect($recorder.Hwnd, [ref]$rr)
        [void](Invoke-Click (($rr.Left + $rr.Right) / 2) ($rr.Top + 15))
        Start-Sleep -Milliseconds 700
        $afterOther = (Get-NoteWindow) -ne [IntPtr]::Zero
        $b = Get-NoteButton
        if ($b) { [void](Invoke-Click ($b.Rect.X + $b.Rect.Width / 2) ($b.Rect.Y + $b.Rect.Height / 2)) }
        $forward = Wait-Until { (Get-NoteWindow) -ne [IntPtr]::Zero -and $N::GetForegroundWindow() -eq (Get-NoteWindow) } 2000
        Start-Sleep -Milliseconds 700
        $afterButton = (Get-NoteWindow) -ne [IntPtr]::Zero
        # Now the note is active: a click outside, on a part of the key recorder the note does not cover, closes it and
        # reaches the recorder.
        $nr = New-Object SbMore+Rect; [void]$M::GetWindowRect((Get-NoteWindow), [ref]$nr)
        $target = $null
        for ($ty = $rr.Top + 40; $ty -lt $rr.Bottom - 10 -and -not $target; $ty += 20) {
            for ($tx = $rr.Left + 10; $tx -lt $rr.Right - 10 -and -not $target; $tx += 20) {
                if ($tx -lt $nr.Left -or $tx -gt $nr.Right -or $ty -lt $nr.Top -or $ty -gt $nr.Bottom) { $target = @($tx, $ty) }
            }
        }
        if (-not $target) { throw 'the note covers the whole key recorder' }
        [void](Invoke-Click $target[0] $target[1])
        $closed = Wait-Until { (Get-NoteWindow) -eq [IntPtr]::Zero } 4000
        $reached = Wait-Until { $N::GetForegroundWindow() -eq $recorder.Hwnd } 2000
        $ok = $active -and $away -and $afterAltTab -and $afterDesktop -and $afterOther -and $forward -and $afterButton -and $closed -and $reached
        Remove-TestNotes
        Add-Result 'Focus' "Try $i" $ok "active when opened: $active; after Alt+Tab, still open: $afterAltTab; a click on the desktop ($($p.X),$($p.Y)), still open: $afterDesktop; a click on another window, still open: $afterOther; its taskbar button '$($b.Name)' brought it forward: $forward, still open: $afterButton; then, active, a click outside closed it: $closed, and the click reached the other window: $reached"
        Close-Note
    }
    catch { Add-Result 'Focus' "Try $i" $false $_.Exception.Message; Close-Note }
}

# ----- A drag that ends outside the note -----
for ($i = 1; $i -le [Math]::Min($Times, 5); $i++) {
    try {
        $name = "#Drag $i"
        New-TestNote $name 'drag'
        [void](Set-Front $view.Hwnd); Start-Sleep -Milliseconds 300
        Select-In $view "$name.xnote"; [void](Send-ToWindow $view.Hwnd { Send-Keys $NoMods $VkEnter })
        [void](Wait-Until { (Get-NoteWindow) -ne [IntPtr]::Zero } 6000)
        $note = Get-NoteWindow
        [void](Set-Front $note); Start-Sleep -Milliseconds 600
        $w = New-Object SbMore+Rect; [void]$M::GetWindowRect($note, [ref]$w)
        $scale = ($w.Right - $w.Left) / 360.0
        # The paper's left edge, in its padding beside the text: where the note is picked up to move it.
        $x = [int]($w.Left + 40 * $scale + 6 * $scale); $y = [int]($w.Top + 40 * $scale + 140 * $scale)
        $sw = $M::GetSystemMetrics(0)
        $toX = if ($x + 500 -lt $sw) { $x + 500 } else { $x - 500 }
        $taken = [NwNative]::Drag($x, $y, $toX, $y + 60)
        Start-Sleep -Milliseconds 1200
        $open = (Get-NoteWindow) -ne [IntPtr]::Zero
        $w2 = New-Object SbMore+Rect; [void]$M::GetWindowRect($note, [ref]$w2)
        Add-Result 'Drag' "A drag that ends outside the note, try $i" $open "events taken: $taken; still open: $open; moved from $($w.Left),$($w.Top) to $($w2.Left),$($w2.Top)"
        Close-Note
        Remove-TestNotes
    }
    catch { Add-Result 'Drag' "Try $i" $false $_.Exception.Message; Close-Note }
}

# ----- The hotkey with a note open behind File Explorer, and after it closes -----
for ($i = 1; $i -le 3; $i++) {
    try {
        $name = "#Hotkey $i"
        New-TestNote $name 'hotkey'
        [void](Set-Front $view.Hwnd); Start-Sleep -Milliseconds 300
        Select-In $view "$name.xnote"; [void](Send-ToWindow $view.Hwnd { Send-Keys $NoMods $VkEnter })
        [void](Wait-Until { (Get-NoteWindow) -ne [IntPtr]::Zero } 6000); Start-Sleep -Milliseconds 500
        [void](Set-Front $view.Hwnd); Start-Sleep -Milliseconds 500
        $p1 = Invoke-NotePress $view.Hwnd $folder
        if ($p1.Box) { [void](Send-Keys $NoMods $VkEscape) }
        $stillOpen = (Get-NoteWindow) -ne [IntPtr]::Zero
        Close-Note
        [void](Set-Front $view.Hwnd); Start-Sleep -Milliseconds 500
        $p2 = Invoke-NotePress $view.Hwnd $folder
        if ($p2.Box) { [void](Send-Keys $NoMods $VkEscape) }
        Add-Result 'Hotkey' "With a note open behind File Explorer, then after it closed, try $i" ($p1.Made -and $p2.Made) "note still open during the first press: $stillOpen; first: $(Format-Press $p1); second: $(Format-Press $p2)"
        Start-Sleep -Milliseconds 1500
        Remove-TestNotes
    }
    catch { Add-Result 'Hotkey' "Try $i" $false $_.Exception.Message; Close-Note }
}

$app2 = Get-AppProcess
$errors = @(Get-LogSince 0 | Where-Object { $_ -cmatch ' ERROR ' })
Add-Result 'Setup' 'No error line in the log' ($errors.Count -eq 0) "$($errors.Count) error lines; app process at the end: $(if ($app2) { $app2.Id })"
Save-Evidence 'window' @()
try { $recorder.Process.Kill() } catch { }
