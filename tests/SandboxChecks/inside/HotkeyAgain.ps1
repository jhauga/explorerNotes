# Runs only the parts of Hotkey.ps1 that its first full run could not show: R5 case 2 with a title typed each time,
# where that run found the hotkey dead before the first press, and the route through the Open with window, which that
# run's script did not close.
$Subset = @('r5c2', 'the Open with window closing')
. (Join-Path $PSScriptRoot 'Hotkey.ps1')
