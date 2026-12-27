# What File Explorer's rename needs before the app may touch the note, measured with File Explorer alone: the app is
# installed, so notes have their type, and then asked to quit, so it renames nothing itself.
# - The rename box: its class and its parents in a folder window and on the desktop, its text, and whether the
#   documented EM_SETSEL message selects only the part after the prefix, so typing keeps the prefix.
# - A title that is already taken: what File Explorer does when its own rename meets a taken name.
# - The time it takes: File Explorer's rename of the file, the rename box going away, and the new name showing in the
#   list; then the script renames the file itself after a delay, as the app adds the prefix back, and watches for the
#   Rename message. Each delay is tried five times.
# $Times comes from Run-Inside.ps1.

. (Join-Path $PSScriptRoot 'Repro.ps1')
Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;

public static class RpNative {
    public delegate bool EnumProc(IntPtr hwnd, IntPtr lParam);
    [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc proc, IntPtr lParam);
    [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr parent, EnumProc proc, IntPtr lParam);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetClassNameW(IntPtr hwnd, StringBuilder name, int max);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetWindowTextW(IntPtr hwnd, StringBuilder text, int max);
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hwnd);
    [DllImport("user32.dll")] public static extern IntPtr GetParent(IntPtr hwnd);
    [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hwnd, out uint processId);
    [DllImport("user32.dll", CharSet = CharSet.Unicode, EntryPoint = "SendMessageTimeoutW")] public static extern IntPtr SendText(IntPtr hwnd, uint msg, IntPtr wParam, StringBuilder lParam, uint flags, uint timeout, out IntPtr result);
    [DllImport("user32.dll", EntryPoint = "SendMessageTimeoutW")] public static extern IntPtr SendInts(IntPtr hwnd, uint msg, IntPtr wParam, IntPtr lParam, uint flags, uint timeout, out IntPtr result);
    [DllImport("user32.dll", EntryPoint = "SendMessageTimeoutW")] public static extern IntPtr SendRefs(IntPtr hwnd, uint msg, ref int wParam, ref int lParam, uint flags, uint timeout, out IntPtr result);
    public static string ClassName(IntPtr h) { var sb = new StringBuilder(256); GetClassNameW(h, sb, 256); return sb.ToString(); }

    // The visible edit boxes inside a window, with the classes of their parent and grandparent.
    public static List<IntPtr> EditBoxes(IntPtr window) {
        var found = new List<IntPtr>();
        EnumChildWindows(window, (h, l) => { if (ClassName(h) == "Edit" && IsWindowVisible(h)) found.Add(h); return true; }, IntPtr.Zero);
        return found;
    }
    public static string Text(IntPtr edit) { var sb = new StringBuilder(1024); IntPtr r; SendText(edit, 0x000D, (IntPtr)1024, sb, 2, 1000, out r); return sb.ToString(); }
    public static string Selection(IntPtr edit) { int start = 0, end = 0; IntPtr r; SendRefs(edit, 0x00B0, ref start, ref end, 2, 1000, out r); return start + "-" + end; }
    public static bool Select(IntPtr edit, int start, int end) { IntPtr r; return SendInts(edit, 0x00B1, (IntPtr)start, (IntPtr)end, 2, 1000, out r) != IntPtr.Zero; }
}

