# Checks how the note moves: the lift when it is picked up, the tilt while it is dragged, the settle when it is let go,
# and that every effect stops when Windows' animation setting is turned off while the note is open.
# The debug build drags its own note along a set path through the same calls a real pointer makes (MotionCheck.cs), in
# front of a plain white window, and measures the paper on the screen. No input is simulated.
# When the check asks for it, this script turns Windows' animation setting off and later back on. The change is made
# without SPIF_UPDATEINIFILE, so it is never written to the user profile, and a finally block restores what it was.
# Windows announces a change to open windows only when it is saved to the profile, so the script makes the same
# announcement itself: WM_SETTINGCHANGE for SPI_SETCLIENTAREAANIMATION, sent to every top-level window.
# Run with: powershell -NoProfile -ExecutionPolicy Bypass -File Run-MotionChecks.ps1
# Build ExplorerNote.slnx first. A white area with a note on it shows in the middle of the screen for about 15 seconds.
# Writes motion-result.md beside this script. Scratch files go in scratch\, removed at the end.

$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$exe = Join-Path $repo 'src\ExplorerNote.App\bin\Debug\net11.0-windows10.0.26100.0\win-x64\ExplorerNote.exe'
if (-not (Test-Path $exe)) { throw "Build ExplorerNote.slnx first: $exe is missing" }
$scratch = Join-Path $PSScriptRoot 'scratch\motion'
if (Test-Path $scratch) { Remove-Item $scratch -Recurse -Force }
New-Item -ItemType Directory $scratch | Out-Null
$note = Join-Path $scratch '#Groceries.xnote'
[System.IO.File]::WriteAllText($note, "Milk`r`nEggs", (New-Object System.Text.UTF8Encoding $false))

Add-Type -AssemblyName System.Windows.Forms
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class MotionCheckNative {
    [DllImport("user32.dll")] static extern bool SystemParametersInfo(uint action, uint param, ref int value, uint update);
    [DllImport("user32.dll")] static extern bool SystemParametersInfo(uint action, uint param, IntPtr value, uint update);
    [DllImport("user32.dll")] static extern IntPtr SendMessageTimeout(IntPtr hwnd, uint msg, IntPtr wParam, IntPtr lParam, uint flags, uint timeout, out IntPtr result);
    // SPI_GETCLIENTAREAANIMATION
    public static bool GetAnimations() { int on = 0; SystemParametersInfo(0x1042, 0, ref on, 0); return on != 0; }
    // SPI_SETCLIENTAREAANIMATION with SPIF_SENDCHANGE only: announced to open windows, not saved to the profile.
    public static bool SetAnimations(bool on) { return SystemParametersInfo(0x1043, 0, (IntPtr)(on ? 1 : 0), 2); }
    // WM_SETTINGCHANGE to HWND_BROADCAST, skipping any window that is not responding.
    public static void Announce() { IntPtr ignored; SendMessageTimeout((IntPtr)0xFFFF, 0x001A, (IntPtr)0x1043, IntPtr.Zero, 0x0002, 1000, out ignored); }
}
'@

function Wait-Signal([string]$name, $process, [int]$seconds) {
    $path = Join-Path $scratch "$name.signal"
    $until = (Get-Date).AddSeconds($seconds)
    while ((Get-Date) -lt $until) {
        if (Test-Path $path) { return $true }
        if ($process.HasExited) { return $false }
        Start-Sleep -Milliseconds 50
    }
    $false
}

$original = [MotionCheckNative]::GetAnimations()
$log = New-Object System.Collections.Generic.List[string]
$log.Add("Windows' animation setting before the check: $(if ($original) { 'on' } else { 'off' })")
$exitCode = $null
try {
    if (-not $original) {
        [void][MotionCheckNative]::SetAnimations($true)
        $log.Add('Turned on for the check, since the lift and tilt only show with it on')
    }

    $start = New-Object System.Diagnostics.ProcessStartInfo $exe
    $start.Arguments = '--motion-check "' + $scratch + '" "' + $note + '"'
    $start.UseShellExecute = $false
    $process = [System.Diagnostics.Process]::Start($start)

    if (Wait-Signal 'turn-off' $process 40) {
        $accepted = [MotionCheckNative]::SetAnimations($false)
        [MotionCheckNative]::Announce()
        $log.Add("Turned the setting off while the note was held and moving, as the check asked. Windows accepted it: $accepted. Reads back as $(if ([MotionCheckNative]::GetAnimations()) { 'on' } else { 'off' })")
    }
    else { $log.Add('The check never asked for the setting to be turned off') }

    if (Wait-Signal 'turn-on' $process 40) {
        $accepted = [MotionCheckNative]::SetAnimations($true)
        [MotionCheckNative]::Announce()
        $log.Add("Turned the setting back on while the note was open, as the check asked. Windows accepted it: $accepted. Reads back as $(if ([MotionCheckNative]::GetAnimations()) { 'on' } else { 'off' })")
    }
    else { $log.Add('The check never asked for the setting to be turned back on') }

    if ($process.WaitForExit(30000)) { $exitCode = $process.ExitCode }
}
finally {
    if ([MotionCheckNative]::GetAnimations() -ne $original) {
        [void][MotionCheckNative]::SetAnimations($original)
        [MotionCheckNative]::Announce()
    }
    if ($process -and -not $process.HasExited) { $process.Kill() }
}
$restored = [MotionCheckNative]::GetAnimations()
$log.Add("Windows' animation setting after the check: $(if ($restored) { 'on' } else { 'off' })")

