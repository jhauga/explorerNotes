# Helpers for the checks that press real keys and click for real inside Windows Sandbox: clicks, bringing a window to
# the front, a 50 millisecond poll of the active window, the app's log, the taskbar, and a window that records keys.
# Dot-source it after Common.ps1.

Add-Type -AssemblyName System.Drawing, UIAutomationClient, UIAutomationTypes
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;

public static class SbMore {
    [StructLayout(LayoutKind.Sequential)] public struct Rect { public int Left, Top, Right, Bottom; }
    [StructLayout(LayoutKind.Sequential)] public struct MouseInput { public int Dx; public int Dy; public uint Data; public uint Flags; public uint Time; public IntPtr Extra; }
    [StructLayout(LayoutKind.Sequential)] public struct KeyboardInput { public ushort Vk; public ushort Scan; public uint Flags; public uint Time; public IntPtr Extra; }
    [StructLayout(LayoutKind.Explicit)] public struct InputUnion { [FieldOffset(0)] public MouseInput Mouse; [FieldOffset(0)] public KeyboardInput Keyboard; }
    [StructLayout(LayoutKind.Sequential)] public struct Input { public uint Type; public InputUnion U; }
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetClassNameW(IntPtr hwnd, StringBuilder name, int max);
    [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hwnd, out uint processId);
    public static string ClassName(IntPtr hwnd) { var sb = new StringBuilder(256); GetClassNameW(hwnd, sb, 256); return sb.ToString(); }
    public static uint ProcessOf(IntPtr hwnd) { uint id; GetWindowThreadProcessId(hwnd, out id); return id; }
    [DllImport("user32.dll")] public static extern bool PostMessageW(IntPtr hwnd, uint message, IntPtr wParam, IntPtr lParam);
    public static bool Close(IntPtr hwnd) { return PostMessageW(hwnd, 0x0010, IntPtr.Zero, IntPtr.Zero); }

