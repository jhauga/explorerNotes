# What a check needs to leave an installed copy of the app as it found it. Dot-source it, then call
# Save-InstalledCopy before the check stops or starts any copy of the app, and Restore-InstalledCopy when it ends,
# also after an error. Only one copy runs per user, so an installed copy that is running is asked to quit with its
# own --quit, which saves an open note first. At the end the note file type is pointed at it again with its own
# --register if it pointed there before, and it is started again with --background if it was running.

$InstalledCopyExe = Join-Path $env:LOCALAPPDATA 'Programs\ExplorerNote\ExplorerNote.exe'
$InstalledCopyCommandKey = 'HKCU:\Software\Classes\ExplorerNote.Note\shell\open\command'

function Get-InstalledCopyProcess { @(Get-Process ExplorerNote -ErrorAction SilentlyContinue | Where-Object { $_.Path -ieq $InstalledCopyExe }) }

# Returns what to put back. Quit is false when the installed copy was asked to quit and did not, for example because
# a note it has open cannot be saved; the check must then stop without touching it.
function Save-InstalledCopy {
    $state = [pscustomobject]@{
        Running = (Get-InstalledCopyProcess).Count -gt 0
        TypeWasInstalled = (Get-ItemProperty $InstalledCopyCommandKey -ErrorAction SilentlyContinue).'(default)' -eq "`"$InstalledCopyExe`" `"%1`""
        Quit = $true
    }
    if ($state.Running) {
        $quit = Start-Process $InstalledCopyExe -ArgumentList '--quit' -PassThru
        [void]$quit.WaitForExit(15000)
        $deadline = (Get-Date).AddSeconds(8)
        while ((Get-Date) -lt $deadline -and (Get-InstalledCopyProcess).Count -gt 0) { Start-Sleep -Milliseconds 200 }
        $state.Quit = (Get-InstalledCopyProcess).Count -eq 0
    }
    $state
}

function Restore-InstalledCopy($state) {
    if ($null -eq $state -or -not (Test-Path $InstalledCopyExe)) { return }
    if ($state.TypeWasInstalled) {
        $register = Start-Process $InstalledCopyExe -ArgumentList '--register' -PassThru
        [void]$register.WaitForExit(15000)
    }
    if ($state.Running -and (Get-InstalledCopyProcess).Count -eq 0) {
        # No other copy may hold the one-copy lock when the installed copy starts again.
        foreach ($other in @(Get-Process ExplorerNote -ErrorAction SilentlyContinue)) { [void]$other.WaitForExit(5000) }
        Start-Process $InstalledCopyExe -ArgumentList '--background'
    }
}
