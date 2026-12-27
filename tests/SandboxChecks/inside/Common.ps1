# Helpers for the checks that run inside Windows Sandbox, in Windows PowerShell 5.1: real keys through SendInput, a
# hotkey registered from a script, File Explorer windows, waiting for the host, and writing results. Dot-source it.
# Nothing here runs on the host machine.

$ErrorActionPreference = 'Stop'
$Results = 'C:\Results'
# The published app is mapped read-only at C:\ExplorerNote; it runs from a copy, C:\App, as Start-App explains.
$AppSource = 'C:\ExplorerNote'
$AppFolder = 'C:\App'
$AppExe = Join-Path $AppFolder 'ExplorerNote.exe'
$Scratch = 'C:\Scratch'
$AppLog = Join-Path $env:LOCALAPPDATA 'ExplorerNote\explorer-note.log'
$utf8 = New-Object System.Text.UTF8Encoding $false

Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;

public static class SbNative {
    [StructLayout(LayoutKind.Sequential)] public struct KeyboardInput { public ushort Vk; public ushort Scan; public uint Flags; public uint Time; public IntPtr Extra; }
    [StructLayout(LayoutKind.Sequential)] public struct MouseInput { public int Dx; public int Dy; public uint Data; public uint Flags; public uint Time; public IntPtr Extra; }
    [StructLayout(LayoutKind.Explicit)] public struct InputUnion { [FieldOffset(0)] public MouseInput Mouse; [FieldOffset(0)] public KeyboardInput Keyboard; }
    [StructLayout(LayoutKind.Sequential)] public struct Input { public uint Type; public InputUnion U; }
    [StructLayout(LayoutKind.Sequential)] public struct Msg { public IntPtr Hwnd; public uint Message; public IntPtr WParam; public IntPtr LParam; public uint Time; public int X; public int Y; }

    [DllImport("user32.dll", SetLastError = true)] public static extern uint SendInput(uint count, Input[] inputs, int size);
    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hwnd);
    [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hwnd, out uint processId);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetClassNameW(IntPtr hwnd, StringBuilder name, int max);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetWindowTextW(IntPtr hwnd, StringBuilder text, int max);
    [DllImport("user32.dll")] public static extern IntPtr GetParent(IntPtr hwnd);
    [DllImport("user32.dll")] public static extern IntPtr GetWindow(IntPtr hwnd, uint command);
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hwnd);
    [DllImport("user32.dll", SetLastError = true)] public static extern bool RegisterHotKey(IntPtr hwnd, int id, uint modifiers, uint key);
    [DllImport("user32.dll")] public static extern bool UnregisterHotKey(IntPtr hwnd, int id);
    [DllImport("user32.dll")] public static extern int GetMessageW(out Msg msg, IntPtr hwnd, uint min, uint max);
    [DllImport("user32.dll")] public static extern bool PostThreadMessageW(uint thread, uint message, IntPtr wParam, IntPtr lParam);
    [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
    public delegate bool EnumProc(IntPtr hwnd, IntPtr lParam);
    [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc proc, IntPtr lParam);
    [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr parent, EnumProc proc, IntPtr lParam);

    public static string ClassName(IntPtr hwnd) { var sb = new StringBuilder(256); GetClassNameW(hwnd, sb, 256); return sb.ToString(); }
    public static string Title(IntPtr hwnd) { var sb = new StringBuilder(512); GetWindowTextW(hwnd, sb, 512); return sb.ToString(); }
    public static uint ProcessOf(IntPtr hwnd) { uint id; GetWindowThreadProcessId(hwnd, out id); return id; }

    static Input Key(ushort vk, ushort scan, uint flags) {
        var input = new Input { Type = 1 };
        input.U.Keyboard = new KeyboardInput { Vk = vk, Scan = scan, Flags = flags };
        return input;
    }

    // Presses the modifiers, then the key, then lets go in reverse order. Returns how many events Windows took.
    public static uint Chord(ushort[] modifiers, ushort key) {
        var inputs = new List<Input>();
        foreach (ushort m in modifiers) inputs.Add(Key(m, 0, 0));
        inputs.Add(Key(key, 0, 0));
        inputs.Add(Key(key, 0, 2));
        for (int i = modifiers.Length - 1; i >= 0; i--) inputs.Add(Key(modifiers[i], 0, 2));
        return SendInput((uint)inputs.Count, inputs.ToArray(), Marshal.SizeOf(typeof(Input)));
    }

    // Types text as Unicode characters, one press and release each.
    public static uint Text(string text) {
        var inputs = new List<Input>();
        foreach (char c in text) { inputs.Add(Key(0, c, 4)); inputs.Add(Key(0, c, 4 | 2)); }
        return SendInput((uint)inputs.Count, inputs.ToArray(), Marshal.SizeOf(typeof(Input)));
    }

    // Every visible top-level window, as handles.
    public static IntPtr[] TopWindows() {
        var found = new List<IntPtr>();
        EnumWindows((h, l) => { if (IsWindowVisible(h)) found.Add(h); return true; }, IntPtr.Zero);
        return found.ToArray();
    }

    // The rename box File Explorer shows under a tab: an Edit window whose parent is a CtrlNotifySink.
    public static IntPtr RenameBox(IntPtr window) {
        IntPtr found = IntPtr.Zero;
        EnumChildWindows(window, (h, l) => {
            if (ClassName(h) == "Edit" && IsWindowVisible(h) && ClassName(GetParent(h)) == "CtrlNotifySink") { found = h; return false; }
            return true;
        }, IntPtr.Zero);
        return found;
    }
}

