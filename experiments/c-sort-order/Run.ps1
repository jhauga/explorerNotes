# Experiment C: where does a name starting with # sort in a real Explorer window?
# Creates scratch files, opens an Explorer window on them sorted by name ascending,
# reads the order back from the view itself, compares it with StrCmpLogicalW, then closes the window.
# Scratch folder: %LOCALAPPDATA%\Temp\ExplorerNoteExperiments\sort (listed in PLAN.md section 6).

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\shared\ExplorerInterop.ps1')

$scratch = Join-Path $env:LOCALAPPDATA 'Temp\ExplorerNoteExperiments\sort'
New-Item -ItemType Directory -Force $scratch | Out-Null
Get-ChildItem $scratch -Force | Remove-Item -Recurse -Force

$fileNames = @('#hash note.txt', '!bang.txt', '_underscore.txt', '.dot.txt', '(paren.txt', '[bracket.txt', '@at.txt', '1digit.txt', '9digit.txt', '10digit.txt', 'Upper.txt', 'lower.txt', 'apple.txt', 'Zebra.txt', '#2 second hash.txt', '# spaced hash.txt')
$folderNames = @('Alpha folder', '#hash folder')
foreach ($n in $fileNames) { New-Item -ItemType File -Path (Join-Path $scratch $n) | Out-Null }
foreach ($n in $folderNames) { New-Item -ItemType Directory -Path (Join-Path $scratch $n) | Out-Null }

$logical = Sort-Logical $fileNames

$view = Open-ExplorerOn $scratch
# Sort by name, ascending. The view applies it immediately.
$view.Window.Document.SortColumns = 'prop:System.ItemNameDisplay;'
Start-Sleep -Milliseconds 1500
$sortColumns = $view.Window.Document.SortColumns
$explorerOrder = @(Get-ViewItemsInOrder $view | ForEach-Object { $_.FileName })
$view.Window.Quit()

$explorerFiles = @($explorerOrder | Where-Object { $folderNames -notcontains $_ })
$match = ($explorerFiles -join '|') -eq (@($logical) -join '|')

$lines = @()
$lines += '# Experiment C result'
$lines += ''
$lines += "Run on $(Get-Date -Format 'yyyy-MM-dd HH:mm'). Windows build $([System.Environment]::OSVersion.Version.Build)."
$lines += ''
$lines += "Explorer sort columns reported by the view: ``$sortColumns``"
$lines += ''
$lines += '## Order shown by the Explorer window, name ascending'
$lines += ''
$i = 0
foreach ($n in $explorerOrder) { $i++; $kind = if ($folderNames -contains $n) { 'folder' } else { 'file' }; $lines += "$i. ``$n`` ($kind)" }
$lines += ''
$lines += '## Order from StrCmpLogicalW, files only'
$lines += ''
$i = 0
foreach ($n in $logical) { $i++; $lines += "$i. ``$n``" }
$lines += ''
$lines += "StrCmpLogicalW matches the Explorer window for the files: **$match**"
$lines += ''
$hashPos = [array]::IndexOf($explorerFiles, '#hash note.txt') + 1
$bangPos = [array]::IndexOf($explorerFiles, '!bang.txt') + 1
$lines += "Among the files, ``!bang.txt`` is at position $bangPos and ``#hash note.txt`` is at position $hashPos."
$lines += "StrCmpLogicalW('#', '!') returns $(Compare-Logical '#' '!') (negative means # first, positive means ! first)."
$lines += "StrCmpLogicalW('#', '_') returns $(Compare-Logical '#' '_')."
$lines += "StrCmpLogicalW('#', '1') returns $(Compare-Logical '#' '1')."
$lines += "StrCmpLogicalW('#', 'a') returns $(Compare-Logical '#' 'a')."
$lines += "StrCmpLogicalW('#', '.') returns $(Compare-Logical '#' '.')."

$out = Join-Path $PSScriptRoot 'result.md'
[System.IO.File]::WriteAllLines($out, $lines, (New-Object System.Text.UTF8Encoding $false))
Get-Content $out