    [StructLayout(LayoutKind.Sequential)] struct BasicInfo { public IntPtr ExitStatus; public IntPtr PebBaseAddress; public IntPtr AffinityMask; public IntPtr BasePriority; public IntPtr UniqueProcessId; public IntPtr InheritedFromUniqueProcessId; }
    [DllImport("ntdll.dll")] static extern int NtQueryInformationProcess(IntPtr process, int infoClass, ref BasicInfo info, int size, out int returned);
    [DllImport("kernel32.dll")] static extern IntPtr OpenProcess(uint access, bool inherit, int processId);
    [DllImport("kernel32.dll")] static extern bool ReadProcessMemory(IntPtr process, IntPtr address, byte[] buffer, IntPtr size, out IntPtr read);
    [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr handle);
    // A 64-bit process's current folder, read from its process parameters, or an empty string.
    public static string WorkingFolder(int processId) {
        IntPtr p = OpenProcess(0x0400 | 0x0010, false, processId);
        if (p == IntPtr.Zero) return "";
        try {
            var info = new BasicInfo(); int returned;
            if (NtQueryInformationProcess(p, 0, ref info, Marshal.SizeOf(typeof(BasicInfo)), out returned) != 0) return "";
            byte[] eight = new byte[8]; IntPtr read;
            if (!ReadProcessMemory(p, info.PebBaseAddress + 0x20, eight, (IntPtr)8, out read)) return "";
            IntPtr parameters = (IntPtr)BitConverter.ToInt64(eight, 0);
            byte[] text = new byte[16];
            if (!ReadProcessMemory(p, parameters + 0x38, text, (IntPtr)16, out read)) return "";
            int length = BitConverter.ToUInt16(text, 0);
            IntPtr buffer = (IntPtr)BitConverter.ToInt64(text, 8);
            byte[] chars = new byte[length];
            if (!ReadProcessMemory(p, buffer, chars, (IntPtr)length, out read)) return "";
            return Encoding.Unicode.GetString(chars);
        }
        finally { CloseHandle(p); }
    }
    [DllImport("user32.dll")] public static extern bool SetProcessDpiAwarenessContext(IntPtr context);
    [DllImport("user32.dll")] public static extern int GetSystemMetrics(int index);
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hwnd, out Rect rect);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr FindWindowW(string cls, string title);
    [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint from, uint to, bool attach);
    [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hwnd);
    [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr hwnd);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hwnd, int command);
    [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr hwnd);
    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] public static extern IntPtr SendMessageTimeoutW(IntPtr hwnd, uint msg, IntPtr wParam, IntPtr lParam, uint flags, uint timeout, out IntPtr result);
    [DllImport("user32.dll", EntryPoint = "GetClassLongPtrW")] public static extern IntPtr GetClassLongPtr(IntPtr hwnd, int index);
    [DllImport("user32.dll")] public static extern IntPtr GetWindow(IntPtr hwnd, uint command);
    [DllImport("user32.dll")] public static extern IntPtr GetTopWindow(IntPtr hwnd);
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hwnd);
    [DllImport("user32.dll", SetLastError = true)] public static extern uint SendInput(uint count, Input[] inputs, int size);
    [DllImport("user32.dll", EntryPoint = "GetWindowThreadProcessId")] static extern uint ThreadOf(IntPtr hwnd, IntPtr unused);

    // Brings a window to the front from this process, by joining the input of the window in front for a moment.
    public static bool Front(IntPtr hwnd) {
        if (IsIconic(hwnd)) ShowWindow(hwnd, 9);
        IntPtr front = GetForegroundWindow();
        uint mine = GetCurrentThreadId();
        uint theirs = front == IntPtr.Zero ? 0 : ThreadOf(front, IntPtr.Zero);
        bool joined = theirs != 0 && theirs != mine && AttachThreadInput(mine, theirs, true);
        BringWindowToTop(hwnd);
        bool ok = SetForegroundWindow(hwnd);
        if (joined) AttachThreadInput(mine, theirs, false);
        return ok;
    }

    static Input Mouse(int x, int y, uint flags) {
        int w = GetSystemMetrics(0), h = GetSystemMetrics(1);
        var input = new Input { Type = 0 };
        input.U.Mouse = new MouseInput { Dx = (int)Math.Round(x * 65535.0 / (w - 1)), Dy = (int)Math.Round(y * 65535.0 / (h - 1)), Flags = flags | 0x8000 | 0x0001 };
        return input;
    }

    // A real click at a point on the screen: move, then press and release, as many times as asked. Returns events taken.
    public static uint Click(int x, int y, bool right, int times) {
        var inputs = new List<Input>();
        inputs.Add(Mouse(x, y, 0));
        for (int i = 0; i < times; i++) { inputs.Add(Mouse(x, y, right ? 0x0008u : 0x0002u)); inputs.Add(Mouse(x, y, right ? 0x0010u : 0x0004u)); }
        return SendInput((uint)inputs.Count, inputs.ToArray(), Marshal.SizeOf(typeof(Input)));
    }

    // The window's icons as Windows reports them: what it answers when asked for its big and small icons, and its class's.
    public static string Icons(IntPtr hwnd) {
        IntPtr big, small, small2;
        SendMessageTimeoutW(hwnd, 0x007F, (IntPtr)1, IntPtr.Zero, 2, 1000, out big);
        SendMessageTimeoutW(hwnd, 0x007F, (IntPtr)0, IntPtr.Zero, 2, 1000, out small);
        SendMessageTimeoutW(hwnd, 0x007F, (IntPtr)2, IntPtr.Zero, 2, 1000, out small2);
        IntPtr cls = GetClassLongPtr(hwnd, -14), clsSmall = GetClassLongPtr(hwnd, -34);
        return string.Format("asked for its big icon: {0}; small: {1}; small from the system: {2}; class icon: {3}; class small icon: {4}",
            big != IntPtr.Zero, small != IntPtr.Zero, small2 != IntPtr.Zero, cls != IntPtr.Zero, clsSmall != IntPtr.Zero);
    }

    [DllImport("user32.dll")] public static extern IntPtr GetParent(IntPtr hwnd);
    public delegate bool EnumProc(IntPtr hwnd, IntPtr lParam);
    [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr parent, EnumProc proc, IntPtr lParam);

    // A visible edit box anywhere inside a window, such as the box the desktop shows while a name is typed, with its parent's class.
    public static string EditBox(IntPtr window) {
        string found = null;
        EnumChildWindows(window, (h, l) => { if (ClassName(h) == "Edit" && IsWindowVisible(h)) { found = ClassName(GetParent(h)); return false; } return true; }, IntPtr.Zero);
        return found;
    }

    // Where a window is among the visible top-level windows, top to bottom, 0 being on top of all.
    public static int ZIndex(IntPtr hwnd) {
        int i = 0;
        for (IntPtr h = GetTopWindow(IntPtr.Zero); h != IntPtr.Zero; h = GetWindow(h, 2)) {
            if (!IsWindowVisible(h)) continue;
            if (h == hwnd) return i;
            i++;
        }
        return -1;
    }

    public static void Capture(Rect r, string file) {
        using (var bmp = new System.Drawing.Bitmap(r.Right - r.Left, r.Bottom - r.Top))
        using (var g = System.Drawing.Graphics.FromImage(bmp)) {
            g.CopyFromScreen(r.Left, r.Top, 0, 0, bmp.Size);
            bmp.Save(file, System.Drawing.Imaging.ImageFormat.Png);
        }
    }
}