// A hotkey registered on a thread of its own, which counts each time Windows reports it pressed.
public sealed class HotkeyProbe {
    public int Count;
    public bool Registered;
    public int Error;
    uint _thread;
    Thread _worker;

    public void Start(uint modifiers, uint key) {
        var ready = new ManualResetEvent(false);
        _worker = new Thread(() => {
            _thread = SbNative.GetCurrentThreadId();
            SbNative.Msg msg;
            Registered = SbNative.RegisterHotKey(IntPtr.Zero, 1, modifiers, key);
            Error = Marshal.GetLastWin32Error();
            ready.Set();
            while (SbNative.GetMessageW(out msg, IntPtr.Zero, 0, 0) > 0) {
                if (msg.Message == 0x0312) Interlocked.Increment(ref Count);
            }
            SbNative.UnregisterHotKey(IntPtr.Zero, 1);
        });
        _worker.IsBackground = true;
        _worker.Start();
        ready.WaitOne();
    }

    public void Stop() {
        SbNative.PostThreadMessageW(_thread, 0x0012, IntPtr.Zero, IntPtr.Zero);
        _worker.Join(2000);
    }
}
'@

$N = [SbNative]
# Virtual keys: Ctrl, Shift, Alt, N, F2, Enter, Esc.
$VkControl = [uint16]0x11; $VkShift = [uint16]0x10; $VkAlt = [uint16]0x12
$VkN = [uint16]0x4E; $VkF2 = [uint16]0x71; $VkEnter = [uint16]0x0D; $VkEscape = [uint16]0x1B
$NoteChord = [uint16[]]@($VkControl, $VkShift, $VkAlt)

function Wait-Until([scriptblock]$condition, [int]$ms = 5000) {
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    while ($sw.ElapsedMilliseconds -lt $ms) { if (& $condition) { return $true }; Start-Sleep -Milliseconds 50 }
    [bool](& $condition)
}

# A window as results show it: class and program, and its title only when asked.
function Get-WindowInfo([IntPtr]$hwnd, [switch]$WithTitle) {
    if ($hwnd -eq [IntPtr]::Zero) { return 'none' }
    $name = try { (Get-Process -Id $N::ProcessOf($hwnd)).ProcessName } catch { '?' }
    $text = "0x{0:X} {1} of {2}" -f [int64]$hwnd, $N::ClassName($hwnd), $name
    if ($WithTitle) { $text += " '$($N::Title($hwnd))'" }
    $text
}

# Results are one JSON object a line in results.jsonl, read back by the host script.
function Add-Result([string]$area, [string]$check, $ok, [string]$detail) {
    $line = [pscustomobject]@{ Time = (Get-Date -Format 'HH:mm:ss.fff'); Area = $area; Check = $check; Result = $(if ($null -eq $ok) { 'recorded' } elseif ($ok) { 'passed' } else { 'FAILED' }); Detail = $detail } | ConvertTo-Json -Compress
    [System.IO.File]::AppendAllText((Join-Path $Results 'results.jsonl'), $line + "`r`n", $utf8)
}

# Asks the host script to do something on the host, such as minimizing this Sandbox's window, and waits for its answer.
function Request-Host([string]$action, [int]$seconds = 60) {
    $ack = Join-Path $Results "ack-$action.json"
    Remove-Item $ack -ErrorAction SilentlyContinue
    [System.IO.File]::WriteAllText((Join-Path $Results "request-$action.flag"), (Get-Date -Format o), $utf8)
    if (-not (Wait-Until { Test-Path $ack } ($seconds * 1000))) { return $null }
    Start-Sleep -Milliseconds 200
    Get-Content $ack -Raw | ConvertFrom-Json
}

