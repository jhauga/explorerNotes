# Follows README.md from Download to a first note, step by step, as a person would, and checks what each step says
# should be seen. Download and Build the app folder cannot be walked here: the Sandbox has no network and no .NET SDK.
# The published app folder stands in for the one a build makes. $Times is not used.

. (Join-Path $PSScriptRoot 'Repro.ps1')
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class RwNative {
    [StructLayout(LayoutKind.Sequential)] public struct Point { public int X, Y; }
    [StructLayout(LayoutKind.Sequential)] public struct Rect { public int Left, Top, Right, Bottom; }
    [DllImport("user32.dll")] public static extern bool GetCursorPos(out Point p);
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hwnd, out Rect r);
    [DllImport("user32.dll", EntryPoint = "SendMessageTimeoutW")] static extern IntPtr SendRefs(IntPtr hwnd, uint msg, ref int wParam, ref int lParam, uint flags, uint timeout, out IntPtr result);
    [DllImport("user32.dll", CharSet = CharSet.Unicode, EntryPoint = "SendMessageTimeoutW")] static extern IntPtr SendText(IntPtr hwnd, uint msg, IntPtr wParam, System.Text.StringBuilder lParam, uint flags, uint timeout, out IntPtr result);
    public static string Selection(IntPtr edit) { int start = 0, end = 0; IntPtr r; SendRefs(edit, 0x00B0, ref start, ref end, 2, 1000, out r); return start + "-" + end; }
    public static string Text(IntPtr edit) { var sb = new System.Text.StringBuilder(1024); IntPtr r; SendText(edit, 0x000D, (IntPtr)1024, sb, 2, 1000, out r); return sb.ToString(); }
}
'@
$R = [RwNative]
$Mi = [System.Windows.Automation.ControlType]::MenuItem

# The menu items File Explorer shows after a right-click, found through UI Automation in its own windows.
function Get-MenuItems {
    $explorers = @(Get-Process explorer | ForEach-Object Id)
    $root = [System.Windows.Automation.AutomationElement]::RootElement
    $items = @()
    foreach ($w in @($root.FindAll($Tree::Children, [System.Windows.Automation.Condition]::TrueCondition))) {
        if ($explorers -notcontains $w.Current.ProcessId) { continue }
        $items += @($w.FindAll($Tree::Descendants, (New-Object System.Windows.Automation.PropertyCondition ($Auto::ControlTypeProperty, $Mi))))
    }
    $items
}
function Get-WindowRect([IntPtr]$hwnd) { $rect = New-Object RwNative+Rect; [void]$R::GetWindowRect($hwnd, [ref]$rect); $rect }

Disable-SmartAppControl
Add-Result 'Download' 'Clone from GitHub' $null 'not walked: the Sandbox runs with networking off, and has no git'
Add-Result 'Build' 'Build the app folder' $null 'not walked: the Sandbox has no .NET SDK and no network for its packages; the published app folder stands in for artifacts\ExplorerNote'
if (-not (Test-Path $AppExe)) { Copy-Item $AppSource $AppFolder -Recurse }
[void](Request-Host 'minimized')

