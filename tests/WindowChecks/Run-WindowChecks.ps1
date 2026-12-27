# Checks the sticky note window without simulated keystrokes or mouse input. Text is read and set through UI
# Automation, the accessibility interface; maximize and snap requests are sent to the note's own window; a folder is
# made read-only by denying the right to create files in it. What needs real keys or a real mouse is listed at the end
# of the result for a person to try.
# Run with: powershell -NoProfile -ExecutionPolicy Bypass -File Run-WindowChecks.ps1
# Builds nothing: build ExplorerNote.slnx first. Notes appear and close on the screen for about half a minute.
# An installed copy of the app that is running is asked to quit for the check and started again afterward.
# Writes result.md and note-window.png beside this script. Scratch notes go in scratch\, removed at the end.

$ErrorActionPreference = 'Stop'
# Debug builds started from here ignore clicks outside their notes, so someone using the computer meanwhile
# does not close them. A real click outside is on the owner's list of hand checks.
$env:EXPLORERNOTE_CHECKS = '1'
$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$exe = Join-Path $repo 'src\ExplorerNote.App\bin\Debug\net11.0-windows10.0.26100.0\win-x64\ExplorerNote.exe'
if (-not (Test-Path $exe)) { throw "Build ExplorerNote.slnx first: $exe is missing" }
$scratch = Join-Path $PSScriptRoot 'scratch'
if (Test-Path $scratch) { Remove-Item $scratch -Recurse -Force }
New-Item -ItemType Directory $scratch | Out-Null
# An installed copy is asked to quit for the check and put back as it was afterward, also after an error.
. (Join-Path $PSScriptRoot 'InstalledCopy.ps1')
$installedCopy = Save-InstalledCopy
if (-not $installedCopy.Quit) { throw 'The installed copy did not quit, so nothing was checked. Close its open note and run this again.' }
trap { Restore-InstalledCopy $script:installedCopy; break }
# The app keeps running in the background after its note closes. Start from none running.
Start-Process $exe -ArgumentList '--quit' -NoNewWindow -Wait

Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes, System.Drawing
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class NoteCheckNative {
    [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
    [StructLayout(LayoutKind.Sequential)] public struct MONITORINFO { public int Size; public RECT Monitor; public RECT Work; public uint Flags; }
    [DllImport("user32.dll")] public static extern IntPtr SetThreadDpiAwarenessContext(IntPtr context);
    [DllImport("user32.dll")] public static extern IntPtr SendMessage(IntPtr hwnd, uint msg, IntPtr wParam, IntPtr lParam);
    [DllImport("user32.dll")] public static extern bool ShowWindowAsync(IntPtr hwnd, int command);
    [DllImport("user32.dll")] public static extern bool IsZoomed(IntPtr hwnd);
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hwnd, out RECT rect);
    [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr hwnd, int index);
    [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr hwnd, IntPtr after, int x, int y, int cx, int cy, uint flags);
    [DllImport("user32.dll")] public static extern IntPtr MonitorFromWindow(IntPtr hwnd, uint flags);
    [DllImport("user32.dll")] public static extern bool GetMonitorInfo(IntPtr monitor, ref MONITORINFO info);
    [DllImport("user32.dll")] public static extern uint GetDpiForWindow(IntPtr hwnd);
    public static IntPtr MakeLParam(int x, int y) { return (IntPtr)((y << 16) | (x & 0xFFFF)); }
}
'@
# Per-monitor awareness for this thread, so window coordinates are real pixels like the note's own.
[void][NoteCheckNative]::SetThreadDpiAwarenessContext([IntPtr](-4))

$Auto = [System.Windows.Automation.AutomationElement]
$Tree = [System.Windows.Automation.TreeScope]
$Cond = [System.Windows.Automation.PropertyCondition]
$results = New-Object System.Collections.Generic.List[object]
$utf8 = New-Object System.Text.UTF8Encoding $false