// Polls the active window every 50 milliseconds on a thread of its own and keeps every change, to set beside the
// changes the app logged.
public sealed class FrontWatcher {
    public readonly List<string> Changes = new List<string>();
    volatile bool _stop;
    Thread _worker;
    public void Start() {
        _worker = new Thread(() => {
            IntPtr last = (IntPtr)(-1);
            while (!_stop) {
                IntPtr now = SbMore.GetForegroundWindow();
                if (now != last) {
                    last = now;
                    string line = string.Format("{0:HH:mm:ss.fff} 0x{1:X} {2} {3}", DateTime.Now, (long)now, now == IntPtr.Zero ? "none" : SbMore.ClassName(now), now == IntPtr.Zero ? 0 : SbMore.ProcessOf(now));
                    lock (Changes) Changes.Add(line);
                }
                Thread.Sleep(50);
            }
        });
        _worker.IsBackground = true;
        _worker.Start();
    }
    public string[] Stop() { _stop = true; _worker.Join(1000); lock (Changes) return Changes.ToArray(); }
}
'@
[void][SbMore]::SetProcessDpiAwarenessContext([IntPtr](-4))
$M = [SbMore]
$Auto = [System.Windows.Automation.AutomationElement]
$Tree = [System.Windows.Automation.TreeScope]
$VkTab = [uint16]0x09; $VkDelete = [uint16]0x2E; $VkF4 = [uint16]0x73; $VkLWin = [uint16]0x5B; $VkDown = [uint16]0x28
$VkT = [uint16]0x54; $VkW = [uint16]0x57; $VkL = [uint16]0x4C; $VkD = [uint16]0x44
$InstalledExe = Join-Path $env:LOCALAPPDATA 'Programs\ExplorerNote\ExplorerNote.exe'
$Settings = Join-Path $env:LOCALAPPDATA 'ExplorerNote\settings.json'
$NoMods = [uint16[]]@()

# Smart App Control is on in the Sandbox and refuses the app, which is not signed. It is turned off inside this Sandbox
# only, as it is on the development machine.
function Disable-SmartAppControl {
    $before = Get-AppControlInfo
    Set-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\CI\Policy' -Name VerifiedAndReputablePolicyState -Value 0 -Type DWord
    & CiTool.exe --refresh --json | Out-Null
    $script:appControlOff = $true
    Add-Result 'Sandbox' 'Smart App Control turned off inside the Sandbox' $null "before: $before"
}

# Settings with the detailed log on, written before the app first starts, so the log has every step.
function Set-DetailedLog {
    New-Item -ItemType Directory -Force (Split-Path $Settings) | Out-Null
    $json = '{' + "`r`n" + '  "prefix": "#",' + "`r`n" + '  "hotkey": "Ctrl+Shift+Alt+N",' + "`r`n" + '  "startWithWindows": true,' + "`r`n" + '  "detailedLog": true' + "`r`n" + '}'
    [System.IO.File]::WriteAllText($Settings, $json, $utf8)
}

function Get-AppProcess { Get-Process ExplorerNote -ErrorAction SilentlyContinue | Select-Object -First 1 }

# Installs the app from the copy in C:\App with --install --quiet, which also starts it, and returns its process.
function Install-App {
    if (-not (Test-Path $AppExe)) { Copy-Item $AppSource $AppFolder -Recurse }
    # Not Start-Process -Wait: in Windows PowerShell that also waits for the app --install starts, which keeps running.
    $installer = Start-Process $AppExe -ArgumentList '--install', '--quiet' -PassThru
    [void]$installer.WaitForExit(60000)
    [void](Wait-Until { $null -ne (Get-AppProcess) } 10000)
    Get-AppProcess
}

