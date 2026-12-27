# Checks the app running in the background with File Explorer: the registered file type, double-clicking a note,
# one note at a time, changes made to an open note's file by other programs, the hotkey held only while File Explorer
# is active, a new note in the active tab of the active window, the prefix after a rename, and the places that cannot
# hold a note. No keystrokes or mouse input are simulated:
# - a double-click is the shell's open command for the file, which is what a double-click runs;
# - the hotkey's action is run with ExplorerNote.exe --new-note, which does what the hotkey does;
# - whether the app holds the hotkey is read by trying to register the same keys here: Windows refuses while the app
#   holds them. The app reads the window in front every 200 milliseconds, so the check allows it a second;
# - tabs are added through UI Automation and sent to folders with Navigate2, as in experiment A;
# - the rename box gets its text and its Enter or Esc through messages posted to that one box, as in experiment A.
# Run with: powershell -NoProfile -ExecutionPolicy Bypass -File Run-ExplorerChecks.ps1
# Build ExplorerNote.slnx first. Registers the note file type for the debug build, which stays registered afterward,
# unless an installed copy had it: then it goes back to that copy, which is asked to quit first and started again.
# Opens and closes two File Explorer windows and a few notes over about a minute. Writes explorer-result.md beside
# this script. Scratch folders go in scratch\, removed at the end.

