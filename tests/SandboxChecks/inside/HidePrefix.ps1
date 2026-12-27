# Experiment G: can the prefix be hidden while notes still sort first? File Explorer alone; the app is installed, so
# notes have their type and hidden extension, and then asked to quit.
# - Prefixes that draw nothing or nearly nothing: where File Explorer, sorted by name, and StrCmpLogicalW put a note
#   that starts with each, how wide each draws in File Explorer's font, and what a console listing shows.
# - A shown name from desktop.ini's [LocalizedFileNames], set through the documented SHSetLocalizedName and as plain
#   text: what File Explorer shows, where it sorts, and what a rename in File Explorer and a rename by a program do.
# - Sorting by type, File Explorer's own way to keep notes together with no prefix.
# Pictures of each window go to the results folder. $Times is not used.

. (Join-Path $PSScriptRoot 'Repro.ps1')
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type -ReferencedAssemblies System.Windows.Forms, System.Drawing -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Runtime.InteropServices;
using System.Text;
using System.Windows.Forms;

namespace HidePrefix {
    [ComImport, Guid("6d5140c1-7436-11ce-8034-00aa006009fa"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    public interface IServiceProvider { [PreserveSig] int QueryService(ref Guid guidService, ref Guid riid, out IntPtr ppvObject); }

    [ComImport, Guid("000214E2-0000-0000-C000-000000000046"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    public interface IShellBrowser {
        [PreserveSig] int GetWindow(out IntPtr phwnd);
        [PreserveSig] int ContextSensitiveHelp(bool fEnterMode);
        [PreserveSig] int InsertMenusSB(IntPtr hmenuShared, IntPtr lpMenuWidths);
        [PreserveSig] int SetMenuSB(IntPtr hmenuShared, IntPtr holemenuRes, IntPtr hwndActiveObject);
        [PreserveSig] int RemoveMenusSB(IntPtr hmenuShared);
        [PreserveSig] int SetStatusTextSB([MarshalAs(UnmanagedType.LPWStr)] string pszStatusText);
        [PreserveSig] int EnableModelessSB(bool fEnable);
        [PreserveSig] int TranslateAcceleratorSB(IntPtr pmsg, ushort wID);
        [PreserveSig] int BrowseObject(IntPtr pidl, uint wFlags);
        [PreserveSig] int GetViewStateStream(uint grfMode, out IntPtr ppStrm);
        [PreserveSig] int GetControlWindow(uint id, out IntPtr phwnd);
        [PreserveSig] int SendControlMsg(uint id, uint uMsg, IntPtr wParam, IntPtr lParam, out IntPtr pret);
        [PreserveSig] int QueryActiveShellView([MarshalAs(UnmanagedType.IUnknown)] out object ppshv);
    }

    [ComImport, Guid("cde725b0-ccc9-4519-917e-325d72fab4ce"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    public interface IFolderView {
        [PreserveSig] int GetCurrentViewMode(out uint pViewMode);
        [PreserveSig] int SetCurrentViewMode(uint ViewMode);
        [PreserveSig] int GetFolder(ref Guid riid, out IntPtr ppv);
        [PreserveSig] int Item(int iItemIndex, out IntPtr ppidl);
        [PreserveSig] int ItemCount(uint uFlags, out int pcItems);
    }

    [StructLayout(LayoutKind.Explicit, Size = 272)]
    public struct STRRET { [FieldOffset(0)] public uint uType; [FieldOffset(8)] public IntPtr pOleStr; }

    [ComImport, Guid("000214E6-0000-0000-C000-000000000046"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    public interface IShellFolder {
        [PreserveSig] int ParseDisplayName(IntPtr hwnd, IntPtr pbc, [MarshalAs(UnmanagedType.LPWStr)] string pszDisplayName, out uint pchEaten, out IntPtr ppidl, ref uint pdwAttributes);
        [PreserveSig] int EnumObjects(IntPtr hwnd, uint grfFlags, out IntPtr ppenumIDList);
        [PreserveSig] int BindToObject(IntPtr pidl, IntPtr pbc, ref Guid riid, out IntPtr ppv);
        [PreserveSig] int BindToStorage(IntPtr pidl, IntPtr pbc, ref Guid riid, out IntPtr ppv);
        [PreserveSig] int CompareIDs(IntPtr lParam, IntPtr pidl1, IntPtr pidl2);
        [PreserveSig] int CreateViewObject(IntPtr hwndOwner, ref Guid riid, out IntPtr ppv);
        [PreserveSig] int GetAttributesOf(uint cidl, IntPtr apidl, ref uint rgfInOut);
        [PreserveSig] int GetUIObjectOf(IntPtr hwndOwner, uint cidl, IntPtr apidl, ref Guid riid, IntPtr rgfReserved, out IntPtr ppv);
        [PreserveSig] int GetDisplayNameOf(IntPtr pidl, uint uFlags, out STRRET pName);
    }

    public static class G {
        [DllImport("shlwapi.dll", CharSet = CharSet.Unicode)] public static extern int StrCmpLogicalW(string a, string b);
        [DllImport("shlwapi.dll", CharSet = CharSet.Unicode)] static extern int StrRetToBufW(ref STRRET s, IntPtr pidl, StringBuilder buf, uint cch);
        [DllImport("ole32.dll")] static extern void CoTaskMemFree(IntPtr p);
        [DllImport("shell32.dll", CharSet = CharSet.Unicode)] public static extern int SHSetLocalizedName(string path, string resModule, int idsRes);
        [DllImport("shlwapi.dll", CharSet = CharSet.Unicode)] public static extern bool PathMakeSystemFolderW(string path);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] public static extern bool WritePrivateProfileStringW(string section, string key, string value, string file);
        [DllImport("shell32.dll", CharSet = CharSet.Unicode)] public static extern void SHChangeNotify(int eventId, uint flags, string item1, string item2);
        [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hwnd, int command);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] static extern IntPtr LoadLibraryW(string file);
        [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int LoadStringW(IntPtr module, uint id, StringBuilder buffer, int max);
        [DllImport("gdi32.dll", CharSet = CharSet.Unicode)] static extern uint GetGlyphIndicesW(IntPtr hdc, string text, int count, [Out] ushort[] glyphs, uint flags);
        [DllImport("gdi32.dll")] static extern IntPtr SelectObject(IntPtr hdc, IntPtr obj);
        [DllImport("gdi32.dll")] static extern bool DeleteObject(IntPtr obj);

        static readonly Guid TopLevelBrowser = new Guid("4C96BE40-915C-11CF-99D3-00AA004AE837");
        static readonly Guid ShellBrowserId = new Guid("000214E2-0000-0000-C000-000000000046");
        static readonly Guid ShellFolderId = new Guid("000214E6-0000-0000-C000-000000000046");

        public static string ResourceString(string module, uint id) {
            var sb = new StringBuilder(512);
            return LoadStringW(LoadLibraryW(module), id, sb, 512) > 0 ? sb.ToString() : null;
        }

        static string NameOf(IShellFolder folder, IntPtr pidl, uint flags) {
            STRRET sr;
            if (folder.GetDisplayNameOf(pidl, flags, out sr) != 0) return "?";
            var sb = new StringBuilder(1024);
            StrRetToBufW(ref sr, pidl, sb, (uint)sb.Capacity);
            return sb.ToString();
        }

        // The items as one File Explorer tab shows them, in its own order: the name shown, a tab, the file's real name.
        public static List<string> ViewOrder(object webBrowser) {
            Guid sid = TopLevelBrowser, iid = ShellBrowserId, folderId = ShellFolderId;
            IntPtr p;
            Marshal.ThrowExceptionForHR(((IServiceProvider)webBrowser).QueryService(ref sid, ref iid, out p));
            var browser = (IShellBrowser)Marshal.GetObjectForIUnknown(p);
            object view;
            Marshal.ThrowExceptionForHR(browser.QueryActiveShellView(out view));
            var fv = (IFolderView)view;
            IntPtr pFolder;
            Marshal.ThrowExceptionForHR(fv.GetFolder(ref folderId, out pFolder));
            var folder = (IShellFolder)Marshal.GetObjectForIUnknown(pFolder);
            int count;
            fv.ItemCount(2, out count);
            var result = new List<string>();
            for (int i = 0; i < count; i++) {
                IntPtr pidl;
                if (fv.Item(i, out pidl) != 0) continue;
                try { result.Add(NameOf(folder, pidl, 0x0001) + "\t" + NameOf(folder, pidl, 0x8001)); }
                finally { CoTaskMemFree(pidl); }
            }
            return result;
        }

        // How much wider "X" + text + "X" draws than "XX" in File Explorer's list font, in pixels.
        public static int ExtraWidth(string text) {
            using (Font font = SystemFonts.IconTitleFont) {
                int with = TextRenderer.MeasureText("X" + text + "X", font, Size.Empty, TextFormatFlags.NoPadding).Width;
                int without = TextRenderer.MeasureText("XX", font, Size.Empty, TextFormatFlags.NoPadding).Width;
                return with - without;
            }
        }

        // Whether File Explorer's list font itself has a glyph for every character; without one, another font draws it.
        public static bool HasGlyph(string text) {
            using (Font font = SystemFonts.IconTitleFont)
            using (Graphics g = Graphics.FromHwnd(IntPtr.Zero)) {
                IntPtr hdc = g.GetHdc();
                IntPtr hfont = font.ToHfont();
                IntPtr old = SelectObject(hdc, hfont);
                var glyphs = new ushort[text.Length];
                GetGlyphIndicesW(hdc, text, text.Length, glyphs, 1);
                SelectObject(hdc, old);
                DeleteObject(hfont);
                g.ReleaseHdc(hdc);
                foreach (ushort glyph in glyphs) if (glyph == 0xFFFF) return false;
                return true;
            }
        }

        public static string FontName() { using (Font font = SystemFonts.IconTitleFont) return font.Name + " " + font.SizeInPoints + " pt"; }

        delegate bool EnumProc(IntPtr hwnd, IntPtr lParam);
        [DllImport("user32.dll")] static extern bool EnumChildWindows(IntPtr parent, EnumProc proc, IntPtr lParam);
        [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassNameW(IntPtr hwnd, StringBuilder name, int max);
        [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr hwnd);
        [DllImport("user32.dll", CharSet = CharSet.Unicode, EntryPoint = "SendMessageTimeoutW")] static extern IntPtr SendText(IntPtr hwnd, uint msg, IntPtr wParam, StringBuilder lParam, uint flags, uint timeout, out IntPtr result);

        // File Explorer's rename box in a window: its one visible Edit control while a name is open for typing.
        public static IntPtr RenameBox(IntPtr window) {
            IntPtr found = IntPtr.Zero;
            EnumChildWindows(window, (h, l) => {
                var sb = new StringBuilder(64); GetClassNameW(h, sb, 64);
                if (sb.ToString() == "Edit" && IsWindowVisible(h)) { found = h; return false; }
                return true;
            }, IntPtr.Zero);
            return found;
        }
        public static string Text(IntPtr hwnd) { var sb = new StringBuilder(1024); IntPtr r; SendText(hwnd, 0x000D, (IntPtr)1024, sb, 2, 1000, out r); return sb.ToString(); }
    }
}
'@
$G = [HidePrefix.G]

# Names in results: characters outside ASCII written as <U+XXXX>, so an invisible one can be seen.
function Show-Name([string]$name) { -join ($name.ToCharArray() | ForEach-Object { if ([int]$_ -lt 32 -or [int]$_ -gt 126) { '<U+{0:X4}>' -f [int]$_ } else { [string]$_ } }) }
function Get-ViewOrder($view) {
    @($G::ViewOrder($view.Window) | ForEach-Object { $p = $_.Split("`t"); [pscustomobject]@{ Shown = $p[0]; File = $p[1] } })
}
function Sort-Logical([string[]]$names) {
    $list = New-Object 'System.Collections.Generic.List[string]'
    $names | ForEach-Object { $list.Add($_) }
    $list.Sort([System.Comparison[string]]{ param($x, $y) $G::StrCmpLogicalW($x, $y) })
    @($list)
}
function Save-Window($view, [string]$file) {
    $r = New-Object SbMore+Rect; [void]$M::GetWindowRect($view.Hwnd, [ref]$r); $M::Capture($r, (Join-Path $Results $file))
}
function Open-Sorted([string]$folder, [string]$sort = 'prop:System.ItemNameDisplay;') {
    $view = Open-Explorer $folder
    [void]$G::ShowWindow($view.Hwnd, 3)
    Start-Sleep -Seconds 2
    $view.Window.Document.CurrentViewMode = 4
    $view.Window.Document.SortColumns = $sort
    Start-Sleep -Milliseconds 1500
    $view
}
function Read-Ini([string]$ini) { if (Test-Path -LiteralPath $ini) { (Show-Name ([System.IO.File]::ReadAllText($ini))) -replace "<U\+000D><U\+000A>", ' | ' } else { 'no desktop.ini' } }

Disable-SmartAppControl
$app = Install-App
Add-Result 'Setup' 'The app is installed, so notes have their type and hidden extension' ($null -ne $app) ''
[void](Start-Process $InstalledExe -ArgumentList '--quit' -PassThru).WaitForExit(10000)
[void](Wait-Until { -not (Get-AppProcess) } 8000)
Add-Result 'Setup' 'Then asked to quit, so File Explorer works alone' (-not (Get-AppProcess)) "File Explorer's list font: $($G::FontName())"
[void](Request-Host 'minimized')

# ----- Prefixes that draw nothing or nearly nothing -----
$prefixFolder = Join-Path $Scratch 'g-prefix'
New-Item -ItemType Directory -Force $prefixFolder | Out-Null
$references = '!bang.txt', '#hash.txt', '(paren.txt', '0zero.txt', '_under.txt', 'apple.txt', 'Zebra.txt'
$candidates = @(
    '0023 number sign, the default', '0021 exclamation mark', '0020 space', '00A0 no-break space', '00AD soft hyphen',
    '115F Hangul choseong filler', '180E Mongolian vowel separator', '2007 figure space', '200A hair space',
    '200B zero width space', '200C zero width non-joiner', '200D zero width joiner', '2060 word joiner',
    '2800 Braille pattern blank', '3000 ideographic space', '3164 Hangul filler', 'FEFF zero width no-break space',
    'FFA0 halfwidth Hangul filler'
) | ForEach-Object { $code = [Convert]::ToInt32($_.Substring(0, 4), 16); [pscustomobject]@{ Code = $code; Label = 'U+' + $_; File = '{0}zz {1:X4}.xnote' -f [char]$code, $code } }
foreach ($r in $references) { [System.IO.File]::WriteAllText((Join-Path $prefixFolder $r), '', $utf8) }
foreach ($c in $candidates) {
    try { [System.IO.File]::WriteAllText((Join-Path $prefixFolder $c.File), 'note', $utf8) }
    catch { Add-Result 'Prefix' $c.Label $false "could not be created: $($_.Exception.Message)" }
}
$files = @(Get-ChildItem -LiteralPath $prefixFolder -Force | ForEach-Object Name)
$view = Open-Sorted $prefixFolder
$order = Get-ViewOrder $view
Save-Window $view 'g-prefix.png'
$explorerFiles = @($order | ForEach-Object File)
$logical = Sort-Logical $files
Add-Result 'Prefix' 'File Explorer, sorted by name' $null "sort: $($view.Window.Document.SortColumns); $($order.Count) items: $((@($order | ForEach-Object { Show-Name $_.Shown }) -join ', '))"
Add-Result 'Prefix' 'StrCmpLogicalW' $null "matches File Explorer: $((($explorerFiles -join '|') -eq ($logical -join '|'))); $((@($logical | ForEach-Object { Show-Name $_ }) -join ', '))"
# A console listing, in the file system's own order. cmd writes it in the console's code page, which is recorded.
$codePage = (cmd.exe /d /c chcp) -join ' '
cmd.exe /d /c "dir /b `"$prefixFolder`" > `"$(Join-Path $Results 'g-dir.txt')`""
$listingBytes = [System.IO.File]::ReadAllBytes((Join-Path $Results 'g-dir.txt'))
$listingText = try { (New-Object System.Text.UTF8Encoding($false, $true)).GetString($listingBytes) } catch { [System.Text.Encoding]::Default.GetString($listingBytes) }
$listing = @($listingText -split "`r?`n" | Where-Object { $_ })
Add-Result 'Prefix' 'A console listing with dir /b' $null "$codePage; $((@($listing | ForEach-Object { Show-Name $_ })) -join ', ')"
$firstPlace = @()
foreach ($c in $candidates) {
    $code = $c.Code
    $name = $c.File
    $at = [array]::IndexOf($explorerFiles, $name)
    $before = if ($at -gt 0) { Show-Name $explorerFiles[$at - 1] } else { 'nothing' }
    $after = if ($at -ge 0 -and $at -lt $explorerFiles.Count - 1) { Show-Name $explorerFiles[$at + 1] } else { 'nothing' }
    $first = $at -ge 0 -and $at -lt [array]::IndexOf($explorerFiles, '!bang.txt')
    $logicalFirst = [array]::IndexOf($logical, $name) -lt [array]::IndexOf($logical, '!bang.txt')
    $shown = ($order | Where-Object File -eq $name | Select-Object -First 1).Shown
    $line = $listing | Where-Object { $_.EndsWith(('zz {0:X4}.xnote' -f $code)) } | Select-Object -First 1
    $line = "$line, $([array]::IndexOf($listing, $line) + 1) of $($listing.Count) there"
    $text = [string][char]$code
    if ($first -and $logicalFirst) { $firstPlace += 'U+{0:X4}' -f $code }
    Add-Result 'Prefix' $c.Label $null ("File Explorer: {0} of {1}, after {2}, before {3}; before !bang in File Explorer: {4}, in StrCmpLogicalW: {5}; shown as '{6}'; draws {7} px wide in the list font, which has its glyph: {8}; a console listing shows '{9}'" -f ($at + 1), $explorerFiles.Count, $before, $after, $first, $logicalFirst, (Show-Name $shown), $G::ExtraWidth($text), $G::HasGlyph($text), (Show-Name $line))
}
Add-Result 'Prefix' 'Summary' $null "sorted before !bang.txt in both: $($firstPlace -join ', ')"
Close-Explorer $view

# ----- A shown name from desktop.ini -----
$loc = Join-Path $Scratch 'g-localized'
New-Item -ItemType Directory -Force $loc | Out-Null
$ini = Join-Path $loc 'desktop.ini'
foreach ($r in '!bang.txt', 'apple.txt', 'mm middle.txt', 'Zebra.txt') { [System.IO.File]::WriteAllText((Join-Path $loc $r), '', $utf8) }
foreach ($note in '#zz api.xnote', '#zz plain.xnote', '#zz none.xnote') { [System.IO.File]::WriteAllText((Join-Path $loc $note), 'note', $utf8) }
$folderBefore = (Get-Item -LiteralPath $loc).Attributes
$resourceId = 21770
$resourceText = $G::ResourceString('shell32.dll', $resourceId)
$hr = $G::SHSetLocalizedName((Join-Path $loc '#zz api.xnote'), '%SystemRoot%\system32\shell32.dll', $resourceId)
$folderAfterApi = (Get-Item -LiteralPath $loc).Attributes
Add-Result 'Localized' 'SHSetLocalizedName on #zz api.xnote' $null ("HRESULT 0x{0:X8}; shell32 string {1}: '{2}'; folder attributes before: {3}, after: {4}; desktop.ini: {5}; its attributes: {6}" -f $hr, $resourceId, $resourceText, $folderBefore, $folderAfterApi, (Read-Ini $ini), $(if (Test-Path -LiteralPath $ini) { (Get-Item -LiteralPath $ini -Force).Attributes } else { '' }))
$wrote = $G::WritePrivateProfileStringW('LocalizedFileNames', '#zz plain.xnote', 'zz plain', $ini)
Add-Result 'Localized' 'A plain shown name for #zz plain.xnote, written with WritePrivateProfileString' $null "written: $wrote; desktop.ini: $(Read-Ini $ini)"
$view = Open-Sorted $loc
$order = Get-ViewOrder $view
Add-Result 'Localized' 'File Explorer, sorted by name, folder attributes as they are' $null "folder: $((Get-Item -LiteralPath $loc).Attributes); $((@($order | ForEach-Object { "$(Show-Name $_.Shown) [$(Show-Name $_.File)]" }) -join ', '))"
if (-not ((Get-Item -LiteralPath $loc).Attributes -band ([System.IO.FileAttributes]::ReadOnly -bor [System.IO.FileAttributes]::System))) {
    $made = $G::PathMakeSystemFolderW($loc)
    $view.Window.Refresh()
    Start-Sleep -Seconds 2
    $order = Get-ViewOrder $view
    Add-Result 'Localized' 'File Explorer again, after PathMakeSystemFolder' $null "made: $made; folder: $((Get-Item -LiteralPath $loc).Attributes); $((@($order | ForEach-Object { "$(Show-Name $_.Shown) [$(Show-Name $_.File)]" }) -join ', '))"
}
Save-Window $view 'g-localized-before.png'
$real = @(Get-ChildItem -LiteralPath $loc | ForEach-Object Name)
$shownNames = @($order | ForEach-Object Shown)
Add-Result 'Localized' 'StrCmpLogicalW' $null "real names: $((Sort-Logical $real) -join ', '); shown names: $((Sort-Logical $shownNames) -join ', ')"

# A rename in File Explorer, typed over the whole name as a person does.
try {
    [void](Set-Front $view.Hwnd)
    $item = $view.Window.Document.Folder.ParseName('#zz plain.xnote')
    $view.Window.Document.SelectItem($item, 1 -bor 3 -bor 4 -bor 8 -bor 16)
    $script:box = [IntPtr]::Zero
    [void](Wait-Until { $script:box = $G::RenameBox($view.Hwnd); $script:box -ne [IntPtr]::Zero } 4000)
    # Without a rename box, typed letters and Enter would open whatever File Explorer picked, so nothing is typed.
    if ($script:box -eq [IntPtr]::Zero) { throw 'the rename box did not open' }
    $boxText = Show-Name ($G::Text($script:box))
    [void](Send-ToWindow $view.Hwnd { $N::Text('yy typed') })
    [void](Send-ToWindow $view.Hwnd { Send-Keys $NoMods $VkEnter })
    Start-Sleep -Seconds 2
    $dialogs = @(Get-ExplorerDialogs).Count
    $order = Get-ViewOrder $view
    Add-Result 'Localized' "Renamed in File Explorer: 'yy typed' typed over #zz plain" $null "the box showed '$boxText'; a dialog: $($dialogs -gt 0); files: $((Get-ChildItem -LiteralPath $loc | ForEach-Object { Show-Name $_.Name }) -join ', '); desktop.ini: $(Read-Ini $ini); shown: $((@($order | ForEach-Object { "$(Show-Name $_.Shown) [$(Show-Name $_.File)]" }) -join ', '))"
    if ($dialogs) { [void](Send-Keys $NoMods $VkEscape) }
}
catch { Add-Result 'Localized' 'Renamed in File Explorer' $false $_.Exception.Message }

# A rename by a program, as the app adds the prefix back: a file move, then the shell is told.
try {
    $from = Join-Path $loc '#zz api.xnote'; $to = Join-Path $loc '#zz api moved.xnote'
    [System.IO.File]::Move($from, $to)
    $G::SHChangeNotify(0x00000001, 0x0005, $from, $to)
    Start-Sleep -Seconds 2
    $order = Get-ViewOrder $view
    Add-Result 'Localized' 'Renamed by a program: #zz api to #zz api moved' $null "desktop.ini: $(Read-Ini $ini); shown: $((@($order | ForEach-Object { "$(Show-Name $_.Shown) [$(Show-Name $_.File)]" }) -join ', '))"
}
catch { Add-Result 'Localized' 'Renamed by a program' $false $_.Exception.Message }
Save-Window $view 'g-localized-after.png'
Close-Explorer $view

# ----- Sorting by type, with no prefix -----
$typeFolder = Join-Path $Scratch 'g-type'
New-Item -ItemType Directory -Force $typeFolder | Out-Null
foreach ($note in 'apple.txt', 'Budget.csv', 'photo.png', 'zz last.txt', 'Groceries.xnote', 'Recipes.xnote', 'Archive.zip') { [System.IO.File]::WriteAllText((Join-Path $typeFolder $note), '', $utf8) }
$view = Open-Sorted $typeFolder 'prop:System.ItemTypeText;prop:System.ItemNameDisplay;'
$order = Get-ViewOrder $view
$types = @{}; foreach ($i in @($view.Window.Document.Folder.Items())) { $types[$i.Name] = $i.Type }
Save-Window $view 'g-type.png'
Add-Result 'Type' 'File Explorer, sorted by type, then name' $null "sort: $($view.Window.Document.SortColumns); $((@($order | ForEach-Object { "$($_.Shown) ($($types[$_.Shown]))" }) -join ', '))"
Close-Explorer $view

# ----- The app itself, with a zero width space as its prefix in the settings -----
# The setting is written with JSON's own escape, \u200b, the only way to type it in the settings file.
try {
    $appFolder = Join-Path $Scratch 'g-app'
    New-Item -ItemType Directory -Force $appFolder | Out-Null
    foreach ($note in '!bang.txt', '#hash.txt', '(paren.txt', 'apple.txt', 'Zebra.txt', '#Old note.xnote') { [System.IO.File]::WriteAllText((Join-Path $appFolder $note), '', $utf8) }
    Set-DetailedLog
    $json = [System.IO.File]::ReadAllText($Settings)
    [System.IO.File]::WriteAllText($Settings, ($json -replace '"prefix"\s*:\s*"[^"]*"', '"prefix": "\u200b"'), $utf8)
    $mark = Get-LogMark
    $app = Start-Process $InstalledExe -ArgumentList '--background' -PassThru
    [void](Wait-Until { $null -ne (Get-AppProcess) } 8000)
    Start-Sleep -Seconds 2
    $settingLog = (Get-LogSince $mark 'setting|prefix|notice') -join ' / '
    $view = Open-Sorted $appFolder
    $made = @()
    foreach ($title in 'Groceries', 'Budget', 'Zoo trip') {
        $p = Invoke-NotePress $view.Hwnd $appFolder
        if ($p.Box) {
            [void](Send-ToWindow $view.Hwnd { $N::Text($title) })
            [void](Send-ToWindow $view.Hwnd { Send-Keys $NoMods $VkEnter })
        }
        $expected = [string][char]0x200B + "$title.xnote"
        $named = Wait-Until { Test-Path -LiteralPath (Join-Path $appFolder $expected) } 5000
        $made += "$(Show-Name $title): placeholder $(Show-Name ([string]$p.Note)), rename box $($p.Box), final name with the prefix: $named"
        Start-Sleep -Milliseconds 800
    }
    $dialogs = @(Get-ExplorerDialogs).Count
    Start-Sleep -Seconds 1
    $order = Get-ViewOrder $view
    Save-Window $view 'g-app.png'
    # File Explorer adds a new item at the end of a sorted list; a refresh sorts it in.
    $view.Window.Refresh()
    Start-Sleep -Seconds 2
    $refreshed = Get-ViewOrder $view
    Save-Window $view 'g-app-refreshed.png'
    $allNamed = @($made | Where-Object { $_ -match 'final name with the prefix: False' }).Count -eq 0
    Add-Result 'App' 'Three notes made with the hotkey, the prefix set to U+200B' $allNamed "setting read: $settingLog; $($made -join '; '); a dialog: $($dialogs -gt 0); File Explorer, sorted by name: $((@($order | ForEach-Object { Show-Name $_.Shown }) -join ', ')); after a refresh: $((@($refreshed | ForEach-Object { Show-Name $_.Shown }) -join ', '))"
    Close-Explorer $view
}
catch { Add-Result 'App' 'Notes made with the prefix set to U+200B' $false $_.Exception.Message }