function Get-LogMark { if (Test-Path $AppLog) { @(Get-Content $AppLog).Count } else { 0 } }

# The app's log lines since a mark, without the date and the process number.
function Get-LogSince([int]$mark, [string]$pattern = '.') {
    if (-not (Test-Path $AppLog)) { return @() }
    @(Get-Content $AppLog | Select-Object -Skip $mark | Where-Object { $_ -match $pattern } | ForEach-Object { $_ -replace '^\S+ (\S+)\s+\d+\s+', '$1 ' })
}

# Whether the app holds the note hotkey now: Windows refuses this script the same keys while the app holds them.
function Test-AppHoldsHotkey {
    $ok = $N::RegisterHotKey([IntPtr]::Zero, 0x5151, 0x0002 -bor 0x0004 -bor 0x0001, 0x4E)
    if ($ok) { [void]$N::UnregisterHotKey([IntPtr]::Zero, 0x5151) }
    -not $ok
}

# Brings a window this check opened to the front, and says whether it got there. It joins the input of the window in
# front for a moment, which real use never does, so each time is noted: a change of the active window made this way
# may not raise Windows' foreground event, and Compare-FrontEvents counts those apart.
$global:SetFrontTimes = New-Object System.Collections.Generic.List[datetime]
function Set-Front([IntPtr]$hwnd) {
    $global:SetFrontTimes.Add((Get-Date))
    [void]$M::Front($hwnd)
    Wait-Until { $N::GetForegroundWindow() -eq $hwnd } 2000
}

function Send-Keys([uint16[]]$modifiers, [uint16]$key) { $N::Chord($modifiers, $key) }

function Get-Notes([string]$folder) { @(Get-ChildItem $folder -Filter '*.xnote' -Force -ErrorAction SilentlyContinue | ForEach-Object Name) }

# Presses Ctrl+Shift+Alt+N with the given window in front and reports what came of it: whether a new note appeared in
# the folder, whether its rename box opened, whether the app held the hotkey just before, and what the app logged.
function Invoke-NotePress([IntPtr]$front, [string]$folder, [switch]$NoRenameBox, [int]$wait = 4000) {
    $before = Get-Notes $folder
    $held = Test-AppHoldsHotkey
    $mark = Get-LogMark
    $app = Get-AppProcess
    $actualFront = $N::GetForegroundWindow()
    $sent = if ($actualFront -eq $front) { Send-Keys $NoteChord $VkN } else { 0 }
    $script:newNote = $null
    $made = Wait-Until { $script:newNote = @(Get-Notes $folder | Where-Object { $before -notcontains $_ }) | Select-Object -First 1; $null -ne $script:newNote } $wait
    $box = $false
    if ($made -and -not $NoRenameBox) { $box = Wait-Until { $N::RenameBox($front) -ne [IntPtr]::Zero } 3000 }
    Start-Sleep -Milliseconds 150
    $now = Get-AppProcess
    [pscustomobject]@{
        Sent = $sent; Made = $made; Note = $script:newNote; Box = $box; Held = $held
        SameApp = ($null -ne $app -and $null -ne $now -and $now.Id -eq $app.Id)
        Front = (Get-WindowInfo $actualFront); Log = ((Get-LogSince $mark 'hotkey|created|no note|notice|registered|released|error') -join ' / ')
    }
}
function Format-Press($p) { "sent $($p.Sent); note: $(if ($p.Made) { $p.Note } else { 'none' }); rename box: $($p.Box); app held the keys before: $($p.Held); same app process: $($p.SameApp); front: $($p.Front); log: $($p.Log)" }