# ----- Install, steps 1 to 3 -----
$terminal = $null
try {
    $view = Open-Explorer $AppFolder
    [void][SbMore]::ShowWindow($view.Hwnd, 3)
    Start-Sleep -Seconds 2
    $view.Window.Document.CurrentViewMode = 4
    Start-Sleep -Seconds 1
    $wr = Get-WindowRect $view.Hwnd
    # An empty spot: in the details view, right of the columns, where a click selects nothing.
    $x = $wr.Right - 80; $y = [int](($wr.Top + $wr.Bottom) / 2)
    [void](Set-Front $view.Hwnd)
    [void](Invoke-Click $x $y -Right)
    $script:items = @()
    [void](Wait-Until { $script:items = @(Get-MenuItems); $script:items.Count -gt 0 } 4000)
    $names = @($script:items | ForEach-Object { $_.Current.Name } | Where-Object { $_ })
    $open = $script:items | Where-Object { $_.Current.Name -eq 'Open in Terminal' } | Select-Object -First 1
    # The Sandbox has no Windows Terminal, which puts Open in Terminal on that menu, so its absence here is recorded.
    $hasTerminal = $null -ne (Get-Command wt.exe -ErrorAction SilentlyContinue)
    Add-Result 'Install' 'Steps 1 and 2: the app folder, a right-click on an empty spot, Open in Terminal' $(if ($open) { $true } elseif ($hasTerminal) { $false } else { $null }) "clicked at $x,$y; menu: $(($names | Select-Object -Unique) -join ', '); Windows Terminal installed: $hasTerminal"
    if ($open) {
        $before = @($N::TopWindows())
        ([System.Windows.Automation.InvokePattern]$open.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern)).Invoke()
        $script:t = $null
        [void](Wait-Until { $script:t = @($N::TopWindows() | Where-Object { $before -notcontains $_ -and $N::IsWindowVisible($_) -and $N::ClassName($_) -match 'CASCADIA|ConsoleWindowClass' }) | Select-Object -First 1; $null -ne $script:t } 15000)
        $terminal = $script:t
    }
    else {
        [void](Send-Keys $NoMods $VkEscape)
        # Without Windows Terminal: File Explorer's address bar starts a program typed into it, in the folder it shows.
        Start-Sleep -Milliseconds 500
        [void](Set-Front $view.Hwnd)
        $before = @($N::TopWindows())
        [void](Send-ToWindow $view.Hwnd { Send-Keys ([uint16[]]@($VkAlt)) $VkD })
        Start-Sleep -Milliseconds 500
        [void](Send-ToWindow $view.Hwnd { $N::Text('powershell') })
        [void](Send-ToWindow $view.Hwnd { Send-Keys $NoMods $VkEnter })
        $script:t = $null
        [void](Wait-Until { $script:t = @($N::TopWindows() | Where-Object { $before -notcontains $_ -and $N::IsWindowVisible($_) -and $N::ClassName($_) -match 'CASCADIA|ConsoleWindowClass' }) | Select-Object -First 1; $null -ne $script:t } 15000)
        $addressConsole = $script:t
        $inFolder = $false
        $console = 'none'
        if ($addressConsole) {
            # A console window reports the program attached to it, here Windows PowerShell, as its owner.
            $folder = $M::WorkingFolder([int]$N::ProcessOf([IntPtr]$addressConsole))
            $inFolder = $folder.TrimEnd('\') -ieq $AppFolder
            $console = "$(Get-WindowInfo ([IntPtr]$addressConsole) -WithTitle), working in '$folder'"
            # Keys typed into a new console here reach it but start nothing, as FirstInstall.ps1 found, so it is closed
            # and the command runs below in a terminal started in the same folder.
            [void]$M::Close([IntPtr]$addressConsole)
            [void](Wait-Until { -not $N::IsWindowVisible([IntPtr]$addressConsole) } 5000)
        }
        Add-Result 'Install' "Without Open in Terminal: 'powershell' typed into File Explorer's address bar opens it in the app folder" ($null -ne $addressConsole -and $inFolder) "a console opened: $console"
    }
}
catch { Add-Result 'Install' 'Steps 1 and 2' $false $_.Exception.Message }
try {
    if ($terminal) {
        [void](Wait-Until { $N::GetForegroundWindow() -eq [IntPtr]$terminal } 5000)
        Start-Sleep -Seconds 3
        [void](Send-ToWindow ([IntPtr]$terminal) { $N::Text('.\ExplorerNote.exe --install') })
        [void](Send-ToWindow ([IntPtr]$terminal) { Send-Keys $NoMods $VkEnter })
        $how = "typed into $(Get-WindowInfo ([IntPtr]$terminal) -WithTitle)"
    }
    else {
        # The same command, in a terminal working in the app folder, so the walk can go on.
        Start-Process powershell.exe -WorkingDirectory $AppFolder -ArgumentList '-NoProfile', '-Command', '.\ExplorerNote.exe --install'
        $how = 'run by Windows PowerShell started in the app folder'
    }
    $script:box = $null
    [void](Wait-Until { $app = Get-AppProcess; $script:box = @($N::TopWindows() | Where-Object { $N::ClassName($_) -eq '#32770' -and $N::IsWindowVisible($_) -and (Get-Process -Id $N::ProcessOf($_) -ErrorAction SilentlyContinue).ProcessName -eq 'ExplorerNote' }) | Select-Object -First 1; $null -ne $script:box } 60000)
    $message = if ($script:box) { (@($Auto::FromHandle([IntPtr]$script:box).FindAll($Tree::Descendants, [System.Windows.Automation.Condition]::TrueCondition) | ForEach-Object { $_.Current.Name } | Where-Object { $_ }) -join ' / ') } else { 'no message' }
    if ($script:box) { [void](Set-Front ([IntPtr]$script:box)); [void](Send-Keys $NoMods $VkEnter) }
    [void](Wait-Until { $null -ne (Get-AppProcess) } 10000)
    Start-Sleep -Seconds 2
    $tray = (Get-LogSince 0 'tray icon added') -join ' / '
    $installed = Test-Path (Join-Path $env:LOCALAPPDATA 'Programs\ExplorerNote\ExplorerNote.exe')
    $running = Get-AppProcess
    $fromInstalled = $running -and $running.Path -like "$env:LOCALAPPDATA\Programs\ExplorerNote\*"
    Add-Result 'Install' "Step 3: the command, and 'A message says Explorer Note is installed and running', a tray icon" ($message -match 'installed and running' -and $fromInstalled -and $tray -match 'True') "$how; message: '$message'; running from the installed folder: $fromInstalled; log: $tray"
    Add-Result 'Install' "'Its files are in %LOCALAPPDATA%\Programs\ExplorerNote'" $installed ''
    Close-Explorer $view
    Start-Sleep -Seconds 1
    # A console still open in the folder holds it as its current folder; try once with it open, then close it.
    $whileOpen = 'no console was open'
    if ($terminal) {
        $whileOpen = try { Remove-Item $AppFolder -Recurse -Force -ErrorAction Stop; 'deleted with the console still open' } catch { "with the console still open: $($_.Exception.Message)" }
        [void](Set-Front ([IntPtr]$terminal))
        [void](Send-ToWindow ([IntPtr]$terminal) { $N::Text('exit') })
        [void](Send-ToWindow ([IntPtr]$terminal) { Send-Keys $NoMods $VkEnter })
        [void](Wait-Until { -not $N::IsWindowVisible([IntPtr]$terminal) } 5000)
    }
    $script:lastError = ''
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $deleted = Wait-Until { try { Remove-Item $AppFolder -Recurse -Force -ErrorAction Stop } catch { $script:lastError = $_.Exception.Message }; -not (Test-Path $AppFolder) } 60000
    $holders = ''
    if (-not $deleted) {
        $byPath = @(Get-CimInstance Win32_Process | Where-Object { $_.ExecutablePath -like 'C:\App\*' -or $_.CommandLine -like '*C:\App*' } | ForEach-Object { "$($_.Name) $($_.ProcessId): $($_.CommandLine)" })
        $byModule = @(Get-Process | Where-Object { try { @($_.Modules | Where-Object { $_.FileName -like 'C:\App\*' }).Count -gt 0 } catch { $false } } | ForEach-Object { "$($_.ProcessName) $($_.Id) has files of the folder loaded" })
        $holders = (@($byPath) + @($byModule)) -join ' | '
    }
    Add-Result 'Install' "'you can delete the folder you installed from'" ($deleted -and $null -ne (Get-AppProcess)) "$whileOpen; deleted after the console closed: $deleted, after $([int]$sw.Elapsed.TotalSeconds) s; last error: $($script:lastError); processes holding it: $holders; the app still running: $($null -ne (Get-AppProcess))"
}
catch { Add-Result 'Install' 'Step 3' $false $_.Exception.Message }

