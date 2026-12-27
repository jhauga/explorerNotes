# Runs only the parts of Notes.ps1 that its first full run could not show: R4, where that run found the hotkey dead
# after the first try, and deleting notes, where Windows asked before deleting and that run's script did not answer.
$Subset = @('r4', 'delete')
. (Join-Path $PSScriptRoot 'Notes.ps1')