$ErrorActionPreference = 'Stop'
# Debug builds started from here ignore clicks outside their notes, so someone using the computer meanwhile
# does not close them. A real click outside is on the owner's list of hand checks.
$env:EXPLORERNOTE_CHECKS = '1'
$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$exe = Join-Path $repo 'src\ExplorerNote.App\bin\Debug\net11.0-windows10.0.26100.0\win-x64\ExplorerNote.exe'
if (-not (Test-Path $exe)) { throw "Build ExplorerNote.slnx first: $exe is missing" }
$debugLog = Join-Path (Split-Path $exe) 'explorer-note.log'
$scratch = Join-Path $PSScriptRoot 'scratch\explorer'
$settingsFile = Join-Path $env:LOCALAPPDATA 'ExplorerNote\settings.json'
$utf8 = New-Object System.Text.UTF8Encoding $false

Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes, System.Windows.Forms
Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Text;
public static class ExplorerCheckNative {
    [ComImport, Guid("6d5140c1-7436-11ce-8034-00aa006009fa"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    public interface IServiceProvider { [PreserveSig] int QueryService(ref Guid service, ref Guid riid, out IntPtr obj); }
    [ComImport, Guid("000214E2-0000-0000-C000-000000000046"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    public interface IShellBrowser { [PreserveSig] int GetWindow(out IntPtr hwnd); }
    [DllImport("user32.dll")] public static extern IntPtr SetThreadDpiAwarenessContext(IntPtr context);
    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] public static extern IntPtr GetWindow(IntPtr hwnd, uint command);
    [DllImport("user32.dll")] public static extern IntPtr GetParent(IntPtr hwnd);
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hwnd);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetClassNameW(IntPtr hwnd, StringBuilder name, int max);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr SendMessageW(IntPtr hwnd, uint msg, IntPtr wParam, string lParam);
    [DllImport("user32.dll")] public static extern bool PostMessageW(IntPtr hwnd, uint msg, IntPtr wParam, IntPtr lParam);
    [DllImport("user32.dll")] public static extern bool RegisterHotKey(IntPtr hwnd, int id, uint modifiers, uint key);
    [DllImport("user32.dll")] public static extern bool UnregisterHotKey(IntPtr hwnd, int id);
    public delegate bool EnumChildProc(IntPtr hwnd, IntPtr lParam);
    [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr parent, EnumChildProc proc, IntPtr lParam);
    public static string ClassName(IntPtr hwnd) { var sb = new StringBuilder(256); GetClassNameW(hwnd, sb, 256); return sb.ToString(); }
    public static IntPtr FirstTab(IntPtr top) {
        for (IntPtr h = GetWindow(top, 5); h != IntPtr.Zero; h = GetWindow(h, 2)) { if (ClassName(h) == "ShellTabWindowClass") return h; }
        return IntPtr.Zero;
    }
    public static IntPtr TabWindow(object view) {
        Guid service = new Guid("4C96BE40-915C-11CF-99D3-00AA004AE837"), iid = new Guid("000214E2-0000-0000-C000-000000000046");
        IntPtr p; int hr = ((IServiceProvider)view).QueryService(ref service, ref iid, out p);
        if (hr != 0) return IntPtr.Zero;
        var browser = (IShellBrowser)Marshal.GetObjectForIUnknown(p); Marshal.Release(p);
        IntPtr h; browser.GetWindow(out h); return h;
    }
    // The rename box: an Edit window under the tab's items view.
    public static IntPtr RenameBox(IntPtr tab) {
        IntPtr found = IntPtr.Zero;
        EnumChildWindows(tab, (h, l) => {
            if (ClassName(h) == "Edit" && IsWindowVisible(h) && ClassName(GetParent(h)) == "CtrlNotifySink") { found = h; return false; }
            return true;
        }, IntPtr.Zero);
        return found;
    }
}
'@
[void][ExplorerCheckNative]::SetThreadDpiAwarenessContext([IntPtr](-4))
$N = [ExplorerCheckNative]
$Auto = [System.Windows.Automation.AutomationElement]
$Tree = [System.Windows.Automation.TreeScope]
$Cond = [System.Windows.Automation.PropertyCondition]

$results = New-Object System.Collections.Generic.List[object]
function Add-Result([string]$area, [string]$check, [bool]$passed, [string]$detail) {
    # Details may quote the app's log, which names full paths; the results name the scratch folder only.
    $detail = $detail.Replace($scratch, 'scratch\explorer')
    $results.Add([pscustomobject]@{ Area = $area; Check = $check; Result = $(if ($passed) { 'passed' } else { 'FAILED' }); Detail = $detail })
    Write-Host ("{0,-7} {1}: {2} {3}" -f $(if ($passed) { 'passed' } else { 'FAILED' }), $area, $check, $detail)
}
function Write-Note([string]$path, [string]$text) { [System.IO.File]::WriteAllBytes($path, $utf8.GetBytes($text)) }
function Read-Note([string]$path) { [System.IO.File]::ReadAllText($path, $utf8) }
function Show([string]$text) { $text -replace "`r", '\r' -replace "`n", '\n' }
function Invoke-App([string]$arguments) {
    $start = New-Object System.Diagnostics.ProcessStartInfo $exe
    $start.Arguments = $arguments
    $start.UseShellExecute = $false
    $p = [System.Diagnostics.Process]::Start($start)
    [void]$p.WaitForExit(15000)
    $p
}
function Wait-Until([scriptblock]$condition, [int]$ms = 5000) {
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    while ($sw.ElapsedMilliseconds -lt $ms) { if (& $condition) { return $true }; Start-Sleep -Milliseconds 100 }
    & $condition
}
function Get-LogSince([int]$lines) { if (Test-Path $debugLog) { @(Get-Content $debugLog | Select-Object -Skip $lines) } else { @() } }
function Get-LogLength { if (Test-Path $debugLog) { @(Get-Content $debugLog).Count } else { 0 } }
function Get-NoteWindows($process) {
    $condition = New-Object $Cond ($Auto::ProcessIdProperty, $process.Id)
    @($Auto::RootElement.FindAll($Tree::Children, $condition) | Where-Object { $_.Current.ClassName -eq 'WinUIDesktopWin32WindowClass' })
}
# Dialogs File Explorer owns, such as its Rename message: top-level windows of class #32770 of explorer.exe.
function Get-ExplorerDialogs {
    $explorers = @(Get-Process explorer -ErrorAction SilentlyContinue | ForEach-Object Id)
    @($Auto::RootElement.FindAll($Tree::Children, (New-Object $Cond ($Auto::ClassNameProperty, '#32770'))) | Where-Object { $explorers -contains $_.Current.ProcessId })
}
function Find-Part($window, [string]$id) { $window.FindFirst($Tree::Descendants, (New-Object $Cond ($Auto::AutomationIdProperty, $id))) }
function Get-Text($element) { $element.GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern).Current.Value }
function Set-Text($element, [string]$text) { $element.GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern).SetValue($text) }
function Get-Note { Get-NoteWindows $hostProcess | Select-Object -First 1 }
function Get-Status($window) { $s = Find-Part $window 'NoteStatus'; if ($s) { $s.Current.Name } else { '' } }
function Get-Views {
    $shell = New-Object -ComObject Shell.Application
    foreach ($w in @($shell.Windows())) {
        try { if ([System.IO.Path]::GetFileName($w.FullName) -ne 'explorer.exe') { continue } } catch { continue }
        $path = $null; try { $path = $w.Document.Folder.Self.Path } catch { }
        [pscustomobject]@{ Hwnd = [IntPtr]$w.HWND; Tab = $N::TabWindow($w); Path = $path; Window = $w }
    }
}
function Open-Explorer([string]$path) {
    $before = @(Get-Views | ForEach-Object { $_.Tab })
    Start-Process explorer.exe -ArgumentList "`"$path`"" | Out-Null
    $view = $null
    [void](Wait-Until { $script:view = Get-Views | Where-Object { $_.Path -ieq $path -and $before -notcontains $_.Tab } | Select-Object -First 1; $null -ne $script:view } 15000)
    if (-not $script:view) { throw "File Explorer did not open $path" }
    $script:view
}
function Add-Tab($window, [string]$path) {
    $before = @(Get-Views | Where-Object { $_.Hwnd -eq $window.Hwnd } | ForEach-Object { $_.Tab })
    $root = $Auto::FromHandle($window.Hwnd)
    $button = $root.FindFirst($Tree::Descendants, (New-Object $Cond ($Auto::AutomationIdProperty, 'AddButton')))
    $button.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern).Invoke()
    $tab = $null
    [void](Wait-Until { $script:tab = Get-Views | Where-Object { $_.Hwnd -eq $window.Hwnd -and $before -notcontains $_.Tab } | Select-Object -First 1; $null -ne $script:tab } 8000)
    $script:tab.Window.Navigate2($path)
    [void](Wait-Until { (Get-Views | Where-Object { $_.Tab -eq $script:tab.Tab }).Path -ieq $path } 8000)
    Get-Views | Where-Object { $_.Tab -eq $script:tab.Tab }
}
# Brings a window to the front through UI Automation by focusing something inside it that takes focus: in File
# Explorer, the file list of the tab on screen.
function Focus-Window([IntPtr]$hwnd) {
    $window = $Auto::FromHandle($hwnd)
    $focusable = New-Object $Cond ($Auto::IsKeyboardFocusableProperty, $true)
    $target = @($window.FindAll($Tree::Descendants, $focusable)) |
        Where-Object { -not $_.Current.IsOffscreen -and $_.Current.AutomationId -eq 'listview' } |
        Select-Object -First 1
    if (-not $target) {
        $target = @($window.FindAll($Tree::Descendants, $focusable)) | Where-Object { -not $_.Current.IsOffscreen } | Select-Object -First 1
    }
    if ($target) { $target.SetFocus() }
    [void](Wait-Until { $N::GetForegroundWindow() -eq $hwnd } 3000)
}
function Test-HotkeyFree([char]$key = 'N') {
    # Ctrl+Shift+Alt and a letter, N by default as the app's settings have it. Windows refuses a second registration
    # while the app holds it.
    $free = $N::RegisterHotKey([IntPtr]::Zero, 0x7A01, 0x0002 -bor 0x0004 -bor 0x0001, [uint32][char]::ToUpperInvariant($key))
    if ($free) { [void]$N::UnregisterHotKey([IntPtr]::Zero, 0x7A01) }
    $free
}
function New-NoteFiles { @(Get-ChildItem $scratch -Recurse -Filter '*New Note*.xnote' -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName.Substring($scratch.Length + 1) }) }

# An installed copy is asked to quit for the check, and afterward gets back the file type, if it had it, and its
# place in the background, also after an error.
. (Join-Path $PSScriptRoot 'InstalledCopy.ps1')
$installedCopy = Save-InstalledCopy
if (-not $installedCopy.Quit) { throw 'The installed copy did not quit, so nothing was checked. Close its open note and run this again.' }
$settingsBytes = if (Test-Path $settingsFile) { [System.IO.File]::ReadAllBytes($settingsFile) } else { $null }
trap {
    if ($null -ne $script:settingsBytes) { [System.IO.File]::WriteAllBytes($script:settingsFile, $script:settingsBytes) }
    Restore-InstalledCopy $script:installedCopy
    break
}

# Start from nothing running, the type registered, and a scratch area.
[void](Invoke-App '--quit')
if (Test-Path $scratch) { Remove-Item $scratch -Recurse -Force }
$folders = @{}
foreach ($name in 'notes', 'a1', 'a2', 'b1', 'b2', 'locked') { $folders[$name] = Join-Path $scratch $name; New-Item -ItemType Directory $folders[$name] -Force | Out-Null }
$zip = Join-Path $scratch 'archive.zip'
Write-Note (Join-Path $folders.notes 'inside.txt') 'zip me'
Compress-Archive -Path (Join-Path $folders.notes 'inside.txt') -DestinationPath $zip
Remove-Item (Join-Path $folders.notes 'inside.txt')
$zipHash = (Get-FileHash $zip).Hash
$notificationKeys = @(Get-ChildItem 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings' -ErrorAction SilentlyContinue | ForEach-Object { $_.PSChildName })

$register = Invoke-App '--register'
$command = (Get-ItemProperty 'HKCU:\Software\Classes\ExplorerNote.Note\shell\open\command' -ErrorAction SilentlyContinue).'(default)'
Add-Result 'File type' 'Registered for the debug build, under HKEY_CURRENT_USER' ($register.ExitCode -eq 0 -and $command -eq "`"$exe`" `"%1`"" -and (Get-ItemProperty 'HKCU:\Software\Classes\.xnote').'(default)' -eq 'ExplorerNote.Note') "exit code $($register.ExitCode)"

