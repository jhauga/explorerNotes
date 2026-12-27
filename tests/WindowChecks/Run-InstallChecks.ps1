# Checks --install and --uninstall: installed for this user with no administrator rights, every entry of PLAN.md
# section 6 written, the installed app working, and after uninstall every entry gone, the notes where they were, and
# the registry exports from before install and after uninstall the same.
# Run with: powershell -NoProfile -ExecutionPolicy Bypass -File Run-InstallChecks.ps1
# Needs the debug build and the published app: dotnet build ExplorerNote.slnx, then
#   dotnet publish src\ExplorerNote.App\ExplorerNote.App.csproj -c Release -r win-x64 --self-contained true -o artifacts\ExplorerNote
# Removes the development registration for the run and puts it back at the end, if there was one. Installs to
# %LOCALAPPDATA%\Programs\ExplorerNote, uninstalls, then deletes that folder, which uninstall leaves for the user.
# An app already installed there is uninstalled first, keeping its settings, and is not put back: the check stops
# unless -ReplaceInstalled says that is wanted, and afterward the app has to be installed again.
# Writes install-result.md and the three registry exports, kept out of git, beside this script.

param([switch]$ReplaceInstalled)

$ErrorActionPreference = 'Stop'
$env:EXPLORERNOTE_CHECKS = '1'
$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$debugExe = Join-Path $repo 'src\ExplorerNote.App\bin\Debug\net11.0-windows10.0.26100.0\win-x64\ExplorerNote.exe'
$published = Join-Path $repo 'artifacts\ExplorerNote\ExplorerNote.exe'
foreach ($needed in $debugExe, $published) { if (-not (Test-Path $needed)) { throw "Missing $needed; see the comment at the top of this script" } }
$installFolder = Join-Path $env:LOCALAPPDATA 'Programs\ExplorerNote'
$installedExe = Join-Path $installFolder 'ExplorerNote.exe'
$settingsFile = Join-Path $env:LOCALAPPDATA 'ExplorerNote\settings.json'
$scratch = Join-Path $PSScriptRoot 'scratch\install'
$utf8 = New-Object System.Text.UTF8Encoding $false
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
$Auto = [System.Windows.Automation.AutomationElement]

$results = New-Object System.Collections.Generic.List[object]
function Add-Result([string]$area, [string]$check, [bool]$passed, [string]$detail) {
    $detail = $detail.Replace($env:LOCALAPPDATA, '%LOCALAPPDATA%').Replace($scratch, 'scratch\install')
    $results.Add([pscustomobject]@{ Area = $area; Check = $check; Result = $(if ($passed) { 'passed' } else { 'FAILED' }); Detail = $detail })
    Write-Host ("{0,-7} {1}: {2} {3}" -f $(if ($passed) { 'passed' } else { 'FAILED' }), $area, $check, $detail)
}
function Invoke-Exe([string]$exe, [string]$arguments) {
    $start = New-Object System.Diagnostics.ProcessStartInfo $exe
    $start.Arguments = $arguments
    $start.UseShellExecute = $false
    $p = [System.Diagnostics.Process]::Start($start)
    [void]$p.WaitForExit(60000)
    $p
}
function Wait-Until([scriptblock]$condition, [int]$ms = 5000) {
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    while ($sw.ElapsedMilliseconds -lt $ms) { if (& $condition) { return $true }; Start-Sleep -Milliseconds 100 }
    & $condition
}
function Get-AppProcesses { @(Get-Process ExplorerNote -ErrorAction SilentlyContinue) }

