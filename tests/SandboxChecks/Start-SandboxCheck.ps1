# Runs one check inside Windows Sandbox, a throwaway copy of Windows that is erased when it closes, so real keys and
# clicks can be used without touching this machine's desktop or files.
# Run with: powershell -NoProfile -ExecutionPolicy Bypass -File Start-SandboxCheck.ps1 [-Check Probe] [-Times 10] [-SkipPublish]
#
# What it does, in order:
# 1. Refuses to run if a Windows Sandbox is already open: that one is someone else's, and only one runs at a time.
# 2. Publishes the app to artifacts\ExplorerNote, as README.md's build step does, unless -SkipPublish is given.
# 3. Makes a run folder under results\, which git ignores, and writes the Sandbox's configuration file there. It holds
#    this machine's paths. Networking, the shared clipboard, printers, the microphone and the camera are off. The
#    published app and the inside\ scripts are mapped read-only; the run folder is the one writable folder. For
#    -Check WindowChecks, the debug build, published self-contained, and tests\WindowChecks are mapped read-only too.
# 4. Starts the Sandbox, whose logon command runs inside\Run-Inside.ps1 -Check <name> -Times <n>.
# 5. While it runs, answers the inside script's requests to put the Sandbox window in front, minimize it, or put a
#    small window of this script's own in front of it. It touches no other window.
# 6. Waits for done.flag, at most -TimeoutMinutes. The inside script then shuts the Sandbox down; if it is still open a
#    minute later, or the time ran out, the Sandbox processes this script started are stopped by process id.
# 7. Writes <check>-result.md beside this script from the run's results.jsonl.

param(
    [string]$Check = 'Probe',
    [int]$Times = 10,
    [int]$TimeoutMinutes = 20,
    [switch]$SkipPublish
)

$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$appFolder = Join-Path $repo 'artifacts\ExplorerNote'
$insideFolder = Join-Path $PSScriptRoot 'inside'
$sandboxExe = Join-Path $env:WINDIR 'System32\WindowsSandbox.exe'
$utf8 = New-Object System.Text.UTF8Encoding $false
if (-not (Test-Path (Join-Path $insideFolder "$Check.ps1"))) { throw "No inside\$Check.ps1" }
if (-not (Test-Path $sandboxExe)) { throw 'Windows Sandbox is not installed on this machine.' }

Add-Type -AssemblyName System.Windows.Forms
Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Text;
public static class SandboxHost {
    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hwnd);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hwnd, int command);
    [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr hwnd);
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hwnd);
    [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hwnd, out uint processId);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetClassNameW(IntPtr hwnd, StringBuilder name, int max);
    public delegate bool EnumProc(IntPtr hwnd, IntPtr lParam);
    [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc proc, IntPtr lParam);
    [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr parent, EnumProc proc, IntPtr lParam);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetWindowTextW(IntPtr hwnd, StringBuilder text, int max);
    [DllImport("user32.dll")] public static extern IntPtr SendMessageW(IntPtr hwnd, uint message, IntPtr wParam, IntPtr lParam);
    public static string ClassName(IntPtr hwnd) { var sb = new StringBuilder(256); GetClassNameW(hwnd, sb, 256); return sb.ToString(); }
    public static uint ProcessOf(IntPtr hwnd) { uint id; GetWindowThreadProcessId(hwnd, out id); return id; }
    // The text of a dialog's children, joined.
    public static string DialogText(IntPtr dialog) {
        var all = new StringBuilder();
        EnumChildWindows(dialog, (h, l) => { var t = new StringBuilder(2048); GetWindowTextW(h, t, 2048); all.Append(t).Append(' '); return true; }, IntPtr.Zero);
        return all.ToString();
    }
    // Presses a dialog's button by sending it the button's own click message. No input is simulated.
    public static bool PressButton(IntPtr dialog, string text) {
        IntPtr found = IntPtr.Zero;
        EnumChildWindows(dialog, (h, l) => { var t = new StringBuilder(64); GetWindowTextW(h, t, 64); if (ClassName(h) == "Button" && t.ToString() == text) { found = h; return false; } return true; }, IntPtr.Zero);
        if (found == IntPtr.Zero) return false;
        SendMessageW(found, 0x00F5, IntPtr.Zero, IntPtr.Zero);
        return true;
    }
    // The visible top-level windows of the given processes.
    public static IntPtr[] WindowsOf(uint[] processes) {
        var set = new HashSet<uint>(processes);
        var found = new List<IntPtr>();
        EnumWindows((h, l) => { if (IsWindowVisible(h) && set.Contains(ProcessOf(h))) found.Add(h); return true; }, IntPtr.Zero);
        return found.ToArray();
    }
}
'@
$H = [SandboxHost]

