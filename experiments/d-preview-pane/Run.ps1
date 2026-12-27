# Experiment D: does Explorer's preview pane show a .xnote body through Windows' own text previewer?
# Needs Register.ps1 from experiment B (.xnote has PerceivedType=text). Scratch folder:
# %LOCALAPPDATA%\Temp\ExplorerNoteExperiments\preview. Opens one Explorer window there and closes it.
# Proof of which handler drew the pane: the association query, the process that owns the previewer window,
# and the text read back from that window, compared with the file.

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\shared\ExplorerInterop.ps1')
Add-Type -AssemblyName System.Drawing
$Nat = [ExplorerNoteExperiments.Native]
$log = New-Object System.Collections.Generic.List[string]
function Log([string]$s) { $script:log.Add($s); Write-Host $s }

$root = Join-Path $env:LOCALAPPDATA 'Temp\ExplorerNoteExperiments'
$fp = Join-Path $root 'preview'
New-Item -ItemType Directory -Force $fp | Out-Null
Get-ChildItem $fp -Force | Remove-Item -Force
$previousForeground = $Nat::GetForegroundWindow()
Close-ExplorerViewsUnder $root; Start-Sleep -Milliseconds 500

$utf8 = New-Object System.Text.UTF8Encoding $false
$utf8bom = New-Object System.Text.UTF8Encoding $true
$cases = [ordered]@{
    '#Empty.xnote'     = @{ Text = ''; Enc = $utf8 }
    '#Accents.xnote'   = @{ Text = "Cafe with accents: Café, naïve, Zürich, São Paulo, Ærø, señor, Straße, cœur.`r`nSecond line."; Enc = $utf8 }
    '#Emoji.xnote'     = @{ Text = "Groceries 🛒`r`n🍎 apples`r`n🥦 broccoli`r`n✅ done 🎉"; Enc = $utf8 }
    '#Long line.xnote' = @{ Text = ('word ' * 400).Trim(); Enc = $utf8 }
    '#Long note.xnote' = @{ Text = ((1..400 | ForEach-Object { "Line $_ of a long note." }) -join "`r`n"); Enc = $utf8 }
    '#With BOM.xnote'  = @{ Text = "Starts with a byte order mark. Café 🛒"; Enc = $utf8bom }
    '#LF only.xnote'   = @{ Text = "First line`nSecond line`nThird line"; Enc = $utf8 }
    '#CRLF.xnote'      = @{ Text = "First line`r`nSecond line`r`nThird line"; Enc = $utf8 }
}
foreach ($name in $cases.Keys) { [System.IO.File]::WriteAllText((Join-Path $fp $name), $cases[$name].Text, $cases[$name].Enc) }
[System.IO.File]::WriteAllText((Join-Path $fp 'Plain text.txt'), "A plain text file, for comparison of the handler.`r`n", $utf8)

$assoc = Get-AssocInfo '.xnote'
Log "Association for .xnote: ProgId=$($assoc.ProgId) ContentType=$($assoc.ContentType) PreviewHandler=$($assoc.PreviewHandler)"
$assocTxt = Get-AssocInfo '.txt'
Log "Association for .txt on this machine: PreviewHandler=$($assocTxt.PreviewHandler)"
$clsid = $assoc.PreviewHandler
$name = (Get-ItemProperty "Registry::HKEY_CLASSES_ROOT\CLSID\$clsid" -ErrorAction SilentlyContinue).'(default)'
$server = (Get-ItemProperty "Registry::HKEY_CLASSES_ROOT\CLSID\$clsid\InProcServer32" -ErrorAction SilentlyContinue).'(default)'
Log "That CLSID is named '$name', served by '$server'"

