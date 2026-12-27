# The probe: what Windows Sandbox can do for the checks, run before relying on it. In each of three states of the
# Sandbox's window on the host (in front, minimized, and restored behind another window), it:
# - registers a hotkey from this script, sends the keys with SendInput, and counts how often the hotkey fired;
# - opens File Explorer on a scratch folder, presses F2 on a file, types a name and Enter, and reads the name back;
# - presses Ctrl+Shift+Alt+N with the published app running and File Explorer in front, and looks for the new note
#   and its rename box.
# Then it reads the app's log for its start line. Every key goes only to a window this script opened.

$app = $null
try {
    $app = Start-App '--background'
    $started = Wait-Until { (Test-Path $AppLog) -and ((Get-Content $AppLog) -match ' start: Explorer Note ') } 15000
    $startLine = if (Test-Path $AppLog) { (Get-Content $AppLog | Where-Object { $_ -match ' start: ' } | Select-Object -First 1) } else { 'no log file' }
    Add-Result 'App' 'The release build writes a start line with its version' $started ($startLine -replace '^\S+ \S+\s+\d+\s+', '')

    foreach ($state in 'front', 'minimized', 'behind') {
        $answer = Request-Host $state
        $hostSays = if ($answer) { "host: $($answer.Detail)" } else { 'host: no answer' }
        Add-Result $state 'The host put the Sandbox window in this state' $(if ($answer) { [bool]$answer.Done } else { $false }) $hostSays
        Start-Sleep -Milliseconds 800

        # A hotkey registered from this script, pressed with SendInput: Ctrl+Shift+Alt+F9.
        $probe = New-Object HotkeyProbe
        $probe.Start(0x0002 -bor 0x0004 -bor 0x0001 -bor 0x4000, 0x78)
        $sent = @()
        foreach ($i in 1..3) { $sent += $N::Chord($NoteChord, [uint16]0x78); Start-Sleep -Milliseconds 300 }
        [void](Wait-Until { $probe.Count -ge 3 } 2000)
        $probe.Stop()
        Add-Result $state 'A hotkey registered from a script fires on keys sent with SendInput' ($probe.Registered -and $probe.Count -eq 3) "registered: $($probe.Registered) (error $($probe.Error)); events taken by SendInput: $($sent -join ', '); fired $($probe.Count) of 3; active window: $(Get-WindowInfo $N::GetForegroundWindow())"

        # Typing a name into File Explorer's rename box.
        $folder = Join-Path $Scratch "type-$state"
        New-Item -ItemType Directory -Force $folder | Out-Null
        [System.IO.File]::WriteAllText((Join-Path $folder 'a.txt'), 'probe', $utf8)
        $view = $null
        try {
            $view = Open-Explorer $folder
            $front = $N::GetForegroundWindow() -eq $view.Hwnd
            $item = $view.Window.Document.Folder.ParseName('a.txt')
            $view.Window.Document.SelectItem($item, 1 -bor 4 -bor 8 -bor 16)
            Start-Sleep -Milliseconds 400
            [void](Send-ToWindow $view.Hwnd { $N::Chord([uint16[]]@(), $VkF2) })
            $box = [IntPtr]::Zero
            [void](Wait-Until { $script:box = $N::RenameBox($view.Hwnd); $script:box -ne [IntPtr]::Zero } 3000)
            if ($box -ne [IntPtr]::Zero) {
                [void](Send-ToWindow $view.Hwnd { $N::Text('probe name') })
                Start-Sleep -Milliseconds 300
                [void](Send-ToWindow $view.Hwnd { $N::Chord([uint16[]]@(), $VkEnter) })
            }
            $renamed = Wait-Until { Test-Path (Join-Path $folder 'probe name.txt') } 4000
            $names = (Get-ChildItem $folder -Force | ForEach-Object Name) -join ', '
            Add-Result $state 'Keys typed into File Explorer''s rename box rename the file' $renamed "File Explorer in front: $front; rename box opened: $($box -ne [IntPtr]::Zero); files: $names"
        }
        catch {
            Add-Result $state 'Keys typed into File Explorer''s rename box rename the file' $false $_.Exception.Message
        }
        finally {
            if ($view) { Close-Explorer $view }
        }

        # The app's hotkey, pressed for real, with File Explorer in front.
        $folder = Join-Path $Scratch "note-$state"
        New-Item -ItemType Directory -Force $folder | Out-Null
        $view = $null
        try {
            $view = Open-Explorer $folder
            Start-Sleep -Milliseconds 500
            $mark = @(Get-Content $AppLog).Count
            $sentKeys = Send-ToWindow $view.Hwnd { $N::Chord($NoteChord, $VkN) }
            $made = Wait-Until { Test-Path (Join-Path $folder '#New Note.xnote') } 4000
            $box = [IntPtr]::Zero
            [void](Wait-Until { $script:box = $N::RenameBox($view.Hwnd); $script:box -ne [IntPtr]::Zero } 4000)
            $logLines = @(Get-Content $AppLog | Select-Object -Skip $mark | Where-Object { $_ -match 'hotkey|created|no note' } | ForEach-Object { $_ -replace '^\S+ \S+\s+\d+\s+', '' })
            Add-Result $state 'The app''s hotkey, pressed with File Explorer in front, makes a note with its name open' ($made -and $box -ne [IntPtr]::Zero) "events taken: $sentKeys; note made: $made; rename box: $($box -ne [IntPtr]::Zero); log: $($logLines -join ' / ')"
            if ($box -ne [IntPtr]::Zero) { [void](Send-ToWindow $view.Hwnd { $N::Chord([uint16[]]@(), $VkEscape) }) }
        }
        catch {
            Add-Result $state 'The app''s hotkey, pressed with File Explorer in front, makes a note with its name open' $false $_.Exception.Message
        }
        finally {
            if ($view) { Close-Explorer $view }
        }
    }
}
finally {
    [void](Request-Host 'front' 20)
    if ($app -and -not $app.HasExited) {
        Start-Process $AppExe -ArgumentList '--quit' -Wait
        [void]$app.WaitForExit(8000)
    }
    if (Test-Path $AppLog) { Copy-Item $AppLog (Join-Path $Results 'app-log.txt') }
}
