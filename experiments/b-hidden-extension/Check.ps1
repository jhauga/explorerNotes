# Experiment B, part 2: what does Explorer show for a .xnote file registered by Register.ps1?
# Scratch folder: %LOCALAPPDATA%\Temp\ExplorerNoteExperiments\rename-a (listed in PLAN.md section 6).

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\shared\ExplorerInterop.ps1')
Add-Type -AssemblyName System.Drawing
$N = [ExplorerNoteExperiments.Native]

$scratch = Join-Path $env:LOCALAPPDATA 'Temp\ExplorerNoteExperiments\rename-a'
New-Item -ItemType Directory -Force $scratch | Out-Null
Get-ChildItem $scratch -Force | Remove-Item -Recurse -Force
$note = Join-Path $scratch '#Test note.xnote'
[System.IO.File]::WriteAllText($note, "Body of the test note.`r`n", (New-Object System.Text.UTF8Encoding $false))
$txt = Join-Path $scratch 'Plain text.txt'
[System.IO.File]::WriteAllText($txt, "A plain text file for comparison.`r`n", (New-Object System.Text.UTF8Encoding $false))
$log = Join-Path $PSScriptRoot 'stub-log.txt'
if (Test-Path $log) { Remove-Item $log }

$r = [ordered]@{}
$r.HideFileExt = (Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced').HideFileExt
$r.ShellDisplayName = $N::DisplayNameAsExplorerShows($note)
$r.ShellDisplayNameTxt = $N::DisplayNameAsExplorerShows($txt)
$r.Assoc = Get-AssocInfo '.xnote'

# Icons: compare the icon the shell hands out for the note with the one for the text file, and save both.
foreach ($large in $true, $false) {
    $label = if ($large) { 'large' } else { 'small' }
    $h = $N::IconHandle($note, $large)
    $icon = [System.Drawing.Icon]::FromHandle($h)
    $bmp = $icon.ToBitmap()
    $bmp.Save((Join-Path $PSScriptRoot "icon-$label.png"), [System.Drawing.Imaging.ImageFormat]::Png)
    $center = $bmp.GetPixel([int]($bmp.Width / 2), [int]($bmp.Height / 2))
    $r["Icon_$label"] = "$($bmp.Width)x$($bmp.Height), center pixel R=$($center.R) G=$($center.G) B=$($center.B) A=$($center.A)"
    $bmp.Dispose(); $N::DestroyIcon($h) | Out-Null
}
$r.IconIndexNote = $N::IconIndex($note)
$r.IconIndexTxt = $N::IconIndex($txt)

# The real Explorer view.
$view = Open-ExplorerOn $scratch
Start-Sleep -Milliseconds 800
$doc = $view.Window.Document
$doc.CurrentViewMode = 4   # details
Start-Sleep -Milliseconds 800
$items = Get-ViewItemsInOrder $view
$r.ViewItems = ($items | ForEach-Object { "display='$($_.Display)' file='$($_.FileName)'" }) -join '; '
$folder = $doc.Folder
$fi = $folder.ParseName('#Test note.xnote')
$cols = @{}
for ($i = 0; $i -lt 6; $i++) { $cols[$folder.GetDetailsOf($null, $i)] = $folder.GetDetailsOf($fi, $i) }
$r.DetailsColumns = ($cols.GetEnumerator() | Where-Object { $_.Key } | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join '; '

$N::BringToFront($view.Hwnd) | Out-Null
Start-Sleep -Milliseconds 700
Save-WindowScreenshot $view.Hwnd (Join-Path $PSScriptRoot 'explorer-details.png')
$doc.CurrentViewMode = 1   # large icons
Start-Sleep -Milliseconds 900
Save-WindowScreenshot $view.Hwnd (Join-Path $PSScriptRoot 'explorer-large-icons.png')

# Double-click equivalent: the item's default verb.
$fi.InvokeVerb()
Start-Sleep -Seconds 2
$r.StubLogAfterInvokeVerb = if (Test-Path $log) { (Get-Content $log) -join ' / ' } else { '<no log written>' }

# Rename through the shell object, which is the same path Explorer's rename uses for the name text.
$fi.Name = 'Renamed by shell'
Start-Sleep -Milliseconds 800
$r.FilesAfterShellRename = (Get-ChildItem $scratch -Force | ForEach-Object { $_.Name }) -join '; '

$view.Window.Quit()

# What did Windows add on its own?
& (Join-Path $PSScriptRoot '..\shared\Snapshot-Registry.ps1') -OutFile (Join-Path $PSScriptRoot 'registry-after-use.txt') | Out-Null
$before = Get-Content (Join-Path $PSScriptRoot 'registry-before.txt')
$after = Get-Content (Join-Path $PSScriptRoot 'registry-after-use.txt')
$r.AddedByWindows = (Compare-Object $before $after | Where-Object { $_.SideIndicator -eq '=>' -and $_.InputObject -notlike '*Software\Classes\.xnote*' -and $_.InputObject -notlike '*ExplorerNote.Experiment*' } | ForEach-Object { $_.InputObject }) -join "`n"

$lines = @('# Experiment B result', '', "Run on $(Get-Date -Format 'yyyy-MM-dd HH:mm'). Not elevated: $(-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator))", '')
foreach ($k in $r.Keys) {
    $v = $r[$k]
    if ($v -is [pscustomobject]) { $lines += "- **$k**:"; foreach ($p in $v.PSObject.Properties) { $lines += "  - $($p.Name): ``$($p.Value)``" } }
    elseif ("$v" -like "*`n*") { $lines += "- **$k**:"; "$v".Split("`n") | ForEach-Object { $lines += "  - ``$_``" } }
    else { $lines += "- **$k**: ``$v``" }
}
$out = Join-Path $PSScriptRoot 'result.md'
[System.IO.File]::WriteAllLines($out, $lines, (New-Object System.Text.UTF8Encoding $false))
Get-Content $out
