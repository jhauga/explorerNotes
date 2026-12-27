# Runs R4 of Notes.ps1 again after the Sandbox's start-up console has come and gone, so each try times File Explorer's
# rename and the app's.
$Subset = @('r4')
$Settle = $true
. (Join-Path $PSScriptRoot 'Notes.ps1')
