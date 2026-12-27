# Draws note.ico, the icon of the note file type, the tray icon, the program and its note windows: a pale yellow sticky
# note with a folded corner and two lines of writing, in the paper and ink colors of the note window. Each size is drawn
# on its own so the small ones stay sharp, and stored as a PNG inside the icon file, which Windows reads from Windows
# Vista on. The sizes cover Microsoft's table for Windows 11: 16, 20 and 24 for title bars and the notification area,
# and 24, 30 and 36 for the taskbar, at 100, 125 and 150 percent scaling.
# Run with: powershell -NoProfile -ExecutionPolicy Bypass -File Make-Icon.ps1

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$paper = [System.Drawing.Color]::FromArgb(255, 0xFF, 0xF5, 0xB8)
$edge = [System.Drawing.Color]::FromArgb(255, 0xC9, 0xA9, 0x3A)
$fold = [System.Drawing.Color]::FromArgb(255, 0xF2, 0xDC, 0x7E)
$ink = [System.Drawing.Color]::FromArgb(200, 0x1F, 0x23, 0x28)
$sizes = 16, 20, 24, 30, 32, 36, 40, 48, 64, 256

function New-Frame([int]$size) {
    $bitmap = New-Object System.Drawing.Bitmap $size, $size, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bitmap)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $g.Clear([System.Drawing.Color]::Transparent)

    $margin = [math]::Max(1, [math]::Round($size / 16))
    $side = $size - 2 * $margin
    $corner = [math]::Round($side * 0.28)
    $left = $margin; $top = $margin; $right = $margin + $side; $bottom = $margin + $side

    # The paper, with its bottom-right corner folded under.
    $outline = New-Object System.Drawing.Drawing2D.GraphicsPath
    $outline.AddLines([System.Drawing.PointF[]]@(
        (New-Object System.Drawing.PointF $left, $top),
        (New-Object System.Drawing.PointF $right, $top),
        (New-Object System.Drawing.PointF $right, ($bottom - $corner)),
        (New-Object System.Drawing.PointF ($right - $corner), $bottom),
        (New-Object System.Drawing.PointF $left, $bottom)))
    $outline.CloseFigure()
    $g.FillPath((New-Object System.Drawing.SolidBrush $paper), $outline)
    $pen = New-Object System.Drawing.Pen $edge, ([math]::Max(1, $size / 48))
    $g.DrawPath($pen, $outline)

    $flap = New-Object System.Drawing.Drawing2D.GraphicsPath
    $flap.AddLines([System.Drawing.PointF[]]@(
        (New-Object System.Drawing.PointF $right, ($bottom - $corner)),
        (New-Object System.Drawing.PointF ($right - $corner), ($bottom - $corner)),
        (New-Object System.Drawing.PointF ($right - $corner), $bottom)))
    $flap.CloseFigure()
    $g.FillPath((New-Object System.Drawing.SolidBrush $fold), $flap)
    $g.DrawPath($pen, $flap)

    # Two lines of writing: a short bold title and a longer line of text.
    $inkPen = New-Object System.Drawing.Pen $ink, ([math]::Max(1, [math]::Round($size / 12)))
    $inkPen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
    $inkPen.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
    $inset = $left + [math]::Round($side * 0.2)
    $g.DrawLine($inkPen, $inset, ($top + $side * 0.3), ($left + $side * 0.55), ($top + $side * 0.3))
    $thin = New-Object System.Drawing.Pen $ink, ([math]::Max(1, [math]::Round($size / 20)))
    $thin.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
    $thin.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
    $g.DrawLine($thin, $inset, ($top + $side * 0.55), ($right - $side * 0.2), ($top + $side * 0.55))

    $g.Dispose()
    $stream = New-Object System.IO.MemoryStream
    $bitmap.Save($stream, [System.Drawing.Imaging.ImageFormat]::Png)
    $bitmap.Dispose()
    , $stream.ToArray()
}

$frames = foreach ($size in $sizes) { , (New-Frame $size) }
$output = New-Object System.IO.MemoryStream
$writer = New-Object System.IO.BinaryWriter $output
$writer.Write([uint16]0); $writer.Write([uint16]1); $writer.Write([uint16]$sizes.Count)
$offset = 6 + 16 * $sizes.Count
for ($i = 0; $i -lt $sizes.Count; $i++) {
    $size = $sizes[$i]
    $writer.Write([byte]($size % 256)); $writer.Write([byte]($size % 256))
    $writer.Write([byte]0); $writer.Write([byte]0)
    $writer.Write([uint16]1); $writer.Write([uint16]32)
    $writer.Write([uint32]$frames[$i].Length); $writer.Write([uint32]$offset)
    $offset += $frames[$i].Length
}
foreach ($frame in $frames) { $writer.Write($frame) }
$writer.Flush()
[System.IO.File]::WriteAllBytes((Join-Path $PSScriptRoot 'note.ico'), $output.ToArray())
"note.ico: $($sizes -join ', ') pixels, $($output.Length) bytes"