$json = Join-Path $scratch 'motion.json'
if (-not (Test-Path $json)) { throw 'The note wrote no results' }
$data = Get-Content $json -Raw | ConvertFrom-Json
$byName = @{}
foreach ($m in $data.measurements) { $byName[$m.name] = $m }
$rest = $byName['at rest']

$checks = New-Object System.Collections.Generic.List[object]
function Add-Check([string]$check, [bool]$passed, [string]$detail) {
    $checks.Add([pscustomobject]@{ Check = $check; Result = $(if ($passed) { 'passed' } else { 'FAILED' }); Detail = $detail })
    Write-Host ("{0,-7} {1} {2}" -f $(if ($passed) { 'passed' } else { 'FAILED' }), $check, $detail)
}
function Show($m) { "scale $($m.scale), tilt $($m.tiltDegrees) degrees, shadow $($m.shadowDarkness)" }
function Test-Rest($m) { $m -and -not $m.error -and [math]::Abs($m.scale - 1) -le 0.01 -and [math]::Abs($m.tiltDegrees) -le 0.5 }
function Test-Lifted($m) { $m -and -not $m.error -and $m.scale -ge 1.02 -and $m.scale -le 1.04 }
function Test-RestShadow($m) { [math]::Abs($m.shadowDarkness - $rest.shadowDarkness) -le [math]::Max(2, $rest.shadowDarkness * 0.25) }

Add-Check 'At rest: full size, straight' (Test-Rest $rest) (Show $rest)
$m = $byName['picked up and held still']
Add-Check 'Picked up: grows to about 1.03 and stays straight' ((Test-Lifted $m) -and [math]::Abs($m.tiltDegrees) -le 0.5) (Show $m)
Add-Check 'Picked up: the shadow deepens' ($m.shadowDarkness -ge [math]::Max($rest.shadowDarkness * 1.5, $rest.shadowDarkness + 2)) "$($m.shadowDarkness) against $($rest.shadowDarkness) at rest"
Add-Check 'Picked up: the shadow is not cut off by the window edge' ($m.edgeStep -le 3) "step $($m.edgeStep) at the window's bottom edge"
$m = $byName['moving right at full speed']
Add-Check 'Moving right: tilts clockwise, up to 3 degrees' ((Test-Lifted $m) -and $m.tiltDegrees -ge 1.5 -and $m.tiltDegrees -le 3.3) (Show $m)
$m = $byName['moving left at full speed']
Add-Check 'Moving left: tilts the other way' ((Test-Lifted $m) -and $m.tiltDegrees -le -1.5 -and $m.tiltDegrees -ge -3.3) (Show $m)
$m = $byName['held still after moving']
Add-Check 'Held still: straightens and stays lifted' ((Test-Lifted $m) -and [math]::Abs($m.tiltDegrees) -le 0.5) (Show $m)
$m = $byName['let go and settled']
Add-Check 'Let go: back to full size, straight, rest shadow' ((Test-Rest $m) -and (Test-RestShadow $m)) (Show $m)
$frames = $data.frames.'drag with effects'
Add-Check 'Frames while dragging with effects: 60 a second, no long frame' ($frames.averageMs -le 17.5 -and $frames.over33Ms -le 1) "$($frames.count) frames, average $($frames.averageMs) ms, 95th percentile $($frames.p95Ms) ms, worst $($frames.worstMs) ms, $($frames.over33Ms) over 33.4 ms"
Add-Check 'The note saw the setting turn off while it was held' (@($data.events) -contains 'effects turned off during the drag: True') ''
$m = $byName['moving after the setting turned off']
Add-Check 'Setting turned off mid-drag: the note drops the lift and tilt at once' ((Test-Rest $m) -and (Test-RestShadow $m) -and -not $m.effectsOn) (Show $m)
$m = $byName['let go with the setting off']
Add-Check 'Let go with the setting off: at rest' ((Test-Rest $m) -and (Test-RestShadow $m)) (Show $m)
$m = $byName['picked up with the setting off']
Add-Check 'Picked up with the setting off: no lift' ((Test-Rest $m) -and (Test-RestShadow $m)) (Show $m)
$m = $byName['moving right with the setting off']
Add-Check 'Moving with the setting off: no tilt' (Test-Rest $m) (Show $m)
Add-Check 'The note saw the setting come back on' (@($data.events) -contains 'effects back on: True') ''
$m = $byName['picked up after the setting came back on']
Add-Check 'Setting back on: the lift returns' (Test-Lifted $m) (Show $m)
$m = $byName['let go at the end']
Add-Check 'Let go at the end: at rest' (Test-Rest $m) (Show $m)
Add-Check 'The note closed cleanly' ($exitCode -eq 0) "exit code $exitCode"
Add-Check "Windows' animation setting is as it was" ($restored -eq $original) ''
$errors = @($data.events | Where-Object { $_ -like 'error:*' })
Add-Check 'No error inside the check' ($errors.Count -eq 0) (($errors -join ' ') -replace "`r?`n", ' ')

