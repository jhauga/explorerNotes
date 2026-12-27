# Runs R5 case 2 of Hotkey.ps1 again after the Sandbox's start-up console has come and gone, so the hotkey is alive
# when the three folders are tried.
$Subset = @('r5c2')
$Settle = $true
. (Join-Path $PSScriptRoot 'Hotkey.ps1')
