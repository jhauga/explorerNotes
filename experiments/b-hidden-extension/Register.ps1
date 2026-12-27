# Experiment B, part 1: register .xnote per user with a hidden extension, a placeholder icon and a stub opener.
# Writes only under HKEY_CURRENT_USER. Every key is listed in PLAN.md section 6, Experiment entries.
# Remove-Registration.ps1 in experiments\shared undoes all of it.

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\shared\ExplorerInterop.ps1')

$here = $PSScriptRoot
$ico = Join-Path $here 'placeholder.ico'
$stub = Join-Path $here 'stub.cmd'
$log = Join-Path $here 'stub-log.txt'

# A multi-size icon: a yellow square with a folded corner, as PNG frames inside an ICO container.
Add-Type -AssemblyName System.Drawing
$frames = @()
foreach ($size in 16, 32, 48, 256) {
    $bmp = New-Object System.Drawing.Bitmap $size, $size
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = 'AntiAlias'
    $g.Clear([System.Drawing.Color]::Transparent)
    $m = [Math]::Max(1, [int]($size / 16))
    $fold = [int]($size / 4)
    $paper = [System.Drawing.Color]::FromArgb(255, 255, 245, 184)
    $shade = [System.Drawing.Color]::FromArgb(255, 230, 210, 120)
    $pts = @(
        (New-Object System.Drawing.Point $m, $m),
        (New-Object System.Drawing.Point ($size - $m - $fold), $m),
        (New-Object System.Drawing.Point ($size - $m), ($m + $fold)),
        (New-Object System.Drawing.Point ($size - $m), ($size - $m)),
        (New-Object System.Drawing.Point $m, ($size - $m))
    )
    $g.FillPolygon((New-Object System.Drawing.SolidBrush $paper), [System.Drawing.Point[]]$pts)
    $foldPts = @(
        (New-Object System.Drawing.Point ($size - $m - $fold), $m),
        (New-Object System.Drawing.Point ($size - $m - $fold), ($m + $fold)),
        (New-Object System.Drawing.Point ($size - $m), ($m + $fold))
    )
    $g.FillPolygon((New-Object System.Drawing.SolidBrush $shade), [System.Drawing.Point[]]$foldPts)
    $g.Dispose()
    $ms = New-Object System.IO.MemoryStream
    $bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
    $frames += , @{ Size = $size; Bytes = $ms.ToArray() }
    $bmp.Dispose()
}
$out = New-Object System.IO.MemoryStream
$bw = New-Object System.IO.BinaryWriter $out
$bw.Write([uint16]0); $bw.Write([uint16]1); $bw.Write([uint16]$frames.Count)
$offset = 6 + 16 * $frames.Count
foreach ($f in $frames) {
    $dim = if ($f.Size -ge 256) { 0 } else { $f.Size }
    $bw.Write([byte]$dim); $bw.Write([byte]$dim); $bw.Write([byte]0); $bw.Write([byte]0)
    $bw.Write([uint16]1); $bw.Write([uint16]32)
    $bw.Write([uint32]$f.Bytes.Length); $bw.Write([uint32]$offset)
    $offset += $f.Bytes.Length
}
foreach ($f in $frames) { $bw.Write($f.Bytes) }
$bw.Flush()
[System.IO.File]::WriteAllBytes($ico, $out.ToArray())

# The stub opener appends what it was started with to a log file.
@"
@echo off
echo %date% %time% args=%* >> "%~dp0stub-log.txt"
"@ | Set-Content -Path $stub -Encoding ASCII
if (Test-Path $log) { Remove-Item $log }

$ext = 'HKCU:\Software\Classes\.xnote'
$progId = 'HKCU:\Software\Classes\ExplorerNote.Experiment'

New-Item -Path $ext -Force | Out-Null
Set-ItemProperty -Path $ext -Name '(default)' -Value 'ExplorerNote.Experiment'
Set-ItemProperty -Path $ext -Name 'PerceivedType' -Value 'text'
Set-ItemProperty -Path $ext -Name 'Content Type' -Value 'text/plain'
New-Item -Path "$ext\ShellNew" -Force | Out-Null
Set-ItemProperty -Path "$ext\ShellNew" -Name 'NullFile' -Value ''

New-Item -Path $progId -Force | Out-Null
Set-ItemProperty -Path $progId -Name '(default)' -Value 'Explorer Note (experiment)'
Set-ItemProperty -Path $progId -Name 'NeverShowExt' -Value ''
Set-ItemProperty -Path $progId -Name 'FriendlyTypeName' -Value 'Explorer Note (experiment)'
New-Item -Path "$progId\DefaultIcon" -Force | Out-Null
Set-ItemProperty -Path "$progId\DefaultIcon" -Name '(default)' -Value "$ico,0"
New-Item -Path "$progId\shell\open\command" -Force | Out-Null
Set-ItemProperty -Path "$progId\shell\open\command" -Name '(default)' -Value "`"$stub`" `"%1`""

# Tell the shell that associations changed, so icons refresh without restarting Explorer.
[ExplorerNoteExperiments.Native]::SHChangeNotify(0x08000000, 0, [IntPtr]::Zero, [IntPtr]::Zero)

"Registered. Keys written:"
Get-ChildItem -Recurse $ext, $progId | ForEach-Object { $_.Name }
$ext; $progId
