# The version, read where people see it: the installed program's product version, the Installed apps entry, and the
# About box from the tray menu; and the log's start line, which carries the commit apart from the version.
# The tray menu is opened with the message Windows sends the app when its icon is selected. $Times is not used.

. (Join-Path $PSScriptRoot 'Repro.ps1')
$expected = '1.0.0-alpha.0.0.1'
Disable-SmartAppControl
Set-DetailedLog
$app = Install-App
Add-Result 'Setup' 'Installed with --install --quiet, and running' ($null -ne $app) ''
[void](Request-Host 'minimized')
Start-Sleep -Seconds 3

# ----- The program's version resource -----
$v = [System.Diagnostics.FileVersionInfo]::GetVersionInfo($InstalledExe)
Add-Result 'Version' "The installed program's product version" ($v.ProductVersion -eq $expected) "product version '$($v.ProductVersion)'; file version '$($v.FileVersion)'; the numeric file version Windows keeps: $($v.FileMajorPart).$($v.FileMinorPart).$($v.FileBuildPart).$($v.FilePrivatePart)"

# ----- Installed apps: the entry's value, then the Settings page itself -----
$entry = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\ExplorerNote'
Add-Result 'Version' 'The Installed apps entry' ($entry.DisplayVersion -eq $expected) "DisplayName '$($entry.DisplayName)', DisplayVersion '$($entry.DisplayVersion)'"
try {
    Start-Process 'ms-settings:appsfeatures'
    $script:found = $null
    $byName = New-Object System.Windows.Automation.PropertyCondition ($Auto::NameProperty, $expected)
    $seen = Wait-Until {
        $settings = @($Auto::RootElement.FindAll($Tree::Children, [System.Windows.Automation.Condition]::TrueCondition) | Where-Object { $_.Current.Name -eq 'Settings' }) | Select-Object -First 1
        if ($settings) { $script:found = $settings.FindFirst($Tree::Descendants, $byName) }
        $null -ne $script:found
    } 30000
    # The page marks its dates with invisible direction characters; only plain characters go into the results.
    $around = if ($script:found) { $parent = [System.Windows.Automation.TreeWalker]::ControlViewWalker.GetParent($script:found); (@($parent.FindAll($Tree::Descendants, [System.Windows.Automation.Condition]::TrueCondition) | ForEach-Object { $_.Current.Name -replace '[^\x20-\x7E]', '' } | Where-Object { $_ } | Select-Object -Unique)) -join ' / ' } else { '' }
    Add-Result 'Version' "The Settings app's Installed apps page" $(if ($seen) { $true } else { $null }) $(if ($seen) { "shows '$expected' with: $around" } else { 'the page could not be read within 30 seconds' })
}
catch { Add-Result 'Version' "The Settings app's Installed apps page" $null $_.Exception.Message }