// Watches, every 10 milliseconds on a thread of its own, for File Explorer's Rename message and for the rename box,
// and the folder for renames, keeping the time of each.
public sealed class RenameClock {
    public readonly List<string> Events = new List<string>();
    readonly FileSystemWatcher _watcher;
    readonly IntPtr _window;
    readonly HashSet<uint> _explorers;
    volatile bool _stop;
    Thread _worker;
    public RenameClock(string folder, IntPtr window, uint[] explorers) {
        _window = window;
        _explorers = new HashSet<uint>(explorers);
        _watcher = new FileSystemWatcher(folder) { NotifyFilter = NotifyFilters.FileName };
        _watcher.Renamed += (s, e) => Add("renamed " + e.OldName + " -> " + e.Name);
        _watcher.EnableRaisingEvents = true;
    }
    void Add(string what) { lock (Events) Events.Add(DateTime.Now.ToString("HH:mm:ss.fff") + " " + what); }
    public void Start() {
        _worker = new Thread(() => {
            bool box = false; var dialogs = new HashSet<IntPtr>();
            while (!_stop) {
                bool nowBox = false;
                RpNative.EnumChildWindows(_window, (h, l) => { if (RpNative.ClassName(h) == "Edit" && RpNative.IsWindowVisible(h)) { nowBox = true; return false; } return true; }, IntPtr.Zero);
                if (nowBox != box) { box = nowBox; Add(box ? "box shown" : "box gone"); }
                RpNative.EnumWindows((h, l) => {
                    uint p; RpNative.GetWindowThreadProcessId(h, out p);
                    if (RpNative.IsWindowVisible(h) && _explorers.Contains(p) && RpNative.ClassName(h) == "#32770" && !dialogs.Contains(h)) {
                        dialogs.Add(h); var t = new StringBuilder(256); RpNative.GetWindowTextW(h, t, 256); Add("dialog '" + t + "'");
                    }
                    return true;
                }, IntPtr.Zero);
                Thread.Sleep(10);
            }
        });
        _worker.IsBackground = true;
        _worker.Start();
    }
    public string[] Take() { lock (Events) { var a = Events.ToArray(); Events.Clear(); return a; } }
    public void Stop() { _stop = true; _worker.Join(1000); _watcher.Dispose(); }
}
'@

function Get-Box([IntPtr]$window) { @([RpNative]::EditBoxes($window)) | Select-Object -First 1 }
function Describe-Box([IntPtr]$box) {
    $parent = [RpNative]::GetParent($box); $grand = [RpNative]::GetParent($parent)
    "class $([RpNative]::ClassName($box)), parent $([RpNative]::ClassName($parent)), grandparent $([RpNative]::ClassName($grand)); text '$([RpNative]::Text($box))'; selection $([RpNative]::Selection($box))"
}
function Select-In($view, [string]$name, [int]$flags) {
    $item = $view.Window.Document.Folder.ParseName($name)
    if (-not $item) { return $false }
    $view.Window.Document.SelectItem($item, $flags)
    $true
}
function Open-Rename($view, [string]$name) {
    # The view lists a new file about a second after it is made; ask until it does.
    for ($i = 0; $i -lt 60; $i++) {
        try { if (Select-In $view $name (1 -bor 4 -bor 8 -bor 16 -bor 3)) { if (Wait-Until { $null -ne (Get-Box $view.Hwnd) } 400) { return $true } } } catch { }
        Start-Sleep -Milliseconds 50
    }
    $false
}

Disable-SmartAppControl
$app = Install-App
Add-Result 'Setup' 'The app is installed, so notes have their type' ($null -ne $app) ''
[void](Start-Process $InstalledExe -ArgumentList '--quit' -PassThru).WaitForExit(10000)
[void](Wait-Until { -not (Get-AppProcess) } 8000)
Add-Result 'Setup' 'Then asked to quit, so File Explorer renames alone' (-not (Get-AppProcess)) ''
[void](Request-Host 'minimized')
$folder = Join-Path $Scratch 'rename-probe'
New-Item -ItemType Directory -Force $folder | Out-Null
$view = Open-Explorer $folder
Start-Sleep -Seconds 8
$explorers = [uint32[]]@(Get-Process explorer | ForEach-Object { [uint32]$_.Id })