$view = Open-ExplorerOn $fp
Start-Sleep -Milliseconds 1500
$view.Window.Document.CurrentViewMode = 4
function Get-PreviewHost([IntPtr]$tabHwnd) { @($Nat::FindChildrenByClass($tabHwnd, 'Shell Preview Extension Host')) | Select-Object -First 1 }
if (-not (Get-PreviewHost $view.TabHwnd)) {
    Log 'Preview pane was off. Turning it on through its toolbar button.'
    Initialize-Uia
    $rootEl = [System.Windows.Automation.AutomationElement]::FromHandle($view.Hwnd)
    $cond = New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::AutomationIdProperty, 'PreviewPaneToggleButton')
    $btn = $rootEl.FindFirst([System.Windows.Automation.TreeScope]::Descendants, $cond)
    $btn.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern).Invoke()
    Start-Sleep -Milliseconds 1500
    $script:turnedPaneOn = $true
} else { Log 'Preview pane was already on in this window.' }

function Read-PreviewText([IntPtr]$tabHwnd) {
    $hostWnd = Get-PreviewHost $tabHwnd
    if (-not $hostWnd) { return @{ Found = $false } }
    $previewers = @($Nat::FindChildrenByClass($hostWnd, 'Shell Preview Extension Host Previewer'))
    $texts = @()
    $classes = @()
    $owner = ''
    foreach ($pv in $previewers) {
        foreach ($c in $Nat::ChildrenInZOrder($pv)) {
            $cls = $Nat::ClassName($c); $classes += $cls
            $ownerPid = 0; $Nat::GetWindowThreadProcessId($c, [ref]$ownerPid) | Out-Null
            $owner = "$((Get-Process -Id $ownerPid).ProcessName) (pid $ownerPid)"
            if ($cls -like 'RICHEDIT*' -or $cls -eq 'Edit') {
                # The previewer lives in another process, so read its text through UI Automation.
                Initialize-Uia
                try {
                    $ae = [System.Windows.Automation.AutomationElement]::FromHandle($c)
                    $tp = $ae.GetCurrentPattern([System.Windows.Automation.TextPattern]::Pattern)
                    $texts += $tp.DocumentRange.GetText(-1)
                } catch { $texts += "<uia failed: $($_.Exception.Message)>" }
            }
        }
    }
    @{ Found = $true; HostHwnd = $hostWnd; Classes = ($classes -join ','); Owner = $owner; Text = ($texts -join ''); PreviewerCount = $previewers.Count }
}

function Capture-Pane([IntPtr]$topHwnd, [IntPtr]$hostHwnd) {
    $r = New-Object ExplorerNoteExperiments.Native+RECT; $Nat::GetWindowRect($topHwnd, [ref]$r) | Out-Null
    $bmp = New-Object System.Drawing.Bitmap ($r.right - $r.left), ($r.bottom - $r.top)
    $g = [System.Drawing.Graphics]::FromImage($bmp); $hdc = $g.GetHdc(); $Nat::PrintWindow($topHwnd, $hdc, 2) | Out-Null; $g.ReleaseHdc($hdc); $g.Dispose()
    $h = New-Object ExplorerNoteExperiments.Native+RECT; $Nat::GetWindowRect($hostHwnd, [ref]$h) | Out-Null
    $crop = New-Object System.Drawing.Rectangle ($h.left - $r.left), ($h.top - $r.top), ($h.right - $h.left), ([Math]::Min(260, $h.bottom - $h.top))
    $out = $bmp.Clone($crop, $bmp.PixelFormat); $bmp.Dispose(); $out
}

