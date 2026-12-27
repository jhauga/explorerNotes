# Removes everything the Phase 1 experiments created outside this repository, then verifies.
# The list matches PLAN.md section 6, Experiment entries.

$ErrorActionPreference = 'Continue'
. (Join-Path $PSScriptRoot 'ExplorerInterop.ps1')

$root = Join-Path $env:LOCALAPPDATA 'Temp\ExplorerNoteExperiments'
Close-ExplorerViewsUnder $root
Start-Sleep -Milliseconds 800

$keys = @(
    'HKCU:\Software\Classes\.xnote',
    'HKCU:\Software\Classes\ExplorerNote.Experiment',
    'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\.xnote',
    'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\RecentDocs\.xnote'
)
foreach ($k in $keys) {
    if (Test-Path $k) { Remove-Item -Path $k -Recurse -Force; "removed key   $k" } else { "absent        $k" }
}

$mui = 'HKCU:\Software\Classes\Local Settings\Software\Microsoft\Windows\Shell\MuiCache'
if (Test-Path $mui) {
    $item = Get-Item $mui
    foreach ($name in $item.GetValueNames()) {
        if ($name -like '*b-hidden-extension\stub.cmd*') { Remove-ItemProperty -Path $mui -Name $name; "removed value MuiCache :: $name" }
    }
}

$toasts = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ApplicationAssociationToasts'
if (Test-Path $toasts) {
    $item = Get-Item $toasts
    foreach ($name in $item.GetValueNames()) {
        if ($name -like '*.xnote' -or $name -like 'ExplorerNote.Experiment*') { Remove-ItemProperty -Path $toasts -Name $name; "removed value ApplicationAssociationToasts :: $name" }
    }
}

if (Test-Path $root) {
    & icacls (Join-Path $root 'readonly') /remove:d $env:USERNAME 2>$null | Out-Null
    Remove-Item -Path $root -Recurse -Force
    "removed folder $root"
} else { "absent        $root" }

[ExplorerNoteExperiments.Native]::SHChangeNotify(0x08000000, 0, [IntPtr]::Zero, [IntPtr]::Zero)

''
'Verification:'
foreach ($k in $keys) { "  $k exists: $(Test-Path $k)" }
"  $root exists: $(Test-Path $root)"
$left = @()
if (Test-Path $mui) { $left += (Get-Item $mui).GetValueNames() | Where-Object { $_ -like '*b-hidden-extension\stub.cmd*' } }
"  MuiCache values naming stub.cmd: $($left.Count)"
"  Association for .xnote now: $([ExplorerNoteExperiments.Native]::AssocString('.xnote', [ExplorerNoteExperiments.Native]::ASSOCSTR_PROGID, $null))"