# File Explorer windows, one entry per tab, with the folder each shows.
function Get-Views {
    $shell = New-Object -ComObject Shell.Application
    foreach ($w in @($shell.Windows())) {
        # A window that is closing can still be listed, with no handle or no folder.
        try { if ([System.IO.Path]::GetFileName($w.FullName) -ne 'explorer.exe' -or -not $w.HWND) { continue } } catch { continue }
        $path = $null; try { $path = $w.Document.Folder.Self.Path } catch { }
        [pscustomobject]@{ Hwnd = [IntPtr][int64]$w.HWND; Path = $path; Window = $w }
    }
}

# Opens a new File Explorer window on a folder and waits until it is the active window. A window File Explorer has just
# opened comes to the front by itself.
function Open-Explorer([string]$path) {
    $before = @(Get-Views | ForEach-Object { [int64]$_.Hwnd })
    Start-Process explorer.exe -ArgumentList "`"$path`"" | Out-Null
    $script:opened = $null
    [void](Wait-Until { $script:opened = Get-Views | Where-Object { $_.Path -ieq $path -and $before -notcontains [int64]$_.Hwnd } | Select-Object -First 1; $null -ne $script:opened } 15000)
    if (-not $script:opened) { throw "File Explorer did not open $path" }
    [void](Wait-Until { $N::GetForegroundWindow() -eq $script:opened.Hwnd } 5000)
    $script:opened
}

function Close-Explorer($view) { try { $view.Window.Quit() } catch { } }

# Sends keys only when the window in front is the one given, which this check opened. Returns what was sent, or throws.
function Send-ToWindow([IntPtr]$expected, [scriptblock]$send) {
    $front = $N::GetForegroundWindow()
    if ($front -ne $expected) { throw "Keys not sent: the active window is $(Get-WindowInfo $front), not $(Get-WindowInfo $expected)" }
    & $send
}

# What Windows' application control says inside the Sandbox: the Smart App Control state (0 off, 1 on, 2 evaluation),
# the policies it enforces, and its latest refusals.
function Get-AppControlInfo {
    $state = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\CI\Policy' -ErrorAction SilentlyContinue).VerifiedAndReputablePolicyState
    $policies = try { @((& CiTool.exe -lp -json | Out-String | ConvertFrom-Json).Policies | Where-Object { $_.IsEnforced } | ForEach-Object { $_.FriendlyName }) -join ', ' } catch { 'not read' }
    $events = @(Get-WinEvent -LogName 'Microsoft-Windows-CodeIntegrity/Operational' -MaxEvents 50 -ErrorAction SilentlyContinue |
        Where-Object { $_.Id -in 3033, 3034, 3076, 3077, 3089 } | Select-Object -First 3 |
        ForEach-Object { "$($_.Id): $((($_.Message -split "`n")[0]).Trim())" })
    "Smart App Control state: $state; enforced policies: $policies; latest refusals: $($events -join ' / ')"
}

# Starts the published app with the given arguments and returns its process. It runs from a copy in C:\App. If Windows'
# application control refuses it, which happened on 2026-12-27 for the copy on the mapped folder, what the Sandbox says
# is recorded and Smart App Control is turned off inside this Sandbox only, as it is on the development machine.
function Start-App([string[]]$arguments = @('--background')) {
    if (-not (Test-Path $AppExe)) { Copy-Item $AppSource $AppFolder -Recurse }
    try { return Start-Process $AppExe -ArgumentList $arguments -PassThru }
    catch {
        if ($script:appControlOff) { throw }
        Add-Result 'Sandbox' 'Windows refused to start the app; what application control says' $null "$($_.Exception.Message.Trim()) $(Get-AppControlInfo)"
        Set-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\CI\Policy' -Name VerifiedAndReputablePolicyState -Value 0 -Type DWord
        & CiTool.exe --refresh --json | Out-Null
        $script:appControlOff = $true
        $p = Start-Process $AppExe -ArgumentList $arguments -PassThru
        Add-Result 'Sandbox' 'With Smart App Control off in the Sandbox, the app starts' $true (Get-AppControlInfo)
        return $p
    }
}

# Dialogs File Explorer owns, such as the Rename message: windows of class #32770 of explorer.exe.
function Get-ExplorerDialogs {
    $explorers = @(Get-Process explorer -ErrorAction SilentlyContinue | ForEach-Object { [uint32]$_.Id })
    @($N::TopWindows() | Where-Object { $N::ClassName($_) -eq '#32770' -and $explorers -contains $N::ProcessOf($_) })
}
