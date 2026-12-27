# Experiment E, fallback data point: a borderless, see-through WPF window holding a paper rectangle with a soft
# shadow, moved and tilted along a path for a few seconds while frame times are measured.
# This is the WPF fallback named in PLAN.md section 3. The WinUI 3 version needs the .NET SDK and runs later.
# Run with: powershell -STA -File Run-Wpf.ps1
# The window appears in the bottom-right corner of the primary monitor for about four seconds, then closes.

$ErrorActionPreference = 'Stop'
if ([System.Threading.Thread]::CurrentThread.ApartmentState -ne 'STA') { throw 'Run with powershell -STA' }
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms

$margin = 40; $paper = 280
$win = New-Object System.Windows.Window
$win.WindowStyle = 'None'
$win.AllowsTransparency = $true
$win.Background = [System.Windows.Media.Brushes]::Transparent
$win.ResizeMode = 'NoResize'
$win.ShowInTaskbar = $false
$win.Topmost = $true
$win.Width = $paper + 2 * $margin
$win.Height = $paper + 2 * $margin
$work = [System.Windows.SystemParameters]::WorkArea
$startLeft = $work.Right - $win.Width - 20
$startTop = $work.Bottom - $win.Height - 20
$win.Left = $startLeft; $win.Top = $startTop

$border = New-Object System.Windows.Controls.Border
$border.Width = $paper; $border.Height = $paper
$border.Background = New-Object System.Windows.Media.SolidColorBrush ([System.Windows.Media.Color]::FromRgb(0xFF, 0xF5, 0xB8))
$border.CornerRadius = New-Object System.Windows.CornerRadius 4
$border.RenderTransformOrigin = New-Object System.Windows.Point 0.5, 0.5
$shadow = New-Object System.Windows.Media.Effects.DropShadowEffect
$shadow.BlurRadius = 12; $shadow.ShadowDepth = 4; $shadow.Direction = 270; $shadow.Opacity = 0.18; $shadow.Color = [System.Windows.Media.Colors]::Black
$border.Effect = $shadow
$text = New-Object System.Windows.Controls.TextBlock
$text.Text = "Groceries:`n`nWPF data point"; $text.Margin = New-Object System.Windows.Thickness 16
$text.FontFamily = New-Object System.Windows.Media.FontFamily 'Segoe UI Variable'; $text.FontSize = 14
$border.Child = $text
$rotate = New-Object System.Windows.Media.RotateTransform 0
$scale = New-Object System.Windows.Media.ScaleTransform 1, 1
$group = New-Object System.Windows.Media.TransformGroup
$group.Children.Add($scale); $group.Children.Add($rotate)
$border.RenderTransform = $group
$win.Content = $border

$frames = New-Object System.Collections.Generic.List[double]
$clock = [System.Diagnostics.Stopwatch]::new()
$last = 0.0
$durationMs = 4000
$handler = [System.EventHandler]{
    $t = $clock.Elapsed.TotalMilliseconds
    if ($last -gt 0) { $frames.Add($t - $last) }
    $script:last = $t
    if ($t -gt $durationMs) { $win.Close(); return }
    $phase = $t / 1000.0
    # Lift for the first 150 ms, settle during the last 200 ms, drift along a circle in between and tilt with the motion.
    $lift = [Math]::Min(1.0, $t / 150.0)
    if ($t -gt $durationMs - 200) { $lift = [Math]::Max(0.0, ($durationMs - $t) / 200.0) }
    $scale.ScaleX = 1 + 0.03 * $lift; $scale.ScaleY = $scale.ScaleX
    $shadow.ShadowDepth = 4 + 8 * $lift; $shadow.BlurRadius = 12 + 16 * $lift; $shadow.Opacity = 0.18 + 0.10 * $lift
    $win.Left = $startLeft - 120 + 120 * [Math]::Cos($phase * 2)
    $win.Top = $startTop - 60 + 60 * [Math]::Sin($phase * 2)
    $rotate.Angle = 3 * [Math]::Sin($phase * 2 + 1.57) * $lift
}
[System.Windows.Media.CompositionTarget]::add_Rendering($handler)
$win.add_Loaded({ $clock.Start() })
$win.ShowDialog() | Out-Null
[System.Windows.Media.CompositionTarget]::remove_Rendering($handler)

$sorted = $frames | Sort-Object
$avg = ($frames | Measure-Object -Average).Average
$p95 = $sorted[[int][Math]::Floor($sorted.Count * 0.95)]
$max = $sorted[-1]
$over33 = @($frames | Where-Object { $_ -gt 33.4 }).Count
$refresh = [System.Windows.Forms.Screen]::PrimaryScreen
$lines = @(
    '# Experiment E, WPF data point',
    '',
    "Run on $(Get-Date -Format 'yyyy-MM-dd HH:mm'). Borderless WPF window with AllowsTransparency, 280 by 280 paper, 40 pixel transparent margin, drop shadow effect, scale, rotate and window movement every frame for $durationMs ms.",
    '',
    "- Frames rendered: $($frames.Count)",
    "- Average frame time: $([Math]::Round($avg, 2)) ms ($([Math]::Round(1000 / $avg, 1)) frames per second)",
    "- 95th percentile frame time: $([Math]::Round($p95, 2)) ms",
    "- Worst frame time: $([Math]::Round($max, 2)) ms",
    "- Frames longer than two 60 Hz intervals (33.4 ms): $over33",
    "- Primary screen: $($refresh.Bounds.Width) by $($refresh.Bounds.Height) pixels before scaling",
    '',
    'WPF reports its rendering tick through CompositionTarget.Rendering, which fires once per frame it draws. A transparent WPF window is drawn as a layered window, so every frame is composed on the CPU and copied to the desktop. These numbers are the cost of that path on this machine.'
)
[System.IO.File]::WriteAllLines((Join-Path $PSScriptRoot 'result-wpf.md'), $lines, (New-Object System.Text.UTF8Encoding $false))
$lines