# ----- About, from the tray menu -----
try {
    # [NullString]::Value, not $null, which PowerShell would pass as an empty title.
    $hostWindow = $M::FindWindowW('ExplorerNote.Host', [NullString]::Value)
    $mark = Get-LogMark
    $tries = @()
    $script:menu = [IntPtr]::Zero
    # The two tray events the app opens its menu on: a right-click (WM_CONTEXTMENU) and a selection (NIN_SELECT).
    foreach ($trayEvent in 0x007B, 0x0400) {
        $posted = $M::PostMessageW($hostWindow, 0x8001, [IntPtr]::Zero, [IntPtr]$trayEvent)
        $shown = Wait-Until { $script:menu = @($N::TopWindows() | Where-Object { $N::ClassName($_) -eq '#32768' -and $N::IsWindowVisible($_) }) | Select-Object -First 1; $null -ne $script:menu } 4000
        $tries += "event 0x{0:X}: posted {1}, a menu {2}" -f $trayEvent, $posted, $shown
        if ($shown) { break }
    }
    if (-not $script:menu) {
        # The keyboard way to the notification area: Win+B, then the arrow keys to the app's icon, and its menu key.
        [void](Send-Keys ([uint16[]]@($VkLWin)) ([uint16]0x42))
        Start-Sleep -Milliseconds 800
        for ($i = 0; $i -lt 12 -and -not $script:menu; $i++) {
            $focused = [System.Windows.Automation.AutomationElement]::FocusedElement
            if ($focused.Current.Name -match 'Explorer Note') { [void](Send-Keys $NoMods ([uint16]0x5D)); [void](Wait-Until { $script:menu = @($N::TopWindows() | Where-Object { $N::ClassName($_) -eq '#32768' -and $N::IsWindowVisible($_) }) | Select-Object -First 1; $null -ne $script:menu } 3000); break }
            [void](Send-Keys $NoMods ([uint16]0x27))
            Start-Sleep -Milliseconds 300
        }
        $tries += "the keyboard: last focused '$($focused.Current.Name)', a menu $($null -ne $script:menu)"
    }
    if (-not $script:menu) { throw "no menu opened: host window 0x$('{0:X}' -f [int64]$hostWindow); $($tries -join '; '); log: $((Get-LogSince $mark) -join ' / ')" }
    $items = @($Auto::FromHandle([IntPtr]$script:menu).FindAll($Tree::Descendants, (New-Object System.Windows.Automation.PropertyCondition ($Auto::ControlTypeProperty, [System.Windows.Automation.ControlType]::MenuItem))))
    $all = @($Auto::FromHandle([IntPtr]$script:menu).FindAll($Tree::Descendants, [System.Windows.Automation.Condition]::TrueCondition))
    $names = "menu items: $(($items | ForEach-Object { $_.Current.Name }) -join ', '); all elements: $(($all | ForEach-Object { "$($_.Current.ControlType.ProgrammaticName -replace 'ControlType\.', '') '$($_.Current.Name)'" }) -join ', ')"
    $about = @($items) + @($all) | Where-Object { $_.Current.Name -eq 'About' } | Select-Object -First 1
    if (-not $about) {
        $isAbout = New-Object System.Windows.Automation.AndCondition (New-Object System.Windows.Automation.PropertyCondition ($Auto::NameProperty, 'About')), (New-Object System.Windows.Automation.PropertyCondition ($Auto::ControlTypeProperty, [System.Windows.Automation.ControlType]::MenuItem))
        $about = $Auto::RootElement.FindFirst($Tree::Descendants, $isAbout)
    }
    $how = ''
    if ($about -and -not $about.Current.BoundingRectangle.IsEmpty) {
        $r2 = $about.Current.BoundingRectangle
        [void](Invoke-Click ($r2.X + $r2.Width / 2) ($r2.Y + $r2.Height / 2))
        $how = 'About clicked'
    }
    else {
        # The menu's own keys: About is the third item.
        foreach ($k in 1..3) { [void](Send-Keys $NoMods $VkDown) }
        [void](Send-Keys $NoMods $VkEnter)
        $how = 'About chosen with the arrow keys'
    }
    $names = "$how; $names"
    $script:box = $null
    [void](Wait-Until { $script:box = @($N::TopWindows() | Where-Object { $N::ClassName($_) -eq '#32770' -and $N::IsWindowVisible($_) -and (Get-Process -Id $N::ProcessOf($_) -ErrorAction SilentlyContinue).ProcessName -eq 'ExplorerNote' }) | Select-Object -First 1; $null -ne $script:box } 5000)
    $text = if ($script:box) { (@($Auto::FromHandle([IntPtr]$script:box).FindAll($Tree::Descendants, [System.Windows.Automation.Condition]::TrueCondition) | ForEach-Object { $_.Current.Name } | Where-Object { $_ })) -join ' / ' } else { 'no About box' }
    if ($script:box) { [void](Set-Front ([IntPtr]$script:box)); [void](Send-Keys $NoMods $VkEnter) }
    Add-Result 'Version' 'About, from the tray menu' ($text -match "Explorer Note $([regex]::Escape($expected))(\s|$)") "$($tries -join '; '); menu: $names; About says: $text"
}
catch { Add-Result 'Version' 'About, from the tray menu' $false $_.Exception.Message }

# ----- The log -----
$start = (Get-LogSince 0 'start:') -join ' / '
Add-Result 'Version' "The log's start line: the version, and the commit on its own" ($start -match "start: Explorer Note $([regex]::Escape($expected)), commit [0-9a-f]{40},") $start
$errors = @(Get-LogSince 0 | Where-Object { $_ -cmatch ' ERROR ' })
Add-Result 'Setup' 'No error line in the log' ($errors.Count -eq 0) "$($errors.Count) error lines"