# ----- The rename box in a folder window, and EM_SETSEL -----
for ($i = 1; $i -le 3; $i++) {
    try {
        Get-ChildItem $folder -Force | Remove-Item -Force
        [System.IO.File]::WriteAllText((Join-Path $folder '#New Note.xnote'), '', $utf8)
        [void](Set-Front $view.Hwnd)
        if (-not (Open-Rename $view '#New Note.xnote')) { throw 'the rename box did not open' }
        $box = Get-Box $view.Hwnd
        $before = Describe-Box $box
        $selected = [RpNative]::Select($box, 1, -1)
        Start-Sleep -Milliseconds 100
        $after = [RpNative]::Selection($box)
        [void](Send-ToWindow $view.Hwnd { $N::Text("Kept $i") })
        [void](Send-ToWindow $view.Hwnd { Send-Keys $NoMods $VkEnter })
        $final = Wait-Until { Test-Path -LiteralPath (Join-Path $folder "#Kept $i.xnote") } 3000
        $dialog = @(Get-ExplorerDialogs).Count -gt 0
        Add-Result 'Box' "Folder window, try $i" ($final -and -not $dialog) "$before; EM_SETSEL(1, -1) answered: $selected, selection after: $after; typed 'Kept $i': named #Kept ${i}: $final; a dialog: $dialog; files: $((Get-ChildItem $folder -Force).Name -join ', ')"
    }
    catch { Add-Result 'Box' "Folder window, try $i" $false $_.Exception.Message }
}

# ----- A title that is already taken -----
foreach ($variant in 'prefix kept by the selection', 'whole name typed with its prefix') {
    try {
        Get-ChildItem $folder -Force | Remove-Item -Force
        [System.IO.File]::WriteAllText((Join-Path $folder '#Taken.xnote'), 'already here', $utf8)
        [System.IO.File]::WriteAllText((Join-Path $folder '#New Note.xnote'), '', $utf8)
        [void](Set-Front $view.Hwnd)
        if (-not (Open-Rename $view '#New Note.xnote')) { throw 'the rename box did not open' }
        $box = Get-Box $view.Hwnd
        if ($variant -match 'selection') { [void][RpNative]::Select($box, 1, -1); [void](Send-ToWindow $view.Hwnd { $N::Text('Taken') }) }
        else { [void](Send-ToWindow $view.Hwnd { $N::Text('#Taken') }) }
        [void](Send-ToWindow $view.Hwnd { Send-Keys $NoMods $VkEnter })
        $script:d = $null
        $shown = Wait-Until { $script:d = @(Get-ExplorerDialogs) | Select-Object -First 1; $null -ne $script:d } 3000
        $text = if ($shown) { (@($Auto::FromHandle([IntPtr]$script:d).FindAll($Tree::Descendants, [System.Windows.Automation.Condition]::TrueCondition) | ForEach-Object { $_.Current.Name } | Where-Object { $_ }) -join ' / ') } else { '' }
        if ($shown) { [void](Set-Front ([IntPtr]$script:d)); [void](Send-Keys $NoMods $VkEscape); Start-Sleep -Milliseconds 500; [void](Send-Keys $NoMods $VkEscape) }
        Start-Sleep -Milliseconds 800
        Add-Result 'Taken' "File Explorer's own rename onto a taken name, $variant" $null "a dialog: $shown $(if ($text) { "($text)" }); files after: $((Get-ChildItem $folder -Force).Name -join ', ')"
    }
    catch { Add-Result 'Taken' $variant $false $_.Exception.Message }
}