# A small window of its own process that records every key it gets, standing in for another program.
function Start-KeyRecorder([string]$file) {
    $code = 'Add-Type -AssemblyName System.Windows.Forms; $f = New-Object Windows.Forms.Form; $f.Text = ''Key Recorder''; $f.Width = 420; $f.Height = 220; $f.KeyPreview = $true; ' +
        '$t = New-Object Windows.Forms.TextBox; $t.Dock = ''Fill''; $t.Multiline = $true; $f.Controls.Add($t); ' +
        '$f.Add_KeyDown({ param($s, $e) [IO.File]::AppendAllText(''' + $file + ''', (Get-Date -Format ''HH:mm:ss.fff'') + '' '' + $e.KeyData + [Environment]::NewLine) }); [void]$f.ShowDialog()'
    $p = Start-Process powershell.exe -ArgumentList '-NoProfile', '-Command', $code -PassThru
    $script:recorderWindow = $null
    [void](Wait-Until { $script:recorderWindow = @($N::TopWindows() | Where-Object { $N::ProcessOf($_) -eq $p.Id -and $N::Title($_) -eq 'Key Recorder' }) | Select-Object -First 1; $null -ne $script:recorderWindow } 20000)
    [pscustomobject]@{ Process = $p; Hwnd = [IntPtr]$script:recorderWindow; File = $file }
}

# The taskbar's buttons, by name, with their place on the screen.
function Get-TaskbarButtons {
    $tray = $Auto::FromHandle($M::FindWindowW('Shell_TrayWnd', $null))
    @($tray.FindAll($Tree::Descendants, [System.Windows.Automation.Condition]::TrueCondition) |
        Where-Object { $_.Current.ControlType.ProgrammaticName -eq 'ControlType.Button' -and $_.Current.Name } |
        ForEach-Object { [pscustomobject]@{ Name = $_.Current.Name; Rect = $_.Current.BoundingRectangle } })
}

# Clicks a point for real. Returns the events Windows took.
function Invoke-Click([double]$x, [double]$y, [switch]$Right, [int]$Times = 1) { $M::Click([int]$x, [int]$y, [bool]$Right, $Times) }

# An item in a File Explorer window's file list, found by its shown name.
function Find-ExplorerItem([IntPtr]$window, [string]$name) {
    $root = $Auto::FromHandle($window)
    $byName = New-Object System.Windows.Automation.PropertyCondition ($Auto::NameProperty, $name)
    $isItem = New-Object System.Windows.Automation.PropertyCondition ($Auto::ControlTypeProperty, [System.Windows.Automation.ControlType]::ListItem)
    $root.FindFirst($Tree::Descendants, (New-Object System.Windows.Automation.AndCondition $byName, $isItem))
}

# The app's note window, if one is open.
function Get-NoteWindow {
    $app = Get-AppProcess
    if (-not $app) { return [IntPtr]::Zero }
    $w = @($N::TopWindows() | Where-Object { $N::ProcessOf($_) -eq $app.Id -and $N::ClassName($_) -eq 'WinUIDesktopWin32WindowClass' }) | Select-Object -First 1
    if ($w) { [IntPtr]$w } else { [IntPtr]::Zero }
}

# Sets the 50 millisecond poll of the active window beside the app's own detail log: every change the poll saw should
# have an "active window" line in the log naming the same window within a second.
function Compare-FrontEvents([string[]]$changes, [int]$mark, [datetime]$after = [datetime]::MinValue) {
    $logged = @(Get-LogSince $mark 'active window: ' | ForEach-Object {
        if ($_ -match '^(\S+) detail active window: (0x[0-9A-F]+|none)') { [pscustomobject]@{ Time = [datetime]::ParseExact($Matches[1], 'HH:mm:ss.fff', $null); Hwnd = $Matches[2] } } })
    $missed = foreach ($c in $changes) {
        if ($c -notmatch '^(\S+) (0x[0-9A-F]+) ') { continue }
        $h = $Matches[2]
        if ($h -eq '0x0') { continue }
        $t = [datetime]::ParseExact($Matches[1], 'HH:mm:ss.fff', $null)
        if ($t -lt $after) { continue }
        if (-not @($logged | Where-Object { $_.Hwnd -eq $h -and [math]::Abs(($_.Time - $t).TotalMilliseconds) -le 1000 }).Count) {
            $byScript = @($global:SetFrontTimes | Where-Object { $d = ($t - $_).TotalMilliseconds; $d -ge -200 -and $d -le 1500 }).Count -gt 0
            if ($byScript) { "$c (after this script's own switch)" } else { $c }
        }
    }
    $own = @($missed | Where-Object { $_ -match "this script's own switch" })
    [pscustomobject]@{ Seen = $changes.Count; Logged = $logged.Count; Missed = @($missed); Own = $own.Count; Other = @($missed).Count - $own.Count }
}

# Saves the app's log and the poll of the active window to the results folder.
function Save-Evidence([string]$name, [string[]]$changes) {
    if (Test-Path $AppLog) { Copy-Item $AppLog (Join-Path $Results "$name-app-log.txt") -Force }
    [System.IO.File]::WriteAllLines((Join-Path $Results "$name-front-poll.txt"), $changes, $utf8)
}