# ----- Use it: Add a note -----
$folder = Join-Path $Scratch 'walk'
New-Item -ItemType Directory -Force $folder | Out-Null
foreach ($f in 'apple.txt', 'Budget.txt', 'Zebra.txt') { [System.IO.File]::WriteAllText((Join-Path $folder $f), '', $utf8) }
try {
    $view = Open-Explorer $folder
    $view.Window.Document.CurrentViewMode = 4
    $view.Window.Document.SortColumns = 'prop:System.ItemNameDisplay;'
    Start-Sleep -Seconds 4
    $p = Invoke-NotePress $view.Hwnd $folder
    $box = $N::RenameBox($view.Hwnd)
    $boxText = if ($box -ne [IntPtr]::Zero) { $R::Text($box) } else { '' }
    $selection = if ($box -ne [IntPtr]::Zero) { $R::Selection($box) } else { '' }
    Add-Result 'Add a note' "Steps 1 and 2: a folder, the keys; 'A note named #New Note appears, with its name selected'" ($p.Made -and $p.Note -eq '#New Note.xnote' -and $selection -eq "0-$($boxText.Length)") "note: $($p.Note); the name box shows '$boxText', selected: $selection"
    [void](Send-ToWindow $view.Hwnd { $N::Text('Groceries') })
    [void](Send-ToWindow $view.Hwnd { Send-Keys $NoMods $VkEnter })
    $named = Wait-Until { Test-Path -LiteralPath (Join-Path $folder '#Groceries.xnote') } 5000
    Start-Sleep -Seconds 1
    $item = Find-ExplorerItem $view.Hwnd '#Groceries'
    $dialogs = @(Get-ExplorerDialogs).Count
    # The list's own order, top to bottom, as UI Automation reads the rows; then again after a refresh.
    $rows = { @($Auto::FromHandle($view.Hwnd).FindAll($Tree::Descendants, (New-Object System.Windows.Automation.PropertyCondition ($Auto::ControlTypeProperty, [System.Windows.Automation.ControlType]::ListItem))) | Sort-Object { $_.Current.BoundingRectangle.Y } | ForEach-Object { $_.Current.Name }) -join ', ' }
    $orderNow = & $rows
    $view.Window.Refresh()
    Start-Sleep -Seconds 2
    $orderRefreshed = & $rows
    Add-Result 'Add a note' "Step 3: 'Groceries' and Enter; 'The note is now named #Groceries', near the top" ($named -and $null -ne $item -and $dialogs -eq 0) "files: $((Get-ChildItem $folder | ForEach-Object Name) -join ', '); listed as #Groceries: $($null -ne $item); a dialog: $($dialogs -gt 0); the list, top to bottom: $orderNow; after a refresh: $orderRefreshed"
    $p = Invoke-NotePress $view.Hwnd $folder
    if ($p.Box) { [void](Send-ToWindow $view.Hwnd { Send-Keys $NoMods $VkEscape }) }
    Start-Sleep -Seconds 2
    Add-Result 'Add a note' "'If you press Esc instead, the note keeps the name #New Note'" (Test-Path -LiteralPath (Join-Path $folder '#New Note.xnote')) "note: $($p.Note); files: $((Get-ChildItem $folder | ForEach-Object Name) -join ', ')"
    Remove-Item -LiteralPath (Join-Path $folder '#New Note.xnote') -Force -ErrorAction SilentlyContinue
}
catch { Add-Result 'Add a note' 'Steps 1 to 3' $false $_.Exception.Message }