# ----- The time File Explorer's rename takes, and how soon a second rename can follow -----
$clock = New-Object RenameClock $folder, $view.Hwnd, $explorers
$clock.Start()
$delays = 0, 25, 50, 100, 200, 400, 800
$summary = @()
foreach ($delay in $delays) {
    $shownCount = 0
    for ($i = 1; $i -le 5; $i++) {
        try {
            Get-ChildItem $folder -Force | Remove-Item -Force
            [System.IO.File]::WriteAllText((Join-Path $folder '#New Note.xnote'), '', $utf8)
            [void](Set-Front $view.Hwnd)
            if (-not (Open-Rename $view '#New Note.xnote')) { throw 'the rename box did not open' }
            $title = "T$delay-$i"
            [void]$clock.Take()
            [void](Send-ToWindow $view.Hwnd { $N::Text($title) })
            $enter = Get-Date
            [void](Send-ToWindow $view.Hwnd { Send-Keys $NoMods $VkEnter })
            $renamed = Wait-Until { Test-Path -LiteralPath (Join-Path $folder "$title.xnote") } 3000
            $seen = Get-Date
            Start-Sleep -Milliseconds $delay
            $moved = $false
            try { [System.IO.File]::Move((Join-Path $folder "$title.xnote"), (Join-Path $folder "#$title.xnote")); $moved = $true } catch { }
            Start-Sleep -Milliseconds 2000
            $listed = $null -ne (Find-ExplorerItem $view.Hwnd "#$title")
            $events = $clock.Take()
            $dialog = @($events | Where-Object { $_ -match 'dialog' }).Count -gt 0
            if ($dialog) { $shownCount++; $d = @(Get-ExplorerDialogs) | Select-Object -First 1; if ($d) { [void](Set-Front ([IntPtr]$d)); [void](Send-Keys $NoMods $VkEnter) }; Start-Sleep -Milliseconds 500 }
            $rel = ($events | ForEach-Object { $t = [datetime]::ParseExact($_.Substring(0, 12), 'HH:mm:ss.fff', $null); '{0:+0;-0} ms {1}' -f ($t - $enter).TotalMilliseconds, $_.Substring(13) }) -join ' | '
            Add-Result 'Timing' "Second rename $delay ms after File Explorer's was seen, try $i" (-not $dialog) "seen by this script $([int]($seen - $enter).TotalMilliseconds) ms after Enter; moved: $moved; listed as #${title} 2 s later: $listed; from Enter: $rel"
        }
        catch { Add-Result 'Timing' "Delay $delay, try $i" $false $_.Exception.Message }
    }
    $summary += "$delay ms: the message in $shownCount of 5"
}
$clock.Stop()
Add-Result 'Timing' 'Summary' $null ($summary -join '; ')

# ----- The rename box on the desktop, opened by the app's own hotkey -----
$app = Start-App '--background'
Start-Sleep -Seconds 3
$desktop = [Environment]::GetFolderPath('Desktop')
try {
    [void](Set-Front $view.Hwnd)
    [void](Send-Keys ([uint16[]]@($VkLWin)) $VkD)
    [void](Wait-Until { $N::ClassName($N::GetForegroundWindow()) -in 'Progman', 'WorkerW' } 3000)
    $front = $N::GetForegroundWindow()
    Start-Sleep -Milliseconds 600
    [void](Send-Keys $NoteChord $VkN)
    $script:dbox = $null
    $windows = @($N::TopWindows() | Where-Object { $N::ClassName($_) -in 'Progman', 'WorkerW' }) + @($front)
    [void](Wait-Until { $script:dbox = @($windows | ForEach-Object { [RpNative]::EditBoxes($_) } | Where-Object { $_ }) | Select-Object -First 1; $null -ne $script:dbox } 5000)
    $desc = if ($script:dbox) { Describe-Box ([IntPtr]$script:dbox) } else { 'no rename box found' }
    if ($script:dbox) { [void](Send-Keys $NoMods $VkEscape) }
    Start-Sleep -Milliseconds 500
    Get-ChildItem $desktop -Filter '#New Note*.xnote' | Remove-Item -Force -ErrorAction SilentlyContinue
    [void](Send-Keys ([uint16[]]@($VkLWin)) $VkD)
    Add-Result 'Box' 'The desktop' ($null -ne $script:dbox) $desc
}
catch { Add-Result 'Box' 'The desktop' $false $_.Exception.Message }
if (Test-Path $AppLog) { Copy-Item $AppLog (Join-Path $Results 'rename-probe-app-log.txt') -Force }
