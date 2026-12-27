# Experiment A: find the active tab's folder, create a note there, start rename mode, detect how the rename ended.
# Needs Register.ps1 from experiment B to have run, so .xnote has a hidden extension.
# Opens two Explorer windows with two tabs each on scratch folders under
# %LOCALAPPDATA%\Temp\ExplorerNoteExperiments (listed in PLAN.md section 6) and closes them at the end.
# Keyboard input goes to those windows while this runs. Do not type until it finishes.

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\shared\ExplorerInterop.ps1')
Add-Type -AssemblyName System.Windows.Forms

$log = New-Object System.Collections.Generic.List[string]
function Log([string]$s) { $script:log.Add($s); Write-Host $s }

$root = Join-Path $env:LOCALAPPDATA 'Temp\ExplorerNoteExperiments'
$folders = @{}
foreach ($n in 'rename-a', 'rename-b', 'sort', 'preview', 'readonly') {
    $folders[$n] = Join-Path $root $n
    New-Item -ItemType Directory -Force $folders[$n] | Out-Null
}
Get-ChildItem $folders['rename-a'] -Force | Remove-Item -Force
Get-ChildItem $folders['rename-b'] -Force | Remove-Item -Force

Log "Apartment: $([System.Threading.Thread]::CurrentThread.ApartmentState)"
Close-ExplorerViewsUnder $root
Start-Sleep -Milliseconds 800

