# Checks the log with the debug build in the background: a start line with the version, a stop line, and an error in a
# timer, in the handling of a pipe command, in a file watcher's callback and in the handling of a window message, each
# forced with the debug-only --fault switch, each written to the log with its stack, and each followed by the app
# carrying on: it is still running, and it still quits cleanly when asked. No window is opened and no keystrokes or
# mouse input are simulated.
# Run with: powershell -NoProfile -ExecutionPolicy Bypass -File Run-LogChecks.ps1
# Build ExplorerNote.slnx first. Only one copy of the app runs per user, so an installed copy that is running is asked
# to quit with its own --quit, which saves an open note first, and is started again with --background at the end. If it
# does not quit, nothing is checked. Writes log-result.md beside this script.

$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$exe = Join-Path $repo 'src\ExplorerNote.App\bin\Debug\net11.0-windows10.0.26100.0\win-x64\ExplorerNote.exe'
if (-not (Test-Path $exe)) { throw "Build ExplorerNote.slnx first: $exe is missing" }
$log = Join-Path (Split-Path $exe) 'explorer-note.log'
$faultFile = Join-Path (Split-Path $exe) 'fault-check.tmp'
$installed = Join-Path $env:LOCALAPPDATA 'Programs\ExplorerNote\ExplorerNote.exe'
$utf8 = New-Object System.Text.UTF8Encoding $false
$results = New-Object System.Collections.Generic.List[object]

function Add-Result([string]$check, [bool]$ok, [string]$detail) {
    $results.Add([pscustomobject]@{ Check = $check; Result = $(if ($ok) { 'passed' } else { 'FAILED' }); Detail = $detail })
}
function Wait-Until([scriptblock]$condition, [int]$ms = 5000) {
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    while ($sw.ElapsedMilliseconds -lt $ms) { if (& $condition) { return $true }; Start-Sleep -Milliseconds 100 }
    & $condition
}
function Get-LogLength { if (Test-Path $log) { @(Get-Content $log).Count } else { 0 } }
function Get-LogSince([int]$lines) { if (Test-Path $log) { @(Get-Content $log | Select-Object -Skip $lines) } else { @() } }
function Get-AppProcesses { @(Get-Process ExplorerNote -ErrorAction SilentlyContinue) }
function Invoke-Exe([string]$path, [string[]]$arguments) {
    $p = Start-Process $path -ArgumentList $arguments -PassThru
    [void]$p.WaitForExit(15000)
    $p
}
function Get-CrashReports {
    @(Get-ChildItem 'C:\ProgramData\Microsoft\Windows\WER\ReportArchive', 'C:\ProgramData\Microsoft\Windows\WER\ReportQueue', "$env:LOCALAPPDATA\Microsoft\Windows\WER\ReportArchive", "$env:LOCALAPPDATA\Microsoft\Windows\WER\ReportQueue" -Directory -ErrorAction SilentlyContinue |
        Where-Object Name -match 'ExplorerNote' | ForEach-Object { $_.FullName })
}

# The installed copy, if it is the one running, is put back afterward.
$installedRunning = @(Get-AppProcesses | Where-Object { $_.Path -ieq $installed })
$others = @(Get-AppProcesses | Where-Object { $_.Path -ine $installed })
if ($others.Count) { throw "Another copy of the app is running ($($others[0].Path)). Quit it first." }
if ($installedRunning.Count) {
    [void](Invoke-Exe $installed '--quit')
    if (-not (Wait-Until { (Get-AppProcesses).Count -eq 0 } 10000)) {
        throw 'The installed copy did not quit, perhaps because an open note cannot save. Nothing was checked.'
    }
}

$crashesBefore = Get-CrashReports
try {
    # Start and stop.
    $mark = Get-LogLength
    $app = Start-Process $exe -ArgumentList '--background' -PassThru
    $started = Wait-Until { (Get-LogSince $mark) -match '\sinfo\s+start: Explorer Note \S+' } 8000
    Add-Result 'A start line with the version' $started (((Get-LogSince $mark) | Where-Object { $_ -match 'start:' }) -join ' ')
    [void](Invoke-Exe $exe '--quit')
    $ended = $app.WaitForExit(8000)
    $stopLine = ((Get-LogSince $mark) | Where-Object { $_ -match 'stop: Explorer Note' }) -join ' '
    Add-Result 'A stop line with the version, written before the app ends' ($ended -and $app.ExitCode -eq 0 -and $stopLine) "exit code $(if ($ended) { $app.ExitCode }); $stopLine"

    # A forced error in each place: logged with its stack, and the app carries on.
    foreach ($place in 'timer', 'pipe', 'watcher', 'message') {
        $mark = Get-LogLength
        $app = Start-Process $exe -ArgumentList '--background' -PassThru
        [void](Wait-Until { (Get-LogSince $mark) -match 'start:' } 8000)
        [void](Invoke-Exe $exe '--fault', $place)
        $pattern = "ERROR\s+error in [^,]+, the app carries on: System.InvalidOperationException: Forced error in a (file |window )?$place"
        $logged = Wait-Until { ((Get-LogSince $mark) -join "`n") -match $pattern } 8000
        Start-Sleep -Seconds 1
        $running = -not $app.HasExited
        [void](Invoke-Exe $exe '--quit')
        $ended = $app.WaitForExit(8000)
        if (-not $ended) { $app.Kill() }
        $lines = Get-LogSince $mark
        $stack = ($lines -join "`n") -match '\n\s+at ExplorerNote\.App\.'
        $first = ($lines | Where-Object { $_ -cmatch ' ERROR ' } | Select-Object -First 1)
        Add-Result "An error in a $place is logged with its stack, and the app carries on" ($logged -and $stack -and $running -and $ended -and $app.ExitCode -eq 0) "logged: $logged; stack: $stack; still running a second later: $running; quit cleanly: $($ended -and $app.ExitCode -eq 0); $first"
    }
}
finally {
    Remove-Item $faultFile -ErrorAction SilentlyContinue
    foreach ($p in Get-AppProcesses | Where-Object { $_.Path -ieq $exe }) { $p.Kill() }
    if ($installedRunning.Count) {
        Start-Process $installed -ArgumentList '--background'
        [void](Wait-Until { @(Get-AppProcesses | Where-Object { $_.Path -ieq $installed }).Count -eq 1 } 8000)
    }
}
$back = -not $installedRunning.Count -or @(Get-AppProcesses | Where-Object { $_.Path -ieq $installed }).Count -eq 1
Add-Result 'The installed copy runs again, if it ran before' $back "it ran before: $([bool]$installedRunning.Count)"
$newCrashes = @(Get-CrashReports | Where-Object { $crashesBefore -notcontains $_ })
Add-Result 'No crash report was made for Windows to send' ($newCrashes.Count -eq 0) "$($newCrashes.Count) new"

$passed = @($results | Where-Object Result -eq 'passed').Count
$lines = @(
    '# Log checks',
    '',
    "Run on $(Get-Date -Format 'yyyy-MM-dd HH:mm') by Run-LogChecks.ps1: $passed of $($results.Count) passed, with the debug build. No window was opened and no keystrokes or mouse input were simulated.",
    '',
    '| Check | Result | Detail |',
    '| --- | --- | --- |'
) + ($results | ForEach-Object { "| $($_.Check) | $($_.Result) | $(($_.Detail -replace '\|', '/') -replace [regex]::Escape($repo), '<repository>') |" })
[System.IO.File]::WriteAllLines((Join-Path $PSScriptRoot 'log-result.md'), $lines, $utf8)
"$passed of $($results.Count) passed"