function Add-Result([string]$area, [string]$check, [bool]$passed, [string]$detail) {
    $results.Add([pscustomobject]@{ Area = $area; Check = $check; Result = $(if ($passed) { 'passed' } else { 'FAILED' }); Detail = $detail })
    Write-Host ("{0,-7} {1}: {2} {3}" -f $(if ($passed) { 'passed' } else { 'FAILED' }), $area, $check, $detail)
}

function New-Note([string]$folder, [string]$name, [string]$text) {
    if (-not (Test-Path $folder)) { New-Item -ItemType Directory $folder | Out-Null }
    $path = Join-Path $folder $name
    [System.IO.File]::WriteAllBytes($path, $utf8.GetBytes($text))
    $path
}

function Start-Note([string]$path) {
    $start = New-Object System.Diagnostics.ProcessStartInfo $exe
    $start.Arguments = '"' + $path + '"'
    $start.UseShellExecute = $false
    $process = [System.Diagnostics.Process]::Start($start)
    $condition = New-Object $Cond ($Auto::ProcessIdProperty, $process.Id)
    for ($i = 0; $i -lt 100; $i++) {
        # The app has other top-level windows besides the note, so pick the note's by its window class.
        $window = @($Auto::RootElement.FindAll($Tree::Children, $condition)) | Where-Object { $_.Current.ClassName -eq 'WinUIDesktopWin32WindowClass' } | Select-Object -First 1
        if ($window) { Start-Sleep -Milliseconds 800; return @{ Process = $process; Window = $window; Hwnd = [IntPtr]$window.Current.NativeWindowHandle } }
        Start-Sleep -Milliseconds 100
    }
    if (-not $process.HasExited) { $process.Kill() }
    throw "The note window for $path did not appear"
}

function Stop-Note($note) {
    if (-not $note.Process.HasExited) { $note.Process.Kill(); [void]$note.Process.WaitForExit(5000) }
}

function Find-Part($note, [string]$id) {
    $note.Window.FindFirst($Tree::Descendants, (New-Object $Cond ($Auto::AutomationIdProperty, $id)))
}

function Get-Text($element) { $element.GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern).Current.Value }
function Set-Text($element, [string]$text) { $element.GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern).SetValue($text) }
function Close-Note($note) { $note.Window.GetCurrentPattern([System.Windows.Automation.WindowPattern]::Pattern).Close() }

# Waits for the note's window to close, then ends the app, which stays in the background for the hotkey, with --quit.
# True when the window closed and the app then ended with exit code 0.
function Stop-Cleanly($note) {
    $condition = New-Object $Cond ($Auto::ProcessIdProperty, $note.Process.Id)
    $deadline = (Get-Date).AddSeconds(5)
    while ((Get-Date) -lt $deadline -and $Auto::RootElement.FindFirst($Tree::Children, $condition)) { Start-Sleep -Milliseconds 100 }
    $closed = -not $Auto::RootElement.FindFirst($Tree::Children, $condition)
    Start-Process $exe -ArgumentList '--quit' -NoNewWindow -Wait
    $closed -and $note.Process.WaitForExit(5000) -and $note.Process.ExitCode -eq 0
}

function Get-Rect([IntPtr]$hwnd) {
    $r = New-Object NoteCheckNative+RECT
    [void][NoteCheckNative]::GetWindowRect($hwnd, [ref]$r)
    $r
}

function Format-Rect($r) { '{0},{1} {2}x{3}' -f $r.Left, $r.Top, ($r.Right - $r.Left), ($r.Bottom - $r.Top) }
function Test-SameSize($a, $b) { ($a.Right - $a.Left) -eq ($b.Right - $b.Left) -and ($a.Bottom - $a.Top) -eq ($b.Bottom - $b.Top) }

function Get-WorkArea([IntPtr]$hwnd) {
    $info = New-Object NoteCheckNative+MONITORINFO
    $info.Size = [System.Runtime.InteropServices.Marshal]::SizeOf($info)
    [void][NoteCheckNative]::GetMonitorInfo([NoteCheckNative]::MonitorFromWindow($hwnd, 2), [ref]$info)
    $info.Work
}

