# Runs the scripts in tests\WindowChecks inside Windows Sandbox, where their windows take the front from no one, on a
# machine where the app is installed and running, as the owner's is: after each script the installed copy must be
# running again, own the note file type again, and have its settings byte for byte. The scripts expect the
# repository's layout, so it is rebuilt under C:\Repo: the debug build, published self-contained because the Sandbox
# has no .NET runtime, where the build puts it, and the scripts in tests\WindowChecks. Their result files are copied to
# the results folder. Run-InstallChecks.ps1 is not run here: the Sandbox runs everything as an administrator, and that
# check is about installing without administrator rights. $Times is not used.

. (Join-Path $PSScriptRoot 'Repro.ps1')
Disable-SmartAppControl
$repoCopy = 'C:\Repo'
$debugDir = Join-Path $repoCopy 'src\ExplorerNote.App\bin\Debug\net11.0-windows10.0.26100.0\win-x64'
$checksDir = Join-Path $repoCopy 'tests\WindowChecks'
New-Item -ItemType Directory -Force $debugDir, (Split-Path $checksDir) | Out-Null
Copy-Item 'C:\ExplorerNoteDebug\*' $debugDir -Recurse
Copy-Item 'C:\WindowChecks' $checksDir -Recurse
foreach ($old in 'result.md', 'motion-result.md', 'explorer-result.md', 'log-result.md', 'install-result.md') { Remove-Item (Join-Path $checksDir $old) -ErrorAction SilentlyContinue }

# A settings file, as the owner's machine has one, so the checks can be seen to leave it byte for byte.
Set-DetailedLog
$app = Install-App
$command = 'HKCU:\Software\Classes\ExplorerNote.Note\shell\open\command'
function Get-Owner { (Get-ItemProperty $command -ErrorAction SilentlyContinue).'(default)' }
$ownerBefore = Get-Owner
$settingsHash = (Get-FileHash $Settings).Hash
Add-Result 'Setup' 'The app is installed and running, and owns the note file type' ($null -ne $app -and $ownerBefore -eq "`"$InstalledExe`" `"%1`"") "file type: $($ownerBefore.Replace($env:LOCALAPPDATA, '%LOCALAPPDATA%'))"
[void](Request-Host 'minimized')
# A Sandbox session shows a console of its own a moment after its first File Explorer window opens, which takes the
# front for a moment (PLAN.md section 11, experiment F). It is let come and go first: the Explorer checks need each
# File Explorer window they open to come to the front.
$settle = Join-Path $Scratch 'settle'
New-Item -ItemType Directory -Force $settle | Out-Null
$view = Open-Explorer $settle
Start-Sleep -Seconds 8
Close-Explorer $view
Start-Sleep -Seconds 1

foreach ($checkScript in 'Run-WindowChecks', 'Run-MotionChecks', 'Run-ExplorerChecks', 'Run-LogChecks') {
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $output = @(& powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $checksDir "$checkScript.ps1") 2>&1 | ForEach-Object { "$_" })
    $summary = @($output | Where-Object { $_ -match '^\d+ of \d+ passed$' }) | Select-Object -Last 1
    $failed = @($output | Where-Object { $_ -match '^FAILED' }) -join ' / '
    $allPassed = $summary -match '^(\d+) of \1 passed$'
    Add-Result 'Checks' $checkScript $allPassed "$(if ($summary) { $summary } else { 'no summary: ' + (($output | Select-Object -Last 3) -join ' / ') }), in $([int]$sw.Elapsed.TotalSeconds) s$(if ($failed) { "; $failed" })"
    # What the script left behind: the installed copy as it was.
    Start-Sleep -Seconds 3
    [void](Wait-Until { $null -ne (Get-AppProcess) } 8000)
    $running = @(Get-Process ExplorerNote -ErrorAction SilentlyContinue | ForEach-Object { $_.Path })
    $owner = Get-Owner
    $sameSettings = (Get-FileHash $Settings).Hash -eq $settingsHash
    Add-Result 'Installed copy' "After $checkScript" (($running -contains $InstalledExe) -and $running.Count -eq 1 -and $owner -eq $ownerBefore -and $sameSettings) "running: $(($running | ForEach-Object { $_.Replace($env:LOCALAPPDATA, '%LOCALAPPDATA%') }) -join ', '); file type: $($owner.Replace($env:LOCALAPPDATA, '%LOCALAPPDATA%')); settings byte for byte: $sameSettings"
}

foreach ($file in 'result.md', 'motion-result.md', 'explorer-result.md', 'log-result.md') {
    $source = Join-Path $checksDir $file
    if (Test-Path $source) { Copy-Item $source (Join-Path $Results "windowchecks-$file") }
}
