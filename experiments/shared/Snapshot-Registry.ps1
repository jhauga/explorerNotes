# Writes a text snapshot of every registry place the experiments may touch, so before and after can be compared.
# Usage: Snapshot-Registry.ps1 -OutFile path
param([Parameter(Mandatory)][string]$OutFile)

$lines = @()
$places = @(
    'HKCU:\Software\Classes\.xnote',
    'HKCU:\Software\Classes\ExplorerNote.Experiment',
    'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\.xnote',
    'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\RecentDocs\.xnote',
    'HKCU:\Software\Microsoft\Windows\CurrentVersion\ApplicationAssociationToasts'
)
foreach ($p in $places) {
    if (-not (Test-Path $p)) { $lines += "ABSENT  $p"; continue }
    foreach ($k in @(Get-Item $p) + @(Get-ChildItem -Recurse $p)) {
        $lines += "KEY     $($k.Name)"
        $props = Get-ItemProperty -Path $k.PSPath
        foreach ($name in $k.GetValueNames()) {
            $shown = if ($name -eq '') { '(default)' } else { $name }
            if ($p -like '*ApplicationAssociationToasts' -and $name -notlike '*xnote*' -and $name -notlike '*ExplorerNote*') { continue }
            $lines += "VALUE   $($k.Name) :: $shown = $($k.GetValue($name))"
        }
    }
}
$mui = 'HKCU:\Software\Classes\Local Settings\Software\Microsoft\Windows\Shell\MuiCache'
if (Test-Path $mui) {
    $k = Get-Item $mui
    foreach ($name in $k.GetValueNames()) {
        if ($name -like '*stub.cmd*' -or $name -like '*ExplorerNote*') { $lines += "VALUE   MuiCache :: $name = $($k.GetValue($name))" }
    }
}
[System.IO.File]::WriteAllLines($OutFile, $lines, (New-Object System.Text.UTF8Encoding $false))
$lines