function Add-Tab($viewInfo, [string]$path) {
    [ExplorerNoteExperiments.Native]::BringToFront($viewInfo.Hwnd) | Out-Null
    Start-Sleep -Milliseconds 500
    [System.Windows.Forms.SendKeys]::SendWait('^t')
    Start-Sleep -Milliseconds 1200
    [System.Windows.Forms.SendKeys]::SendWait('^l')
    Start-Sleep -Milliseconds 400
    [System.Windows.Forms.SendKeys]::SendWait($path + '{ENTER}')
    $deadline = (Get-Date).AddSeconds(10)
    while ((Get-Date) -lt $deadline) {
        Start-Sleep -Milliseconds 300
        $hit = Get-ExplorerViews | Where-Object { $_.Hwnd -eq $viewInfo.Hwnd -and $_.Path -and $_.Path.TrimEnd('\') -ieq $path.TrimEnd('\') }
        if ($hit) { return $hit }
    }
    throw "Tab on $path did not appear"
}

function Get-ActiveTab {
    $fg = [ExplorerNoteExperiments.Native]::GetForegroundWindow()
    $top = [ExplorerNoteExperiments.Native]::GetAncestor($fg, 2)
    $all = @(Get-ExplorerViews)
    $inWindow = @($all | Where-Object { $_.Hwnd -eq $top })
    [pscustomobject]@{
        ForegroundHwnd = $top
        IsExplorerWindow = ($inWindow.Count -gt 0)
        TabsInWindow = $inWindow.Count
        VisibleTabs = @($inWindow | Where-Object { $_.TabVisible })
    }
}

function Describe-Active {
    $a = Get-ActiveTab
    $vis = ($a.VisibleTabs | ForEach-Object { "$($_.Path) [tab hwnd $($_.TabHwnd)]" }) -join ', '
    "foreground=$($a.ForegroundHwnd) explorer=$($a.IsExplorerWindow) tabsInWindow=$($a.TabsInWindow) visibleTab(s)=$vis"
}

function Count-EditBoxes([IntPtr]$tabHwnd) { @([ExplorerNoteExperiments.Native]::FindChildrenByClass($tabHwnd, 'Edit')).Count }

# 1. Two windows, two tabs each.
$w1t1 = Open-ExplorerOn $folders['rename-a']
Start-Sleep -Milliseconds 1200
$w1t2 = Add-Tab $w1t1 $folders['rename-b']
$w2t1 = Open-ExplorerOn $folders['sort']
Start-Sleep -Milliseconds 1200
$w2t2 = Add-Tab $w2t1 $folders['preview']
Log 'All views now:'
Get-ExplorerViews | Where-Object { $_.Path -like "$root*" } | ForEach-Object { Log ("  window {0} tab {1} visible={2} path={3}" -f $_.Hwnd, $_.TabHwnd, $_.TabVisible, $_.Path) }

# 2. Which tab is active? Window 2 was used last and its second tab is on top.
Log "Active after opening: $(Describe-Active)"
[ExplorerNoteExperiments.Native]::BringToFront($w1t1.Hwnd) | Out-Null; Start-Sleep -Milliseconds 600
Log "Active after bringing window 1 to front: $(Describe-Active)"
[System.Windows.Forms.SendKeys]::SendWait('^{TAB}'); Start-Sleep -Milliseconds 800
Log "Active after Ctrl+Tab in window 1: $(Describe-Active)"

# 3. First way: create the file ourselves and ask the view to edit its name.
$active = (Get-ActiveTab).VisibleTabs | Select-Object -First 1
$targetFolder = $active.Path
Log "Creating the note in the active tab's folder: $targetFolder"
$watcher = New-Object System.IO.FileSystemWatcher $targetFolder, '*.xnote'
$watcher.EnableRaisingEvents = $true
$events = New-Object System.Collections.ArrayList
$sub1 = Register-ObjectEvent $watcher Renamed -Action { $null = $Event.MessageData.Add("renamed: $($Event.SourceEventArgs.OldName) -> $($Event.SourceEventArgs.Name)") } -MessageData $events
$sub2 = Register-ObjectEvent $watcher Created -Action { $null = $Event.MessageData.Add("created: $($Event.SourceEventArgs.Name)") } -MessageData $events

$placeholder = '#New Note.xnote'
$sw = [System.Diagnostics.Stopwatch]::StartNew()
[System.IO.File]::WriteAllBytes((Join-Path $targetFolder $placeholder), [byte[]]@())
$hr = 1; $tries = 0
while ($hr -ne 0 -and $sw.ElapsedMilliseconds -lt 5000) {
    $tries++
    $hr = [ExplorerNoteExperiments.Native]::SelectItemForEdit($active.Window, $placeholder, $true)
    if ($hr -ne 0) { Start-Sleep -Milliseconds 50 }
}
$appeared = $sw.ElapsedMilliseconds
Log "SelectItem with SVSI_EDIT returned hr=0x$($hr.ToString('X8')) after $appeared ms and $tries attempt(s)"
Start-Sleep -Milliseconds 500
$edits = Count-EditBoxes $active.TabHwnd
Log "Edit boxes inside the tab window while renaming: $edits"
Save-WindowScreenshot $active.Hwnd (Join-Path $PSScriptRoot 'rename-mode.png')

# Type a title and press Enter, as a user would.
[System.Windows.Forms.SendKeys]::SendWait('Groceries{ENTER}')
$deadline = (Get-Date).AddSeconds(5)
while ((Get-Date) -lt $deadline -and (Count-EditBoxes $active.TabHwnd) -gt 0) { Start-Sleep -Milliseconds 50 }
Start-Sleep -Milliseconds 500
Log "Edit boxes after Enter: $(Count-EditBoxes $active.TabHwnd)"
Log "Files now: $((Get-ChildItem $targetFolder -Force | ForEach-Object { $_.Name }) -join '; ')"
Log "Watcher events: $($events -join ' | ')"
$renamed = Get-ChildItem $targetFolder -Filter '*.xnote' | Where-Object { $_.Name -ne $placeholder } | Select-Object -First 1
if ($renamed) {
    $withPrefix = '#' + $renamed.Name
    Rename-Item $renamed.FullName $withPrefix
    Start-Sleep -Milliseconds 600
    Log "Prefix added back: $withPrefix. View shows: $((Get-ViewItemsInOrder $active | ForEach-Object { $_.Display }) -join '; ')"
}

# 4. Cancelled rename.
$events.Clear()
$placeholder2 = '#New Note 2.xnote'
[System.IO.File]::WriteAllBytes((Join-Path $targetFolder $placeholder2), [byte[]]@())
$sw.Restart(); $hr = 1
while ($hr -ne 0 -and $sw.ElapsedMilliseconds -lt 5000) { $hr = [ExplorerNoteExperiments.Native]::SelectItemForEdit($active.Window, $placeholder2, $true); if ($hr -ne 0) { Start-Sleep -Milliseconds 50 } }
Start-Sleep -Milliseconds 500
Log "Second note: edit boxes while renaming: $(Count-EditBoxes $active.TabHwnd) (hr=0x$($hr.ToString('X8')), $($sw.ElapsedMilliseconds) ms)"
[System.Windows.Forms.SendKeys]::SendWait('Half typed{ESC}')
Start-Sleep -Milliseconds 800
Log "After Esc: edit boxes=$(Count-EditBoxes $active.TabHwnd); files: $((Get-ChildItem $targetFolder -Force | ForEach-Object { $_.Name }) -join '; '); events: $($events -join ' | ')"

# 5. Enter with nothing typed.
$events.Clear()
$placeholder3 = '#New Note 3.xnote'
[System.IO.File]::WriteAllBytes((Join-Path $targetFolder $placeholder3), [byte[]]@())
$sw.Restart(); $hr = 1
while ($hr -ne 0 -and $sw.ElapsedMilliseconds -lt 5000) { $hr = [ExplorerNoteExperiments.Native]::SelectItemForEdit($active.Window, $placeholder3, $true); if ($hr -ne 0) { Start-Sleep -Milliseconds 50 } }
Start-Sleep -Milliseconds 500
[System.Windows.Forms.SendKeys]::SendWait('{ENTER}')
Start-Sleep -Milliseconds 800
Log "Enter with nothing typed: edit boxes=$(Count-EditBoxes $active.TabHwnd); files: $((Get-ChildItem $targetFolder -Force | ForEach-Object { $_.Name }) -join '; '); events: $($events -join ' | ')"

# 6. Does SVSI_EDIT work when the Explorer window is not in front?
$events.Clear()
$placeholder4 = '#New Note 4.xnote'
$other = $w2t2
[ExplorerNoteExperiments.Native]::BringToFront($other.Hwnd) | Out-Null; Start-Sleep -Milliseconds 600
[System.IO.File]::WriteAllBytes((Join-Path $targetFolder $placeholder4), [byte[]]@())
$sw.Restart(); $hr = 1
while ($hr -ne 0 -and $sw.ElapsedMilliseconds -lt 5000) { $hr = [ExplorerNoteExperiments.Native]::SelectItemForEdit($active.Window, $placeholder4, $true); if ($hr -ne 0) { Start-Sleep -Milliseconds 50 } }
Start-Sleep -Milliseconds 500
Log "Window 1 in the background: hr=0x$($hr.ToString('X8')), edit boxes in its tab=$(Count-EditBoxes $active.TabHwnd), foreground is now $(Describe-Active)"
[System.Windows.Forms.SendKeys]::SendWait('{ESC}'); Start-Sleep -Milliseconds 400
[ExplorerNoteExperiments.Native]::BringToFront($active.Hwnd) | Out-Null; Start-Sleep -Milliseconds 600
if ((Count-EditBoxes $active.TabHwnd) -gt 0) { [System.Windows.Forms.SendKeys]::SendWait('{ESC}'); Start-Sleep -Milliseconds 400 }

# 7. Second way: Windows' own New menu entry for the type.
$events.Clear()
foreach ($withSite in $true, $false) {
    $before = @(Get-ChildItem $targetFolder -Force | ForEach-Object { $_.Name })
    $sw.Restart()
    $r = [ExplorerNoteExperiments.Native]::InvokeNewMenuEntry($active.Window, $targetFolder, 'Explorer Note (experiment)', $withSite)
    $r | ForEach-Object { Log "  NewMenu(site=$withSite): $_" }
    Start-Sleep -Milliseconds 1200
    $after = @(Get-ChildItem $targetFolder -Force | ForEach-Object { $_.Name })
    $new = @($after | Where-Object { $before -notcontains $_ })
    Log "  NewMenu(site=$withSite): new files: $($new -join '; '); edit boxes=$(Count-EditBoxes $active.TabHwnd); events: $($events -join ' | ')"
    if ((Count-EditBoxes $active.TabHwnd) -gt 0) { [System.Windows.Forms.SendKeys]::SendWait('{ESC}'); Start-Sleep -Milliseconds 500 }
    $events.Clear()
}

Unregister-Event $sub1.Name; Unregister-Event $sub2.Name; $watcher.Dispose()

# 8. The desktop: can its view be found the same way? No file is created there.
$shell = New-Object -ComObject Shell.Application
$desktopHwnd = 0
try {
    $dv = $shell.Windows().FindWindowSW($null, $null, 8, [ref]$desktopHwnd, 1)
    if ($dv) { Log "Desktop view found: hwnd=$desktopHwnd path=$($dv.Document.Folder.Self.Path) isFileSystem=$($dv.Document.Folder.Self.IsFileSystem)" } else { Log 'Desktop view: FindWindowSW returned nothing' }
} catch { Log "Desktop view: $($_.Exception.Message)" }

# 9. This PC in a tab: what does the view report?
[ExplorerNoteExperiments.Native]::BringToFront($w2t2.Hwnd) | Out-Null; Start-Sleep -Milliseconds 500
[System.Windows.Forms.SendKeys]::SendWait('^l'); Start-Sleep -Milliseconds 400
[System.Windows.Forms.SendKeys]::SendWait('shell:MyComputerFolder{ENTER}'); Start-Sleep -Milliseconds 1500
$pc = Get-ExplorerViews | Where-Object { $_.Hwnd -eq $w2t2.Hwnd -and $_.TabVisible } | Select-Object -First 1
try {
    $self = $pc.Window.Document.Folder.Self
    Log "This PC tab: Path='$($self.Path)' IsFileSystem=$($self.IsFileSystem) IsFolder=$($self.IsFolder) Name='$($self.Name)' LocationURL='$($pc.Window.LocationURL)'"
} catch { Log "This PC tab: $($_.Exception.Message)" }

# 10. A folder that cannot be written to.
$ro = $folders['readonly']
& icacls $ro /deny "$($env:USERNAME):(WD,AD)" | Out-Null
try {
    [System.IO.File]::WriteAllBytes((Join-Path $ro '#New Note.xnote'), [byte[]]@())
    Log 'Read-only folder: the write unexpectedly succeeded'
} catch { Log "Read-only folder: $($_.Exception.GetBaseException().GetType().Name): $($_.Exception.GetBaseException().Message)" }
& icacls $ro /remove:d $env:USERNAME | Out-Null
Log "Read-only folder contents afterward: '$((Get-ChildItem $ro -Force | ForEach-Object { $_.Name }) -join '; ')'"

Close-ExplorerViewsUnder $root
$lines = @('# Experiment A result', '', "Run on $(Get-Date -Format 'yyyy-MM-dd HH:mm').", '', '```text') + @($log) + @('```')
$lines = $lines | ForEach-Object { $_.Replace($env:USERPROFILE, '%USERPROFILE%') }
[System.IO.File]::WriteAllLines((Join-Path $PSScriptRoot 'result.md'), $lines, (New-Object System.Text.UTF8Encoding $false))