$screens = [System.Windows.Forms.Screen]::AllScreens.Count

# Each measurement's screen capture, kept beside this script and out of git.
Add-Type -AssemblyName System.Drawing
$captures = Join-Path $PSScriptRoot 'motion-captures'
if (Test-Path $captures) { Remove-Item $captures -Recurse -Force }
New-Item -ItemType Directory $captures | Out-Null
Get-ChildItem $scratch -Filter '*.bmp' | ForEach-Object {
    $image = [System.Drawing.Image]::FromFile($_.FullName)
    $image.Save((Join-Path $captures ($_.BaseName + '.png')), [System.Drawing.Imaging.ImageFormat]::Png)
    $image.Dispose()
}
Remove-Item $scratch -Recurse -Force
$passed = @($checks | Where-Object Result -eq 'passed').Count
$utf8 = New-Object System.Text.UTF8Encoding $false
$lines = @(
    '# Motion checks',
    '',
    "Run on $(Get-Date -Format 'yyyy-MM-dd HH:mm') by Run-MotionChecks.ps1: $passed of $($checks.Count) passed. No keystrokes or mouse input were simulated. Monitors: $screens, at $([math]::Round($data.displayScale * 100)) percent scaling.",
    '',
    '| Check | Result | Detail |',
    '| --- | --- | --- |'
) + ($checks | ForEach-Object { "| $($_.Check) | $($_.Result) | $($_.Detail -replace '\|', '/') |" }) + @(
    '',
    '## Measured on the screen',
    '',
    'Scale is the paper''s side against its size at rest. Tilt is read from the slope of the paper''s top edge. Shadow is how much darker the white backdrop is from 10 to 30 device-independent pixels below the paper, on a scale of 0 to 255.',
    '',
    'The last two columns are what the note''s motion code held at that moment: whether it was lifted, and the tilt it had set on the paper.',
    '',
    '| Moment | Effects on | Scale | Tilt, degrees | Shadow | Edge step | Lifted | Tilt set |',
    '| --- | --- | --- | --- | --- | --- | --- | --- |'
) + ($data.measurements | ForEach-Object { "| $($_.name) | $($_.effectsOn) | $($_.scale) | $($_.tiltDegrees) | $($_.shadowDarkness) | $($_.edgeStep) | $($_.lifted) | $($_.visualTilt) |" }) + @(
    '',
    '## Frames',
    ''
) + ($data.frames.PSObject.Properties | ForEach-Object { "- $($_.Name): $($_.Value.count) frames, average $($_.Value.averageMs) ms, 95th percentile $($_.Value.p95Ms) ms, worst $($_.Value.worstMs) ms, $($_.Value.over33Ms) over 33.4 ms" }) + @(
    '',
    '## Setting changes',
    ''
) + ($log | ForEach-Object { "- $_" }) + @(
    '',
    '## Events inside the note',
    ''
) + (@($data.events) + @($data.longFrames | ForEach-Object { "long frame: $_" }) | ForEach-Object { "- $_" })
[System.IO.File]::WriteAllLines((Join-Path $PSScriptRoot 'motion-result.md'), $lines, $utf8)
"$passed of $($checks.Count) passed"