function Get-SandboxProcesses { @(Get-Process | Where-Object { $_.ProcessName -like 'WindowsSandbox*' }) }
# A window on this machine, as the results name it. The results go into a file git keeps, so a window that is neither
# the Sandbox's nor this script's is not named: which programs the owner has in front is the owner's business.
function Describe([IntPtr]$hwnd) {
    if ($hwnd -eq [IntPtr]::Zero) { return 'none' }
    $name = try { (Get-Process -Id $H::ProcessOf($hwnd)).ProcessName } catch { '?' }
    if ($name -like 'WindowsSandbox*') { return 'a window of the Sandbox' }
    'another program''s window'
}

if ((Get-SandboxProcesses).Count) {
    throw 'A Windows Sandbox is already running. It is not this script''s, so it is left open and no check runs.'
}

if (-not $SkipPublish) {
    $env:DOTNET_CLI_TELEMETRY_OPTOUT = '1'
    $env:DOTNET_NOLOGO = '1'
    & dotnet publish (Join-Path $repo 'src\ExplorerNote.App\ExplorerNote.App.csproj') -c Release -r win-x64 --self-contained true -o $appFolder | Out-Host
    if ($LASTEXITCODE -ne 0) { throw 'dotnet publish failed' }
}
if (-not (Test-Path (Join-Path $appFolder 'ExplorerNote.exe'))) { throw "No published app in $appFolder" }

# The WindowChecks check runs the scripts in tests\WindowChecks, which need the debug build. The Sandbox has no .NET
# runtime, so the debug build is published self-contained, to artifacts\ExplorerNote-debug.
$extra = ''
if ($Check -eq 'WindowChecks') {
    $debugFolder = Join-Path $repo 'artifacts\ExplorerNote-debug'
    if (-not $SkipPublish) {
        & dotnet publish (Join-Path $repo 'src\ExplorerNote.App\ExplorerNote.App.csproj') -c Debug -r win-x64 --self-contained true -o $debugFolder | Out-Host
        if ($LASTEXITCODE -ne 0) { throw 'dotnet publish of the debug build failed' }
    }
    if (-not (Test-Path (Join-Path $debugFolder 'ExplorerNote.exe'))) { throw "No published debug build in $debugFolder" }
    $windowChecks = Join-Path $repo 'tests\WindowChecks'
    $extra = "<MappedFolder><HostFolder>$([System.Security.SecurityElement]::Escape($debugFolder))</HostFolder><SandboxFolder>C:\ExplorerNoteDebug</SandboxFolder><ReadOnly>true</ReadOnly></MappedFolder>" +
        "<MappedFolder><HostFolder>$([System.Security.SecurityElement]::Escape($windowChecks))</HostFolder><SandboxFolder>C:\WindowChecks</SandboxFolder><ReadOnly>true</ReadOnly></MappedFolder>"
}

$run = Join-Path $PSScriptRoot ("results\{0:yyyyMMdd-HHmmss}-{1}" -f (Get-Date), $Check)
New-Item -ItemType Directory -Force $run | Out-Null
$esc = { param($text) [System.Security.SecurityElement]::Escape($text) }
$config = @"
<Configuration>
  <Networking>Disable</Networking>
  <ClipboardRedirection>Disable</ClipboardRedirection>
  <PrinterRedirection>Disable</PrinterRedirection>
  <AudioInput>Disable</AudioInput>
  <VideoInput>Disable</VideoInput>
  <MappedFolders>
    <MappedFolder>
      <HostFolder>$(& $esc $appFolder)</HostFolder>
      <SandboxFolder>C:\ExplorerNote</SandboxFolder>
      <ReadOnly>true</ReadOnly>
    </MappedFolder>
    <MappedFolder>
      <HostFolder>$(& $esc $insideFolder)</HostFolder>
      <SandboxFolder>C:\Checks</SandboxFolder>
      <ReadOnly>true</ReadOnly>
    </MappedFolder>
    <MappedFolder>
      <HostFolder>$(& $esc $run)</HostFolder>
      <SandboxFolder>C:\Results</SandboxFolder>
      <ReadOnly>false</ReadOnly>
    </MappedFolder>
    $extra
  </MappedFolders>
  <LogonCommand>
    <Command>powershell.exe -NoProfile -ExecutionPolicy Bypass -File C:\Checks\Run-Inside.ps1 -Check $Check -Times $Times</Command>
  </LogonCommand>