# Every registry entry PLAN.md section 6 lists, as text: whole keys the app owns, and the app's own values in keys
# other programs share. Values naming the app's folders are written with %LOCALAPPDATA% so exports compare as text.
function Export-Registry {
    $lines = New-Object System.Collections.Generic.List[string]
    function Add-Key([string]$path) {
        if (-not (Test-Path $path)) { $lines.Add("$path : absent"); return }
        foreach ($key in @(Get-Item $path) + @(Get-ChildItem $path -Recurse)) {
            $lines.Add("[$($key.Name)]")
            foreach ($name in $key.GetValueNames() | Sort-Object) { $lines.Add("  '$name' = $($key.GetValue($name, $null, 'DoNotExpandEnvironmentNames'))") }
        }
    }
    function Add-Values([string]$path, [string]$pattern) {
        $key = Get-Item $path -ErrorAction SilentlyContinue
        $names = if ($key) { @($key.GetValueNames() | Where-Object { $_ -match $pattern } | Sort-Object) } else { @() }
        if ($names.Count -eq 0) { $lines.Add("$path values matching '$pattern' : none") }
        foreach ($name in $names) { $lines.Add("$path '$name' = $($key.GetValue($name))") }
    }
    Add-Key 'HKCU:\Software\Classes\.xnote'
    Add-Key 'HKCU:\Software\Classes\ExplorerNote.Note'
    Add-Key 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\.xnote'
    Add-Key 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\RecentDocs\.xnote'
    Add-Key 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\ExplorerNote'
    Add-Values 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' '^ExplorerNote$'
    Add-Values 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ApplicationAssociationToasts' 'ExplorerNote'
    Add-Values 'HKCU:\Software\Classes\Local Settings\Software\Microsoft\Windows\Shell\MuiCache' 'ExplorerNote'
    $icons = @(Get-ChildItem 'HKCU:\Control Panel\NotifyIconSettings' -ErrorAction SilentlyContinue | Where-Object { (Get-ItemProperty $_.PSPath).ExecutablePath -match 'ExplorerNote' })
    if ($icons.Count -eq 0) { $lines.Add('HKCU:\Control Panel\NotifyIconSettings entries naming ExplorerNote : none') }
    foreach ($icon in $icons) { $lines.Add("HKCU:\Control Panel\NotifyIconSettings\$($icon.PSChildName) ExecutablePath = $((Get-ItemProperty $icon.PSPath).ExecutablePath)") }
    $lines.Add("settings.json : $(if (Test-Path $settingsFile) { (Get-FileHash $settingsFile).Hash } else { 'absent' })")
    foreach ($log in 'explorer-note.log', 'explorer-note.old.log') { $lines.Add("$log : $(if (Test-Path (Join-Path (Split-Path $settingsFile) $log)) { 'present' } else { 'absent' })") }
    $lines.Add("install folder : $(if (Test-Path $installFolder) { 'present' } else { 'absent' })")
    @($lines | ForEach-Object { $_.Replace($env:LOCALAPPDATA, '%LOCALAPPDATA%') })
}

# Start from nothing running, no development registration, and no earlier install.
if ((Test-Path $installedExe) -and -not $ReplaceInstalled) {
    throw "Explorer Note is installed in $installFolder. This check would uninstall it and leave it uninstalled. Run it with -ReplaceInstalled to allow that, and install again afterward."
}
$devRegistered = (Get-ItemProperty 'HKCU:\Software\Classes\ExplorerNote.Note\shell\open\command' -ErrorAction SilentlyContinue).'(default)' -eq "`"$debugExe`" `"%1`""
[void](Invoke-Exe $debugExe '--quit')
[void](Invoke-Exe $debugExe '--unregister')
if (Test-Path $installedExe) {
    [void](Invoke-Exe $installedExe '--uninstall --keep-settings --quiet')
    [void](Wait-Until { (Get-AppProcesses).Count -eq 0 } 8000)
    Remove-Item $installFolder -Recurse -Force
}
if (Test-Path $scratch) { Remove-Item $scratch -Recurse -Force }
New-Item -ItemType Directory $scratch | Out-Null
$settingsBackup = if (Test-Path $settingsFile) { [System.IO.File]::ReadAllBytes($settingsFile) } else { $null }

$before = Export-Registry
$before | Set-Content -Encoding utf8 (Join-Path $PSScriptRoot 'registry-before-install.txt')