# ----- Use it: Write in a note -----
try {
    Start-Sleep -Seconds 1
    $item = Find-ExplorerItem $view.Hwnd '#Groceries'
    $itemRect = $item.Current.BoundingRectangle
    $cx = [int]($itemRect.X + 40); $cy = [int]($itemRect.Y + $itemRect.Height / 2)
    [void](Set-Front $view.Hwnd)
    [void](Invoke-Click $cx $cy -Times 2)
    $shownNote = Wait-Until { (Get-NoteWindow) -ne [IntPtr]::Zero -and $N::IsWindowVisible((Get-NoteWindow)) } 8000
    $note = Get-NoteWindow
    $front = $shownNote -and (Wait-Until { $N::GetForegroundWindow() -eq $note } 2000)
    Start-Sleep -Milliseconds 600
    $nr = Get-WindowRect $note
    $near = $cx -ge $nr.Left -and $cx -le $nr.Right -and $cy -ge $nr.Top -and $cy -le $nr.Bottom
    $focus = [System.Windows.Automation.AutomationElement]::FocusedElement.Current.Name
    Add-Result 'Write in a note' "Step 1: a double-click; 'The sticky note opens near the mouse pointer, with ... the cursor ready below it'" ($front -and $near -and $focus -eq 'Note text') "shown: $shownNote; the front window: $front; the double-click point inside the note: $near; the field with the cursor: '$focus'"
    [void](Send-ToWindow $note { $N::Text('milk and bread') })
    Start-Sleep -Seconds 2
    $saved = ([System.IO.File]::ReadAllText((Join-Path $folder '#Groceries.xnote'))) -match 'milk and bread'
    Add-Result 'Write in a note' "Step 2: typing; 'Explorer Note saves a second after you stop typing'" $saved 'read from the file two seconds after the last key'
    $er = Get-WindowRect $view.Hwnd
    $points = @(@(($er.Left + 120), ($er.Top + 260)), @(($er.Right - 120), ($er.Bottom - 120)), @(($er.Left + 120), ($er.Bottom - 120)))
    $spot = $points | Where-Object { -not ($_[0] -ge $nr.Left -and $_[0] -le $nr.Right -and $_[1] -ge $nr.Top -and $_[1] -le $nr.Bottom) } | Select-Object -First 1
    [void](Invoke-Click $spot[0] $spot[1])
    $closed = Wait-Until { (Get-NoteWindow) -eq [IntPtr]::Zero } 4000
    Add-Result 'Write in a note' "Step 3: a click outside; 'The note saves and closes'" ($closed -and $saved) "clicked at $($spot[0]),$($spot[1]); closed: $closed"
}
catch { Add-Result 'Write in a note' 'Steps 1 to 3' $false $_.Exception.Message }
$errors = @(Get-LogSince 0 | Where-Object { $_ -cmatch ' ERROR ' })
Add-Result 'Setup' 'No error line in the log' ($errors.Count -eq 0) "$($errors.Count) error lines"
if (Test-Path $AppLog) { Copy-Item $AppLog (Join-Path $Results 'walk-app-log.txt') -Force }