</Configuration>
"@
$wsb = Join-Path $run 'sandbox.wsb'
[System.IO.File]::WriteAllText($wsb, $config, $utf8)

$ours = @{}
$form = $null
$timeline = New-Object System.Collections.Generic.List[string]
function Note([string]$text) { $timeline.Add(('{0:HH:mm:ss} {1}' -f (Get-Date), $text)); Write-Host $text }
function Update-Ours { foreach ($p in Get-SandboxProcesses) { if (-not $ours.ContainsKey($p.Id)) { $ours[$p.Id] = $p.ProcessName; Note "Sandbox process started: $($p.ProcessName) ($($p.Id))" } } }
# The Sandbox's own window. The classic Windows Sandbox draws it from WindowsSandboxClient, with the class #32770 a
# dialog has; the updated one from WindowsSandboxRemoteSession. On this machine either may start, depending on whether
# the Sandbox's attempt to update itself works.
function Get-SandboxWindow {
    $clients = [uint32[]]@($ours.Keys | Where-Object { $ours[$_] -in 'WindowsSandboxClient', 'WindowsSandboxRemoteSession' })
    if (-not $clients.Count) { return $null }
    @($H::WindowsOf($clients)) | Select-Object -First 1
}

$sw = [System.Diagnostics.Stopwatch]::StartNew()
$launcher = Start-Process $sandboxExe -ArgumentList "`"$wsb`"" -PassThru
$ours[$launcher.Id] = 'WindowsSandbox'
Note "Windows Sandbox started with $([System.IO.Path]::GetFileName($run))\sandbox.wsb"
$done = Join-Path $run 'done.flag'
try {
    $lastFront = ''
    while (-not (Test-Path $done) -and $sw.Elapsed.TotalMinutes -lt $TimeoutMinutes) {
        Update-Ours
        if ($form) { [System.Windows.Forms.Application]::DoEvents() }

        # Which window is active on this machine, noted each time it changes, by class and program only.
        $nowFront = $H::GetForegroundWindow()
        $sandboxWindow = Get-SandboxWindow
        $frontText = if ($sandboxWindow -and $nowFront -eq $sandboxWindow) { 'the Sandbox window' } elseif ($form -and $nowFront -eq $form.Handle) { 'this script''s own window' } else { Describe $nowFront }
        if ($frontText -ne $lastFront) { Note "Active window on the host: $frontText"; $lastFront = $frontText }

        # On this machine the Sandbox first tries to update itself, fails, and asks whether to send feedback about it.
        # The answer is No, so nothing is sent; the Sandbox then goes on as the classic Windows Sandbox.
        $launchers = [uint32[]]@($ours.Keys | Where-Object { $ours[$_] -eq 'WindowsSandbox' })
        foreach ($dialog in @($H::WindowsOf($launchers) | Where-Object { $H::ClassName($_) -eq '#32770' })) {
            $text = $H::DialogText($dialog)
            if ($text -match 'submit feedback' -and $H::PressButton($dialog, '&No')) { Note "The Sandbox asked to send feedback about: $(($text -replace '\s+', ' ').Trim()) Answered No." }
        }
        foreach ($request in @(Get-ChildItem $run -Filter 'request-*.flag' -ErrorAction SilentlyContinue)) {
            $action = $request.BaseName -replace '^request-', ''
            Remove-Item $request.FullName
            $window = Get-SandboxWindow
            $ok = $false
            if ($window) {
                switch ($action) {
                    'front' {
                        if ($form) { $form.Close(); $form.Dispose(); $script:form = $null }
                        [void]$H::ShowWindow($window, 9)
                        [void]$H::SetForegroundWindow($window)
                        Start-Sleep -Milliseconds 500
                        $ok = $H::GetForegroundWindow() -eq $window
                    }
                    'minimized' {
                        [void]$H::ShowWindow($window, 6)
                        Start-Sleep -Milliseconds 500
                        $ok = $H::IsIconic($window)
                    }
                    'behind' {
                        [void]$H::ShowWindow($window, 9)
                        Start-Sleep -Milliseconds 300
                        $script:form = New-Object System.Windows.Forms.Form
                        $form.Text = 'Explorer Note Sandbox check'
                        $form.Width = 420; $form.Height = 160
                        $form.StartPosition = 'CenterScreen'
                        $form.TopMost = $true
                        $form.Show()
                        $form.Activate()
                        [System.Windows.Forms.Application]::DoEvents()
                        Start-Sleep -Milliseconds 500
                        [System.Windows.Forms.Application]::DoEvents()
                        $ok = $H::GetForegroundWindow() -ne $window -and -not $H::IsIconic($window)
                    }
                }
            }
            $front = $H::GetForegroundWindow()
            $detail = "asked '$action'; Sandbox window found: $([bool]$window); minimized: $(if ($window) { $H::IsIconic($window) }); active window on the host: $(if ($window -and $front -eq $window) { 'the Sandbox window' } elseif ($form -and $front -eq $form.Handle) { 'this script''s own window' } else { Describe $front })"
            Note $detail
            [System.IO.File]::WriteAllText((Join-Path $run "ack-$action.json"), ([pscustomobject]@{ Done = $ok; Detail = $detail } | ConvertTo-Json -Compress), $utf8)
        }
        Start-Sleep -Milliseconds 250
    }
    $finished = Test-Path $done
    Note $(if ($finished) { "The inside script finished after $([int]$sw.Elapsed.TotalSeconds) seconds" } else { "No result after $TimeoutMinutes minutes" })

    # The inside script shuts the Sandbox down. Give it a minute.
    $closed = $false
    $wait = [System.Diagnostics.Stopwatch]::StartNew()
    while ($wait.Elapsed.TotalSeconds -lt 60) {
        Update-Ours
        if (-not @(Get-SandboxProcesses | Where-Object { $ours.ContainsKey($_.Id) }).Count) { $closed = $true; break }
        Start-Sleep -Seconds 1
    }
    Note $(if ($closed) { 'The Sandbox closed by itself' } else { 'The Sandbox was still open' })
}
finally {
    if ($form) { $form.Close(); $form.Dispose() }
    foreach ($id in @($ours.Keys)) {
        $p = Get-Process -Id $id -ErrorAction SilentlyContinue
        if ($p -and $p.ProcessName -like 'WindowsSandbox*') { Note "Stopping $($p.ProcessName) ($id), started by this script"; Stop-Process -Id $id -Force }
    }
}

# The results, as a table beside this script. Paths in them are the Sandbox's own, not this machine's.
$rows = @()
$jsonl = Join-Path $run 'results.jsonl'
if (Test-Path $jsonl) { $rows = @(Get-Content $jsonl | Where-Object { $_.Trim() } | ForEach-Object { $_ | ConvertFrom-Json }) }
$checked = @($rows | Where-Object { $_.Result -ne 'recorded' })
$passed = @($checked | Where-Object { $_.Result -eq 'passed' }).Count
$lines = @(
    "# Sandbox check: $Check",
    '',
    "Run on $(Get-Date -Format 'yyyy-MM-dd HH:mm') by Start-SandboxCheck.ps1 -Check ${Check}: $passed of $($checked.Count) passed, inside Windows Sandbox (test level 1). $(if (-not $finished) { 'The inside script did not finish in time.' })",
    '',
    '| Time | Area | Check | Result | Detail |',
    '| --- | --- | --- | --- | --- |'
) + ($rows | ForEach-Object { "| $($_.Time) | $($_.Area) | $($_.Check) | $($_.Result) | $(($_.Detail -replace '\|', '/') -replace '\r?\n', ' ') |" }) + @(
    '',
    'On the host:',
    ''
) + ($timeline | ForEach-Object { "- $_" })
[System.IO.File]::WriteAllLines((Join-Path $PSScriptRoot "$($Check.ToLowerInvariant())-result.md"), $lines, $utf8)
"$passed of $($checked.Count) passed; run folder: $run"