try {
    $admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    $install = Invoke-Exe $published '--install --quiet'
    [void](Wait-Until { @(Get-AppProcesses | Where-Object { $_.Path -ieq $installedExe }).Count -eq 1 } 8000)
    Add-Result 'Install' 'Runs for this user without administrator rights' ($install.ExitCode -eq 0 -and -not $admin) "exit code $($install.ExitCode); this check ran as an administrator: $admin"
    Add-Result 'Install' 'Copies the app to the install folder' (Test-Path $installedExe) $installFolder
    $command = (Get-ItemProperty 'HKCU:\Software\Classes\ExplorerNote.Note\shell\open\command' -ErrorAction SilentlyContinue).'(default)'
    $type = Get-ItemProperty 'HKCU:\Software\Classes\.xnote' -ErrorAction SilentlyContinue
    Add-Result 'Install' 'Registers the note file type for the installed app' ($type.'(default)' -eq 'ExplorerNote.Note' -and $type.PerceivedType -eq 'text' -and $command -eq "`"$installedExe`" `"%1`"" -and $null -ne (Get-ItemProperty 'HKCU:\Software\Classes\ExplorerNote.Note').NeverShowExt) $command
    $run = (Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -ErrorAction SilentlyContinue).ExplorerNote
    Add-Result 'Install' 'Starts with Windows, as the settings say' ($run -eq "`"$installedExe`" --background") $run
    $entry = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\ExplorerNote' -ErrorAction SilentlyContinue
    Add-Result 'Install' 'Appears in Settings > Apps with its uninstall command' ($entry.DisplayName -eq 'Explorer Note' -and $entry.UninstallString -eq "`"$installedExe`" --uninstall" -and $entry.NoModify -eq 1 -and $entry.NoRepair -eq 1) "$($entry.DisplayName) $($entry.DisplayVersion)"
    Add-Result 'Install' 'The installed app is running' (@(Get-AppProcesses | Where-Object { $_.Path -ieq $installedExe }).Count -eq 1) ''

    # Use it: a note made and edited with the installed app.
    $note = Join-Path $scratch '#Groceries.xnote'
    [System.IO.File]::WriteAllBytes($note, $utf8.GetBytes('Milk'))
    Start-Process $note
    $window = $null
    $installedId = (Get-AppProcesses | Where-Object { $_.Path -ieq $installedExe } | Select-Object -First 1).Id
    [void](Wait-Until { $script:window = $Auto::RootElement.FindFirst('Children', (New-Object System.Windows.Automation.PropertyCondition ($Auto::ProcessIdProperty, [int]$installedId))); $null -ne $script:window } 8000)
    if ($window) {
        Start-Sleep -Milliseconds 800
        $body = $window.FindFirst('Descendants', (New-Object System.Windows.Automation.PropertyCondition ($Auto::AutomationIdProperty, 'NoteBody')))
        $body.GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern).SetValue("Milk`rEggs`rBread")
        Start-Sleep -Milliseconds 1600
        $window.GetCurrentPattern([System.Windows.Automation.WindowPattern]::Pattern).Close()
        Start-Sleep -Milliseconds 800
    }
    $text = [System.IO.File]::ReadAllText($note, $utf8)
    Add-Result 'Install' 'A double-clicked note opens in the installed app and saves' ($null -ne $window -and $text -eq "Milk`r`nEggs`r`nBread") ("'" + ($text -replace "`r", '\r' -replace "`n", '\n') + "'")

    $during = Export-Registry
    $during | Set-Content -Encoding utf8 (Join-Path $PSScriptRoot 'registry-after-install.txt')

    # Uninstall, removing the settings, which are put back afterward so the machine ends as it started.
    $uninstall = Invoke-Exe $installedExe '--uninstall --remove-settings --quiet'
    $ended = Wait-Until { (Get-AppProcesses).Count -eq 0 } 8000
    Add-Result 'Uninstall' 'Ends the running app and finishes' ($uninstall.ExitCode -eq 0 -and $ended) "exit code $($uninstall.ExitCode)"
    Add-Result 'Uninstall' 'Removes the settings when asked to' (-not (Test-Path $settingsFile) -and -not (Test-Path (Split-Path $settingsFile))) ''
    Add-Result 'Uninstall' 'Leaves the note where it was, as plain text' ((Test-Path $note) -and [System.IO.File]::ReadAllText($note, $utf8) -eq "Milk`r`nEggs`r`nBread") $note
    Add-Result 'Uninstall' 'The note type no longer opens with the app; any text editor reads the file' (-not (Test-Path 'HKCU:\Software\Classes\.xnote') -and -not (Test-Path 'Registry::HKEY_CLASSES_ROOT\.xnote')) ''
    Add-Result 'Uninstall' 'Leaves its own folder for the user, as it says' (Test-Path $installedExe) $installFolder
}
finally {
    if ($null -ne $settingsBackup) {
        New-Item -ItemType Directory (Split-Path $settingsFile) -Force | Out-Null
        [System.IO.File]::WriteAllBytes($settingsFile, $settingsBackup)
    }
    foreach ($p in Get-AppProcesses) { if ($p.Path -ieq $installedExe) { $p.Kill() } }
    Start-Sleep -Milliseconds 500
    if (Test-Path $installFolder) { Remove-Item $installFolder -Recurse -Force }
}

$after = Export-Registry
$after | Set-Content -Encoding utf8 (Join-Path $PSScriptRoot 'registry-after-uninstall.txt')
$difference = @(Compare-Object $before $after)
Add-Result 'Exports' 'The export after uninstall matches the export before install' ($difference.Count -eq 0) ($(if ($difference.Count) { ($difference | ForEach-Object { "$($_.SideIndicator) $($_.InputObject)" }) -join ' ; ' } else { "$($before.Count) lines, the same" }))
$added = @(Compare-Object $before $during | Where-Object SideIndicator -eq '=>' | ForEach-Object { $_.InputObject })

# Put back the development registration the owner's hand checks use, if there was one.
if ($devRegistered) { [void](Invoke-Exe $debugExe '--register') }
Remove-Item $scratch -Recurse -Force
$passed = @($results | Where-Object Result -eq 'passed').Count
$lines = @(
    '# Install checks',
    '',
    "Run on $(Get-Date -Format 'yyyy-MM-dd HH:mm') by Run-InstallChecks.ps1: $passed of $($results.Count) passed. $(if ($devRegistered) { 'The development registration was removed for the run and put back afterward.' } else { 'There was no development registration to put back.' })",
    '',
    '| Area | Check | Result | Detail |',
    '| --- | --- | --- | --- |'
) + ($results | ForEach-Object { "| $($_.Area) | $($_.Check) | $($_.Result) | $($_.Detail -replace '\|', '/') |" }) + @(
    '',
    '## What install added, as the export after install shows it',
    ''
) + ($added | ForEach-Object { '- `' + $_ + '`' })
[System.IO.File]::WriteAllLines((Join-Path $PSScriptRoot 'install-result.md'), $lines, $utf8)
"$passed of $($results.Count) passed"
