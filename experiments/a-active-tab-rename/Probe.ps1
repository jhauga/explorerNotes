# Experiment A, probe: which signal tells the active tab apart? Opens one scratch window with two tabs,
# switches between them through UI Automation, reads window state, and closes it. No keystrokes are sent.
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\shared\ExplorerInterop.ps1')
$Nat = [ExplorerNoteExperiments.Native]
$root = Join-Path $env:LOCALAPPDATA 'Temp\ExplorerNoteExperiments'
$previousForeground = $Nat::GetForegroundWindow()
Close-ExplorerViewsUnder $root; Start-Sleep -Milliseconds 500

$w = Open-ExplorerOn (Join-Path $root 'rename-a')
Start-Sleep -Milliseconds 1500
$before = @(Get-ExplorerViews | Where-Object { $_.Hwnd -eq $w.Hwnd } | ForEach-Object { $_.TabHwnd })
Add-ExplorerTab $w.Hwnd
$deadline = (Get-Date).AddSeconds(8); $newTab = $null
while (-not $newTab -and (Get-Date) -lt $deadline) { Start-Sleep -Milliseconds 300; $newTab = Get-ExplorerViews | Where-Object { $_.Hwnd -eq $w.Hwnd -and $before -notcontains $_.TabHwnd } | Select-Object -First 1 }
"New tab appeared: $($newTab -ne $null), path before navigation: '$($newTab.Path)' url '$($newTab.LocationUrl)'"
$newTab.Window.Navigate2((Join-Path $root 'rename-b'))
Start-Sleep -Milliseconds 1500
"Tab items (UIA): " + ((Get-ExplorerTabItems $w.Hwnd | ForEach-Object { "$($_.Name) selected=$($_.Selected)" }) -join ' | ')

function Probe([string]$label) {
    "--- $label"
    "  foreground=$($Nat::GetForegroundWindow())  $($Nat::FocusInfo($w.Hwnd))"
    foreach ($v in Get-ExplorerViews | Where-Object { $_.Hwnd -eq $w.Hwnd }) {
        $viewHwnd = $Nat::ShellViewWindow($v.Window)
        "  tab: $($Nat::Describe($v.TabHwnd)) path=$(Split-Path $v.Path -Leaf) browserVisible=$($v.Window.Visible)"
        "       view: $($Nat::Describe($viewHwnd))"
    }
    "  tab windows in Z order under the top-level: " + (($Nat::ChildrenInZOrder($w.Hwnd) | Where-Object { $Nat::ClassName($_) -eq 'ShellTabWindowClass' }) -join ', ')
}
Probe 'after adding the second tab (window not necessarily in front)'
Select-ExplorerTab $w.Hwnd 'rename-a'; Start-Sleep -Milliseconds 1000
Probe 'after selecting tab rename-a through UI Automation'
Select-ExplorerTab $w.Hwnd 'rename-b'; Start-Sleep -Milliseconds 1000
Probe 'after selecting tab rename-b through UI Automation'
"Bringing the window to the front briefly, then restoring the previous foreground window."
$Nat::BringToFront($w.Hwnd) | Out-Null; Start-Sleep -Milliseconds 700
Probe 'window in front, tab rename-b'
$Nat::SetForegroundWindow($previousForeground) | Out-Null
Start-Sleep -Milliseconds 500
Probe 'previous window restored to the front'
Close-ExplorerViewsUnder $root