$crops = @()
$allNames = @($cases.Keys) + @('Plain text.txt')
foreach ($name in $allNames) {
    $hr = 1; $sw = [System.Diagnostics.Stopwatch]::StartNew()
    while ($hr -ne 0 -and $sw.ElapsedMilliseconds -lt 5000) { $hr = $Nat::SelectItemForEdit($view.Window, $name, $false); if ($hr -ne 0) { Start-Sleep -Milliseconds 100 } }
    Start-Sleep -Milliseconds 2500
    $p = Read-PreviewText $view.TabHwnd
    if (-not $p.Found) { Log "$name : no preview host window"; continue }
    $expected = if ($cases.Contains($name)) { $cases[$name].Text } else { $null }
    $norm = { param($t) ($t -replace "`r`n", "`n") -replace "`r", "`n" }
    $got = & $norm $p.Text
    $want = if ($null -ne $expected) { & $norm $expected } else { $null }
    $same = if ($null -ne $want) { $got.TrimEnd("`n") -eq $want.TrimEnd("`n") } else { 'n/a' }
    $bomShown = $p.Text.Length -gt 0 -and [int][char]$p.Text[0] -eq 0xFEFF
    $preview = if ($got.Length -gt 60) { $got.Substring(0, 60) + '...' } else { $got }
    Log "$name : previewer windows=$($p.PreviewerCount) child classes=[$($p.Classes)] owner=$($p.Owner) textLength=$($p.Text.Length) matchesFile=$same bomVisible=$bomShown firstChars='$($preview -replace "`n", '\n')'"
    try {
        $img = Capture-Pane $view.Hwnd $p.HostHwnd
        $labeled = New-Object System.Drawing.Bitmap $img.Width, ($img.Height + 22)
        $g = [System.Drawing.Graphics]::FromImage($labeled); $g.Clear([System.Drawing.Color]::White)
        $g.DrawString($name, [System.Drawing.Font]::new('Segoe UI', [single]10, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Point), [System.Drawing.Brushes]::Black, 4, 2)
        $g.DrawImage($img, 0, 22); $g.Dispose(); $img.Dispose()
        $crops += $labeled
    } catch { Log "  capture failed: $($_.Exception.Message)" }
}

# A note held open by another program while the pane shows it. Each case: select another file, then the held one.
$held = Join-Path $fp '#CRLF.xnote'
foreach ($case in @(@('reader, sharing read and write', 'Read', 'ReadWrite'), @('writer, sharing read and write', 'ReadWrite', 'ReadWrite'), @('writer, sharing read only', 'ReadWrite', 'Read'), @('writer, no sharing', 'ReadWrite', 'None'))) {
    $fs = [System.IO.File]::Open($held, 'Open', $case[1], $case[2])
    $Nat::SelectItemForEdit($view.Window, '#Accents.xnote', $false) | Out-Null; Start-Sleep -Milliseconds 1500
    $Nat::SelectItemForEdit($view.Window, '#CRLF.xnote', $false) | Out-Null; Start-Sleep -Milliseconds 3000
    $p = Read-PreviewText $view.TabHwnd
    Log "#CRLF.xnote while held open by a $($case[0]): previewer child classes=[$($p.Classes)] textLength=$($p.Text.Length)"
    $fs.Dispose()
}
if ($crops.Count -gt 0) {
    $w = ($crops | Measure-Object Width -Maximum).Maximum
    $h = ($crops | Measure-Object Height -Sum).Sum
    $sheet = New-Object System.Drawing.Bitmap ([int]$w), ([int]$h)
    $g = [System.Drawing.Graphics]::FromImage($sheet); $g.Clear([System.Drawing.Color]::LightGray)
    $y = 0; foreach ($c in $crops) { $g.DrawImage($c, 0, $y); $y += $c.Height; $c.Dispose() }
    $g.Dispose()
    $sheet.Save((Join-Path $PSScriptRoot 'preview-pane-cases.png'), [System.Drawing.Imaging.ImageFormat]::Png); $sheet.Dispose()
}

if ($script:turnedPaneOn) {
    $btn.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern).Invoke(); Start-Sleep -Milliseconds 500
    Log 'Preview pane turned back off.'
}
$Nat::SetForegroundWindow($previousForeground) | Out-Null
Close-ExplorerViewsUnder $root
$lines = @('# Experiment D result', '', "Run on $(Get-Date -Format 'yyyy-MM-dd HH:mm').", '', '```text') + @($log) + @('```')
$lines = $lines | ForEach-Object { $_.Replace($env:USERPROFILE, '%USERPROFILE%') }
[System.IO.File]::WriteAllLines((Join-Path $PSScriptRoot 'result.md'), $lines, (New-Object System.Text.UTF8Encoding $false))