function Read-Note([string]$path) { [System.IO.File]::ReadAllText($path, $utf8) }

# 1. Look, content and focus when a note opens.
$groceries = New-Note (Join-Path $scratch 'look') '#Groceries.xnote' "Milk`r`nEggs"
$note = Start-Note $groceries
try {
    $title = Find-Part $note 'NoteTitle'
    $body = Find-Part $note 'NoteBody'
    Add-Result 'Open' 'Title field shows the file name without prefix or extension' ((Get-Text $title) -eq 'Groceries') ("'" + (Get-Text $title) + "'")
    $bodyText = (Get-Text $body) -replace "`r`n", "`r"
    Add-Result 'Open' 'Body field shows the file text' ($bodyText -eq "Milk`rEggs") ("'" + ($bodyText -replace "`r", '\r') + "'")
    Add-Result 'Open' 'Screen reader names come from the resource file' ($title.Current.Name -eq 'Note title' -and $body.Current.Name -eq 'Note text') ("'" + $title.Current.Name + "', '" + $body.Current.Name + "'")
    $focused = $Auto::FocusedElement
    Add-Result 'Open' 'The cursor is in the body when the note opens' ($focused.Current.AutomationId -eq 'NoteBody') ("focused: '" + $focused.Current.AutomationId + "'")
    $rect = Get-Rect $note.Hwnd
    $dpi = [NoteCheckNative]::GetDpiForWindow($note.Hwnd)
    $expected = [int][Math]::Round(360 * $dpi / 96)
    Add-Result 'Open' 'Window is the 280 pixel paper plus a 40 pixel margin each side' ((Test-SameSize $rect ([pscustomobject]@{ Left = 0; Top = 0; Right = $expected; Bottom = $expected }))) ((Format-Rect $rect) + " at $dpi dpi, expected ${expected}x$expected")
    $style = [NoteCheckNative]::GetWindowLong($note.Hwnd, -16)
    $exStyle = [NoteCheckNative]::GetWindowLong($note.Hwnd, -20)
    Add-Result 'Open' 'No caption, sizing border or maximize box' ((($style -band 0x00C00000) -eq 0) -and (($style -band 0x00040000) -eq 0) -and (($style -band 0x00010000) -eq 0)) ('style 0x{0:X8}' -f $style)
    Add-Result 'Open' 'Shown in the taskbar and Alt+Tab, not a tool window' (($exStyle -band 0x80) -eq 0) ('extended style 0x{0:X8}' -f $exStyle)
    # WM_GETICON for the big icon and the small one: the sticky note the taskbar and Alt+Tab show.
    $bigIcon = [NoteCheckNative]::SendMessage($note.Hwnd, 0x007F, [IntPtr]1, [IntPtr]::Zero)
    $smallIcon = [NoteCheckNative]::SendMessage($note.Hwnd, 0x007F, [IntPtr]0, [IntPtr]::Zero)
    Add-Result 'Open' 'The window has its icon, big and small' (($bigIcon -ne [IntPtr]::Zero) -and ($smallIcon -ne [IntPtr]::Zero)) "big: $($bigIcon -ne [IntPtr]::Zero), small: $($smallIcon -ne [IntPtr]::Zero)"

    # A note started by a script in the background may open behind the active window, so bring it forward before
    # reading the screen. Opened from File Explorer, Windows lets it come to the front by itself.
    $body.SetFocus()
    Start-Sleep -Milliseconds 400
    $width = $rect.Right - $rect.Left; $height = $rect.Bottom - $rect.Top
    $bitmap = New-Object System.Drawing.Bitmap $width, $height
    $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
    $graphics.CopyFromScreen($rect.Left, $rect.Top, 0, 0, $bitmap.Size)
    $bitmap.Save((Join-Path $PSScriptRoot 'note-window.png'), [System.Drawing.Imaging.ImageFormat]::Png)
    $center = $bitmap.GetPixel([int]($width / 2), [int]($height * 0.75))
    $graphics.Dispose(); $bitmap.Dispose()
    $hex = '#{0:X2}{1:X2}{2:X2}' -f $center.R, $center.G, $center.B
    $dark = (Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' -Name AppsUseLightTheme -ErrorAction SilentlyContinue).AppsUseLightTheme -eq 0
    $paper = if ($dark) { '#D9C86A' } else { '#FFF5B8' }
    Add-Result 'Open' "Paper color for the $(if ($dark) { 'dark' } else { 'light' }) app mode" ($hex -eq $paper) "$hex, expected $paper"

    # 2. Maximize and snap requests, sent to the note's own window.
    $before = Get-Rect $note.Hwnd
    [void][NoteCheckNative]::SendMessage($note.Hwnd, 0x0112, [IntPtr]0xF030, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 500
    $after = Get-Rect $note.Hwnd
    Add-Result 'Maximize' 'System maximize command, as the window menu''s Maximize sends' ((-not [NoteCheckNative]::IsZoomed($note.Hwnd)) -and (Test-SameSize $before $after)) (Format-Rect $after)

    $point = [NoteCheckNative]::MakeLParam($before.Left + 60, $before.Top + 60)
    [void][NoteCheckNative]::SendMessage($note.Hwnd, 0x00A3, [IntPtr]2, $point)
    Start-Sleep -Milliseconds 500
    $after = Get-Rect $note.Hwnd
    Add-Result 'Maximize' 'Double-click on a title bar' ((-not [NoteCheckNative]::IsZoomed($note.Hwnd)) -and (Test-SameSize $before $after)) (Format-Rect $after)

    $codes = @{}
    for ($x = $before.Left + 2; $x -lt $before.Right; $x += 30) {
        for ($y = $before.Top + 2; $y -lt $before.Bottom; $y += 30) {
            $code = [int][NoteCheckNative]::SendMessage($note.Hwnd, 0x0084, [IntPtr]::Zero, [NoteCheckNative]::MakeLParam($x, $y))
            $codes[$code] = 1 + [int]$codes[$code]
        }
    }
    $summary = ($codes.GetEnumerator() | Sort-Object Name | ForEach-Object { "code $($_.Name): $($_.Value)" }) -join ', '
    Add-Result 'Maximize' 'No title bar anywhere to double-click or drag: hit test never answers caption (2)' (-not $codes.ContainsKey(2)) $summary

    [void][NoteCheckNative]::ShowWindowAsync($note.Hwnd, 3)
    Start-Sleep -Milliseconds 1000
    $after = Get-Rect $note.Hwnd
    Add-Result 'Maximize' 'Direct maximize by another program (ShowWindow)' ((-not [NoteCheckNative]::IsZoomed($note.Hwnd)) -and (Test-SameSize $before $after)) (Format-Rect $after)

    $work = Get-WorkArea $note.Hwnd
    [void][NoteCheckNative]::SetWindowPos($note.Hwnd, [IntPtr]::Zero, $work.Left, $work.Top, [int](($work.Right - $work.Left) / 2), $work.Bottom - $work.Top, 0x0014)
    Start-Sleep -Milliseconds 500
    $after = Get-Rect $note.Hwnd
    Add-Result 'Maximize' 'Resize to the left half of the screen, the size Win+Left snapping would give' (Test-SameSize $before $after) (Format-Rect $after)

    [void][NoteCheckNative]::SetWindowPos($note.Hwnd, [IntPtr]::Zero, $work.Left - 40, $work.Top - 40, 0, 0, 0x0015)
    Start-Sleep -Milliseconds 500
    $after = Get-Rect $note.Hwnd
    Add-Result 'Maximize' 'Moved against the top-left screen edge' ((-not [NoteCheckNative]::IsZoomed($note.Hwnd)) -and (Test-SameSize $before $after)) (Format-Rect $after)
}
finally { Stop-Note $note }

# 3. Text left alone for the autosave delay is on disk after the process is ended.
$autosave = New-Note (Join-Path $scratch 'autosave') '#Autosave.xnote' 'Milk'
$note = Start-Note $autosave
try {
    Set-Text (Find-Part $note 'NoteBody') "Milk`rEggs`rBread"
    Start-Sleep -Milliseconds 1600
}
finally { Stop-Note $note }
$onDisk = Read-Note $autosave
Add-Result 'Autosave' 'Text set, left 1.6 seconds, process ended: text is on disk with CRLF' ($onDisk -eq "Milk`r`nEggs`r`nBread") ("'" + ($onDisk -replace "`r", '\r' -replace "`n", '\n') + "'")

# 4. A save into a folder that cannot be written to keeps the note open with the reason shown.
$lockedFolder = Join-Path $scratch 'locked'
$locked = New-Note $lockedFolder '#Locked.xnote' 'Before'
$note = Start-Note $locked
$user = [System.Security.Principal.WindowsIdentity]::GetCurrent().User
$deny = New-Object System.Security.AccessControl.FileSystemAccessRule ($user, [System.Security.AccessControl.FileSystemRights]'CreateFiles, CreateDirectories', [System.Security.AccessControl.AccessControlType]::Deny)
$acl = Get-Acl $lockedFolder
$acl.AddAccessRule($deny)
Set-Acl $lockedFolder $acl
try {
    Set-Text (Find-Part $note 'NoteBody') 'After'
    Start-Sleep -Milliseconds 1800
    $status = Find-Part $note 'NoteStatus'
    $statusText = if ($status) { $status.Current.Name } else { '' }
    Add-Result 'Read-only folder' 'Autosave fails, note stays open and shows why' ((-not $note.Process.HasExited) -and $statusText.StartsWith('Not saved.')) ("'" + $statusText + "'")
    Add-Result 'Read-only folder' 'The offer to copy the text and close appears' ($null -ne (Find-Part $note 'CopyAndClose')) ''
    Add-Result 'Read-only folder' 'The note on disk is unchanged' ((Read-Note $locked) -eq 'Before') ("'" + (Read-Note $locked) + "'")
    Close-Note $note
    Start-Sleep -Milliseconds 1200
    Add-Result 'Read-only folder' 'Closing is refused while the text cannot be saved' ($null -ne $Auto::RootElement.FindFirst($Tree::Children, (New-Object $Cond ($Auto::ProcessIdProperty, $note.Process.Id)))) ''
    $acl.RemoveAccessRule($deny) | Out-Null
    Set-Acl $lockedFolder $acl
    Close-Note $note
    $clean = Stop-Cleanly $note
    Add-Result 'Read-only folder' 'Once the folder can be written again, closing saves, and the app then ends cleanly' ($clean -and (Read-Note $locked) -eq 'After') ("exit code $($note.Process.ExitCode), '" + (Read-Note $locked) + "'")
}
finally {
    $acl = Get-Acl $lockedFolder
    $acl.RemoveAccessRule($deny) | Out-Null
    Set-Acl $lockedFolder $acl
    Stop-Note $note
}

# 5. Editing the title renames the file, keeps the prefix and extension, and never takes another file's name.
$renameFolder = Join-Path $scratch 'rename'
$old = New-Note $renameFolder '#Old.xnote' 'Milk'
$shopping = New-Note $renameFolder '#Shopping.xnote' 'Shoes'
$note = Start-Note $old
try {
    $title = Find-Part $note 'NoteTitle'
    $body = Find-Part $note 'NoteBody'
    Set-Text $title 'NOTE: text'
    $body.SetFocus()
    Start-Sleep -Milliseconds 800
    $renamed = Join-Path $renameFolder '#NOTE - text.xnote'
    Add-Result 'Rename' 'Leaving the title renames the file, colon cleaned, prefix and extension kept' ((Test-Path $renamed) -and -not (Test-Path $old)) ((Get-ChildItem $renameFolder -Name) -join ' | ')
    Add-Result 'Rename' 'The title shows the cleaned name' ((Get-Text $title) -eq 'NOTE - text') ("'" + (Get-Text $title) + "'")

    Set-Text $title 'Shopping'
    $body.SetFocus()
    Start-Sleep -Milliseconds 800
    $status = Find-Part $note 'NoteStatus'
    $statusText = if ($status) { $status.Current.Name } else { '' }
    Add-Result 'Rename' 'A title another note holds is refused with the reason' ($statusText.StartsWith('Title not changed.') -and $statusText.Contains('#Shopping')) ("'" + $statusText + "'")
    Add-Result 'Rename' 'Both files are untouched' ((Read-Note $renamed) -eq 'Milk' -and (Read-Note $shopping) -eq 'Shoes') ((Get-ChildItem $renameFolder -Name) -join ' | ')
    Close-Note $note
    Start-Sleep -Milliseconds 1200
    Add-Result 'Rename' 'Closing is refused while the title cannot be applied' ($null -ne $Auto::RootElement.FindFirst($Tree::Children, (New-Object $Cond ($Auto::ProcessIdProperty, $note.Process.Id)))) ''
    Set-Text $title 'NOTE - text'
    Close-Note $note
    $clean = Stop-Cleanly $note
    Add-Result 'Rename' 'With the title put back, the note closes, and the app then ends cleanly' $clean "exit code $($note.Process.ExitCode)"
}
finally { Stop-Note $note }

Remove-Item $scratch -Recurse -Force
$passed = @($results | Where-Object Result -eq 'passed').Count
$lines = @(
    '# Window checks',
    '',
    "Run on $(Get-Date -Format 'yyyy-MM-dd HH:mm') by Run-WindowChecks.ps1: $passed of $($results.Count) passed. No keystrokes or mouse input were simulated.",
    '',
    '| Area | Check | Result | Detail |',
    '| --- | --- | --- | --- |'
) + ($results | ForEach-Object { "| $($_.Area) | $($_.Check) | $($_.Result) | $($_.Detail -replace '\|', '/') |" }) + @(
    '',
    '## For a person to try',
    '',
    'These need real keys or a real mouse. Open a note with `Open-TestNote.ps1`, then:',
    '',
    '1. Press Win+Up. The note does not grow to fill the screen.',
    '2. Press Win+Left, then Win+Right. The note keeps its size and does not fill half the screen.',
    '3. Press Win+Z. No snap layouts menu appears for the note.',
    '4. Double-click the paper''s edge, outside the text. Nothing changes size.',
    '5. Drag the note by its edge to the top of the screen, then to the left and right edges, and let go there. It moves, keeps its size, and stays open.',
    '6. Type a line, wait two seconds, then end ExplorerNote.exe in Task Manager. Open the note in Notepad: the line is there.',
    '7. Press Esc. The note saves and closes.',
    '8. Open it again and click the desktop or another window. The note saves and closes, and the click still reaches what was clicked.',
    '9. Open it again and press Alt+Tab to another window. The note stays open, and Alt+Tab brings it back.',
    '10. Right-click in the text. The menu opens and the note stays open.',
    '11. In the title, press Enter or the down arrow: the cursor moves to the text. On the first line of the text, press the up arrow: it moves back to the title.',
    '12. Copy two lines of text from anywhere and paste them into the title. Only the first line goes in.',
    '13. Drag the corner grip at the bottom right. The note grows and shrinks, but not below 200 by 160 or above 600 by 600.'
)
[System.IO.File]::WriteAllLines((Join-Path $PSScriptRoot 'result.md'), $lines, $utf8)
Restore-InstalledCopy $installedCopy
"$passed of $($results.Count) passed"
