# Sets what the app believed was the active window beside what it really was, for one Sandbox run.
# Run with: powershell -NoProfile -ExecutionPolicy Bypass -File Compare-FrontLog.ps1 -Run results\<run folder> [-Name hotkey]
#
# The app's detail log has a line for each foreground event it handled, "active window: 0x...". Its belief at any moment
# is the window of the last such line. The check's poll, <name>-front-poll.txt, has the window really in front, read
# every 50 milliseconds. At each change on either side, the belief and the real window 300 milliseconds later are
# compared. Where they differ, the stretch lasts until either changes again. A stretch where the real window is File
# Explorer or the desktop and the belief is not is one where the hotkey cannot work.

param(
    [Parameter(Mandatory = $true)][string]$Run,
    [string]$Name = '*'
)

$ErrorActionPreference = 'Stop'
$explorerClasses = 'CabinetWClass', 'Progman', 'WorkerW'
foreach ($pollFile in Get-ChildItem $Run -Filter "$Name-front-poll.txt") {
    $base = $pollFile.Name -replace '-front-poll\.txt$', ''
    $logFile = Join-Path $Run "$base-app-log.txt"
    if (-not (Test-Path $logFile)) { continue }
    $parse = { param($t) [datetime]::ParseExact($t, 'HH:mm:ss.fff', $null) }
    $real = @(Get-Content $pollFile.FullName | Where-Object { $_ -match '^(\S+) (0x[0-9A-F]+) (\S+)' } | ForEach-Object { [pscustomobject]@{ Time = & $parse $Matches[1]; Hwnd = $Matches[2]; Class = $Matches[3] } })
    $belief = @(Get-Content $logFile | Where-Object { $_ -match '^\S+ (\S+)\s+\d+ detail active window: (0x[0-9A-F]+|none)(?: (\S+))?' } | ForEach-Object { [pscustomobject]@{ Time = & $parse $Matches[1]; Hwnd = $Matches[2]; Class = $Matches[3] } })
    $start = if ($belief.Count) { $belief[0].Time } else { [datetime]::MaxValue }
    $stretches = New-Object System.Collections.Generic.List[object]
    $times = @(@($real | ForEach-Object Time) + @($belief | ForEach-Object Time) | Where-Object { $_ -ge $start } | Sort-Object -Unique)
    $last = $null
    for ($i = 0; $i -lt $times.Count; $i++) {
        $at = $times[$i].AddMilliseconds(300)
        $r = $real | Where-Object { $_.Time -le $at } | Select-Object -Last 1
        $b = $belief | Where-Object { $_.Time -le $at } | Select-Object -Last 1
        if (-not $r -or $r.Hwnd -eq '0x0' -or ($b -and $b.Hwnd -eq $r.Hwnd)) { $last = $null; continue }
        $end = if ($i + 1 -lt $times.Count) { $times[$i + 1] } else { $at }
        if ($end -lt $at) { continue }
        $key = "$($r.Hwnd)|$(if ($b) { $b.Hwnd })"
        if ($last -and $last.Key -eq $key) { $last.Seconds = [math]::Round(($end - $last.Start).TotalSeconds, 2); continue }
        $dead = $explorerClasses -contains $r.Class -and -not ($b -and $explorerClasses -contains $b.Class)
        $last = [pscustomobject]@{
            Key = $key; Start = $times[$i]; From = $times[$i].ToString('HH:mm:ss.fff'); Seconds = [math]::Round(($end - $times[$i]).TotalSeconds, 2)
            Real = "$($r.Hwnd) $($r.Class)"; Believed = $(if ($b) { "$($b.Hwnd) $($b.Class)" } else { 'nothing yet' }); HotkeyDead = $dead
        }
        $stretches.Add($last)
    }
    $deadOnes = @($stretches | Where-Object HotkeyDead)
    "${base}: $($real.Count) real changes, $($belief.Count) logged; $($stretches.Count) times the app's belief was wrong 300 ms after a change; $($deadOnes.Count) of them with File Explorer or the desktop really in front and the app believing otherwise, $([math]::Round((($deadOnes | Measure-Object Seconds -Sum).Sum), 1)) seconds in all"
    $stretches | ForEach-Object { "  $($_.From) for $($_.Seconds) s: really $($_.Real), believed $($_.Believed)$(if ($_.HotkeyDead) { ' (hotkey cannot work)' })" }
}