$logStart = Get-LogLength
$hostStart = New-Object System.Diagnostics.ProcessStartInfo $exe
$hostStart.Arguments = '--background'
$hostStart.UseShellExecute = $false
$hostProcess = [System.Diagnostics.Process]::Start($hostStart)
Start-Sleep -Milliseconds 1500
# Windows' own answer to adding the icon, as the debug build logs it. The entry Windows keeps for the icon in the
# registry is noted too, but Windows writes it later, so its absence right after start proves nothing.
$trayAdded = (Get-LogSince $logStart | Where-Object { $_ -match 'tray icon added: True' }).Count -gt 0
$trayKey = Get-ChildItem 'HKCU:\Control Panel\NotifyIconSettings' -ErrorAction SilentlyContinue | Where-Object { (Get-ItemProperty $_.PSPath).ExecutablePath -ieq $exe }
Add-Result 'Background' 'Runs in the background with a tray icon' ((-not $hostProcess.HasExited) -and $trayAdded) "Windows accepted the icon: $trayAdded; its registry entry exists yet: $(if ($trayKey) { 'yes' } else { 'no' })"

$explorerWindows = @()
try {
    # Double-click, one note at a time, and outside changes.
    $groceries = Join-Path $folders.notes '#Groceries.xnote'
    Write-Note $groceries "Milk`r`nEggs"
    Start-Process $groceries
    $window = $null
    [void](Wait-Until { $script:window = Get-NoteWindows $hostProcess | Select-Object -First 1; $null -ne $script:window } 8000)
    Add-Result 'Double-click' 'Opening a note starts its window in the running app' ($null -ne $window -and $window.Current.Name -eq 'Groceries') "window: '$($window.Current.Name)'"
    Start-Sleep -Milliseconds 800

    Start-Process $groceries
    Start-Sleep -Milliseconds 1500
    $windows = Get-NoteWindows $hostProcess
    Add-Result 'One at a time' 'Opening the same note again keeps one window' ($windows.Count -eq 1) "$($windows.Count) note window(s); in front: $($N::GetForegroundWindow() -eq [IntPtr]$window.Current.NativeWindowHandle)"

    Rename-Item $groceries '#Shopping.xnote'
    $shopping = Join-Path $folders.notes '#Shopping.xnote'
    $followed = Wait-Until { (Get-Note).Current.Name -eq 'Shopping' } 3000
    Add-Result 'Outside change' 'Renamed elsewhere: the window follows the new name' $followed "window: '$((Get-Note).Current.Name)', title field: '$(Get-Text (Find-Part (Get-Note) 'NoteTitle'))'"

    Write-Note $shopping "Milk`r`nEggs`r`nButter"
    $reloaded = Wait-Until { (Get-Text (Find-Part (Get-Note) 'NoteBody')) -replace "`r`n", "`r" -eq "Milk`rEggs`rButter" } 3000
    Add-Result 'Outside change' 'Changed elsewhere with no edits here: the note reloads' $reloaded ("'" + (Show (Get-Text (Find-Part (Get-Note) 'NoteBody'))) + "'")

    Set-Text (Find-Part (Get-Note) 'NoteBody') 'Mine'
    Start-Sleep -Milliseconds 100
    Write-Note $shopping 'Theirs'
    $conflict = Join-Path $folders.notes '#Shopping (conflict).xnote'
    [void](Wait-Until { (Test-Path $conflict) -and (Read-Note $shopping) -eq 'Mine' } 4000)
    [void](Wait-Until { (Get-Status (Get-Note)) -like '*Another program changed*' } 2000)
    Add-Result 'Outside change' 'Changed elsewhere while edited here: both versions kept, and the note says where' ((Read-Note $shopping) -eq 'Mine' -and (Test-Path $conflict) -and (Read-Note $conflict) -eq 'Theirs' -and (Get-Status (Get-Note)) -like '*Another program changed*') "note: '$(Read-Note $shopping)', copy: '$(if (Test-Path $conflict) { Read-Note $conflict })', status: '$(Get-Status (Get-Note))'"

    Remove-Item $shopping
    $gone = Wait-Until { (Get-Status (Get-Note)) -like '*deleted or moved*' } 3000
    Add-Result 'Outside change' 'Deleted elsewhere: the text stays and the note says so' $gone "status: '$(Get-Status (Get-Note))'"
    Set-Text (Find-Part (Get-Note) 'NoteBody') 'Mine again'
    $back = Wait-Until { (Test-Path $shopping) -and (Read-Note $shopping) -eq 'Mine again' } 4000
    Add-Result 'Outside change' 'The next save puts the file back' $back "exists: $(Test-Path $shopping)"

    $other = Join-Path $folders.notes '#Other.xnote'
    Write-Note $other 'Other text'
    Start-Process $other
    $switched = Wait-Until { $w = Get-NoteWindows $hostProcess; $w.Count -eq 1 -and $w[0].Current.Name -eq 'Other' } 6000
    Add-Result 'One at a time' 'Opening another note saves and closes the first' ($switched -and (Read-Note $shopping) -eq 'Mine again') "windows: $((Get-NoteWindows $hostProcess | ForEach-Object { $_.Current.Name }) -join ', ')"

    $window = Get-NoteWindows $hostProcess | Select-Object -First 1
    $window.GetCurrentPattern([System.Windows.Automation.WindowPattern]::Pattern).Close()
    $closed = Wait-Until { (Get-NoteWindows $hostProcess).Count -eq 0 } 4000
    Add-Result 'Background' 'Closing the note leaves the app running for the hotkey' ($closed -and -not $hostProcess.HasExited) ''

    # Two File Explorer windows with two tabs each.
    $w1 = Open-Explorer $folders.a1; $explorerWindows += $w1
    $w1b = Add-Tab $w1 $folders.a2
    $w2 = Open-Explorer $folders.b1; $explorerWindows += $w2
    $w2b = Add-Tab $w2 $folders.b2

    Focus-Window $w2.Hwnd
    $active = $N::FirstTab($w2.Hwnd)
    Add-Result 'Hotkey' 'Held while File Explorer is the active window' ($N::GetForegroundWindow() -eq $w2.Hwnd -and (Wait-Until { -not (Test-HotkeyFree) } 1000)) "foreground is the second window: $($N::GetForegroundWindow() -eq $w2.Hwnd), its active tab is the second tab: $($active -eq $w2b.Tab)"

    $mark = Get-LogLength
    [void](Invoke-App '--new-note')
    $placeholder = Join-Path $folders.b2 '#New Note.xnote'
    [void](Wait-Until { Test-Path $placeholder } 3000)
    $box = [IntPtr]::Zero
    [void](Wait-Until { $script:box = $N::RenameBox($w2b.Tab); $script:box -ne [IntPtr]::Zero } 4000)
    Add-Result 'New note' 'Lands in the active tab of the active window, and nowhere else' ((New-NoteFiles) -join ' | ' -eq 'b2\#New Note.xnote') ((New-NoteFiles) -join ' | ')
    Add-Result 'New note' 'Its name is open for typing in that tab' ($box -ne [IntPtr]::Zero) ((Get-LogSince $mark | Where-Object { $_ -match 'rename' }) -join ' ')

    if ($box -ne [IntPtr]::Zero) {
        [void]$N::SendMessageW($box, 0x000C, [IntPtr]::Zero, 'Groceries')
        [void]$N::PostMessageW($box, 0x0100, [IntPtr]0x0D, [IntPtr]::Zero)
        [void]$N::PostMessageW($box, 0x0101, [IntPtr]0x0D, [IntPtr]::Zero)
    }
    $prefixed = Join-Path $folders.b2 '#Groceries.xnote'
    # File Explorer's own message, "The file or folder does not exist.", or any other dialog of File Explorer's, must
    # not appear from the title until three seconds after the prefix is back (PLAN.md section 5.7).
    $dialogs = @()
    $watch = [System.Diagnostics.Stopwatch]::StartNew()
    $backAt = $null
    while ($watch.ElapsedMilliseconds -lt 8000 -and ($null -eq $backAt -or $watch.ElapsedMilliseconds - $backAt -lt 3000)) {
        foreach ($d in Get-ExplorerDialogs) {
            $dialogs += $d.Current.Name
            try { $d.GetCurrentPattern([System.Windows.Automation.WindowPattern]::Pattern).Close() } catch { }
        }
        if ($null -eq $backAt -and (Test-Path $prefixed) -and -not (Test-Path (Join-Path $folders.b2 'Groceries.xnote'))) { $backAt = $watch.ElapsedMilliseconds }
        Start-Sleep -Milliseconds 50
    }
    $returned = $null -ne $backAt
    Remove-Item $prefixed -ErrorAction SilentlyContinue
    Add-Result 'New note' 'Typing a title replaces the prefix, and the prefix comes back with no dialog' ($returned -and $dialogs.Count -eq 0) "$((Get-ChildItem $folders.b2 -Name) -join ' | '); dialogs: $(if ($dialogs.Count) { $dialogs -join ', ' } else { 'none' })"

    Focus-Window $w1.Hwnd
    $mark = Get-LogLength
    [void](Invoke-App '--new-note')
    $placeholder = Join-Path $folders.a2 '#New Note.xnote'
    [void](Wait-Until { Test-Path $placeholder } 3000)
    [void](Wait-Until { $script:box = $N::RenameBox($w1b.Tab); $script:box -ne [IntPtr]::Zero } 4000)
    if ($box -ne [IntPtr]::Zero) {
        [void]$N::PostMessageW($box, 0x0100, [IntPtr]0x1B, [IntPtr]::Zero)
        [void]$N::PostMessageW($box, 0x0101, [IntPtr]0x1B, [IntPtr]::Zero)
    }
    Start-Sleep -Milliseconds 1200
    Add-Result 'New note' 'In the other window it lands in that window''s active tab; Esc keeps the placeholder with its prefix' ((Test-Path $placeholder) -and ((New-NoteFiles) -join ' | ') -eq 'a2\#New Note.xnote') (((New-NoteFiles) -join ' | ') + ' ' + ((Get-LogSince $mark | Where-Object { $_ -match 'no view|notice|created' }) -join ' '))

    # Another program in front: the app lets go of the keys. A note window is used as that program, since a script
    # in the background cannot bring a window of its own forward, and a note opened through the shell may come forward.
    $other = Join-Path $folders.notes '#Other.xnote'
    Start-Process $other
    $note = $null
    [void](Wait-Until { $script:note = Get-NoteWindows $hostProcess | Select-Object -First 1; $null -ne $script:note } 6000)
    if ($note) { (Find-Part $note 'NoteBody').SetFocus() }
    $noteHwnd = if ($note) { [IntPtr]$note.Current.NativeWindowHandle } else { [IntPtr]::Zero }
    [void](Wait-Until { $N::GetForegroundWindow() -eq $noteHwnd } 3000)
    $released = Wait-Until { Test-HotkeyFree } 2000
    # Whatever is in front, a note or a program someone else brought forward meanwhile, it must not be File Explorer,
    # and the keys must be free.
    $frontClass = $N::ClassName($N::GetForegroundWindow())
    Add-Result 'Hotkey' 'Released while another program is active, so the keys reach it' (($frontClass -notin 'CabinetWClass', 'Progman', 'WorkerW') -and $released) "in front: $(if ($N::GetForegroundWindow() -eq $noteHwnd) { 'a note window' } else { 'another program, class ' + $frontClass })"
    if ($note) { $note.GetCurrentPattern([System.Windows.Automation.WindowPattern]::Pattern).Close() }
    [void](Wait-Until { (Get-NoteWindows $hostProcess).Count -eq 0 } 4000)

    # Places that cannot hold a note.
    $user = [System.Security.Principal.WindowsIdentity]::GetCurrent().User
    $deny = New-Object System.Security.AccessControl.FileSystemAccessRule ($user, [System.Security.AccessControl.FileSystemRights]'CreateFiles, CreateDirectories', [System.Security.AccessControl.AccessControlType]::Deny)
    $acl = Get-Acl $folders.locked; $acl.AddAccessRule($deny); Set-Acl $folders.locked $acl
    try {
        $w1b.Window.Navigate2($folders.locked)
        [void](Wait-Until { (Get-Views | Where-Object { $_.Tab -eq $w1b.Tab }).Path -ieq $folders.locked } 5000)
        Focus-Window $w1.Hwnd
        $before = @(New-NoteFiles); $mark = Get-LogLength
        [void](Invoke-App '--new-note')
        Start-Sleep -Milliseconds 1500
        $notice = (Get-LogSince $mark | Where-Object { $_ -match 'notice:' }) -join ' '
        Add-Result 'Places' 'A folder that cannot be written to: no file anywhere, and a notification says why' ((@(New-NoteFiles).Count -eq $before.Count) -and @(Get-ChildItem $folders.locked).Count -eq 0 -and $notice -match 'No note was added') $notice
    }
    finally { $acl = Get-Acl $folders.locked; [void]$acl.RemoveAccessRule($deny); Set-Acl $folders.locked $acl }

    foreach ($place in @(
        @{ Name = 'This PC'; Target = 'shell:::{20D04FE0-3AEA-1069-A2D8-08002B30309D}'; Expect = 'Open a folder first' },
        @{ Name = 'A zip folder'; Target = $zip; Expect = 'Zip folders' })) {
        $w1b.Window.Navigate2($place.Target)
        Start-Sleep -Milliseconds 2000
        Focus-Window $w1.Hwnd
        $before = @(New-NoteFiles); $mark = Get-LogLength
        [void](Invoke-App '--new-note')
        Start-Sleep -Milliseconds 1500
        $notice = (Get-LogSince $mark | Where-Object { $_ -match 'notice:' }) -join ' '
        $path = (Get-Views | Where-Object { $_.Tab -eq $w1b.Tab }).Path
        Add-Result 'Places' "$($place.Name): no file anywhere, and a notification says why" ((@(New-NoteFiles).Count -eq $before.Count) -and $notice -match $place.Expect) "tab shows '$(if ($path -like "$repo*") { Split-Path $path -Leaf } else { $path })'; $notice"
    }
    Add-Result 'Places' 'The zip file is unchanged' ((Get-FileHash $zip).Hash -eq $zipHash -and @((New-Object -ComObject Shell.Application).NameSpace($zip).Items()).Count -eq 1) ''

    # The prefix and the hotkey come from the settings file, read again when it changes.
    $mark = Get-LogLength
    Write-Note $settingsFile ("{`r`n  `"prefix`": `"!`",`r`n  `"hotkey`": `"Ctrl+Shift+Alt+J`",`r`n  `"startWithWindows`": true`r`n}")
    $read = Wait-Until { (Get-LogSince $mark) -match "settings read: prefix '!', hotkey Ctrl\+Shift\+Alt\+J" } 4000
    Add-Result 'Settings' 'A change to the settings file is read while the app runs' $read ((Get-LogSince $mark | Where-Object { $_ -match 'settings read' }) -join ' ')

    $errand = Join-Path $folders.notes '!Errand.xnote'
    Write-Note $errand 'Post office'
    Start-Process $errand
    $titled = Wait-Until { $n = Get-Note; $n -and $n.Current.Name -eq 'Errand' } 6000
    Add-Result 'Settings' 'The prefix from the settings file is the one taken off a note''s name' $titled "window: '$((Get-Note).Current.Name)'"
    if (Get-Note) { (Get-Note).GetCurrentPattern([System.Windows.Automation.WindowPattern]::Pattern).Close() }
    [void](Wait-Until { (Get-NoteWindows $hostProcess).Count -eq 0 } 4000)

    # A window File Explorer has just opened comes to the front by itself; an existing one may not, from a script.
    $w3 = Open-Explorer $folders.b1; $explorerWindows += $w3
    [void](Wait-Until { $N::GetForegroundWindow() -eq $w3.Hwnd } 3000)
    $front = $N::GetForegroundWindow() -eq $w3.Hwnd
    $held = Wait-Until { -not (Test-HotkeyFree 'J') } 2000
    Add-Result 'Settings' 'The hotkey from the settings file is the one held in File Explorer, and the old one is let go' ($front -and $held -and (Test-HotkeyFree 'N')) "File Explorer in front: $front; Ctrl+Shift+Alt+J held: $held; Ctrl+Shift+Alt+N free: $(Test-HotkeyFree 'N')"
}
finally {
    if ($null -ne $settingsBytes) { [System.IO.File]::WriteAllBytes($settingsFile, $settingsBytes) }
    # Each tab is its own window object, so every tab of the windows opened here is closed.
    $opened = @($explorerWindows | ForEach-Object { $_.Hwnd })
    foreach ($pass in 1..3) { foreach ($v in @(Get-Views | Where-Object { $opened -contains $_.Hwnd })) { try { $v.Window.Quit() } catch { } }; Start-Sleep -Milliseconds 500 }
    $quit = Invoke-App '--quit'
    $ended = $hostProcess.WaitForExit(8000)
    if (-not $ended) { $hostProcess.Kill() }
}
Add-Result 'Background' '--quit ends the running app cleanly' ($ended -and $hostProcess.ExitCode -eq 0) "exit code $(if ($ended) { $hostProcess.ExitCode })"
$newNotificationKeys = @(Get-ChildItem 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings' -ErrorAction SilentlyContinue | ForEach-Object { $_.PSChildName } | Where-Object { $notificationKeys -notcontains $_ })

Start-Sleep -Milliseconds 800
Remove-Item $scratch -Recurse -Force
$passed = @($results | Where-Object Result -eq 'passed').Count
$lines = @(
    '# File Explorer checks',
    '',
    "Run on $(Get-Date -Format 'yyyy-MM-dd HH:mm') by Run-ExplorerChecks.ps1: $passed of $($results.Count) passed. No keystrokes or mouse input were simulated. $(if ($installedCopy.TypeWasInstalled) { 'The note file type went back to the installed copy afterward.' } else { 'The note file type stays registered for the debug build.' })",
    '',
    '| Area | Check | Result | Detail |',
    '| --- | --- | --- | --- |'
) + ($results | ForEach-Object { "| $($_.Area) | $($_.Check) | $($_.Result) | $($_.Detail -replace '\|', '/') |" }) + @(
    '',
    "Notification settings keys Windows added during the run: $(if ($newNotificationKeys.Count) { $newNotificationKeys -join ', ' } else { 'none' })."
)
[System.IO.File]::WriteAllLines((Join-Path $PSScriptRoot 'explorer-result.md'), $lines, $utf8)
Restore-InstalledCopy $installedCopy
"$passed of $($results.Count) passed"
