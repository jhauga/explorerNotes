# Shared helpers for the Phase 1 experiments.
# Dot-source this file. It compiles a small C# interop layer with Add-Type, which needs no .NET SDK,
# only the .NET Framework that ships with Windows PowerShell 5.1.
#
# Everything here uses documented Windows interfaces:
#   ShellWindows (Shell.Application.Windows), IServiceProvider, IShellBrowser, IShellView,
#   IFolderView, IShellFolder, StrCmpLogicalW, SHGetFileInfoW, IsWindowVisible, GetForegroundWindow.

$source = @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Text;

namespace ExplorerNoteExperiments
{
    [ComImport, Guid("6d5140c1-7436-11ce-8034-00aa006009fa"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    public interface IServiceProvider
    {
        [PreserveSig] int QueryService(ref Guid guidService, ref Guid riid, out IntPtr ppvObject);
    }

    [ComImport, Guid("000214E2-0000-0000-C000-000000000046"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    public interface IShellBrowser
    {
        // IOleWindow
        [PreserveSig] int GetWindow(out IntPtr phwnd);
        [PreserveSig] int ContextSensitiveHelp(bool fEnterMode);
        // IShellBrowser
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
        [PreserveSig] int QueryActiveShellView(out IShellView ppshv);
        [PreserveSig] int OnViewWindowActive(IShellView pshv);
        [PreserveSig] int SetToolbarItems(IntPtr lpButtons, uint nButtons, uint uFlags);
    }

    [ComImport, Guid("000214E3-0000-0000-C000-000000000046"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    public interface IShellView
    {
        // IOleWindow
        [PreserveSig] int GetWindow(out IntPtr phwnd);
        [PreserveSig] int ContextSensitiveHelp(bool fEnterMode);
        // IShellView
        [PreserveSig] int TranslateAccelerator(IntPtr pmsg);
        [PreserveSig] int EnableModeless(bool fEnable);
        [PreserveSig] int UIActivate(uint uState);
        [PreserveSig] int Refresh();
        [PreserveSig] int CreateViewWindow(IntPtr psvPrevious, IntPtr pfs, IntPtr psb, IntPtr prcView, out IntPtr phWnd);
        [PreserveSig] int DestroyViewWindow();
        [PreserveSig] int GetCurrentInfo(IntPtr pfs);
        [PreserveSig] int AddPropertySheetPages(uint dwReserved, IntPtr pfn, IntPtr lparam);
        [PreserveSig] int SaveViewState();
        [PreserveSig] int SelectItem(IntPtr pidlItem, uint uFlags);
        [PreserveSig] int GetItemObject(uint uItem, ref Guid riid, out IntPtr ppv);
    }

    [StructLayout(LayoutKind.Sequential)]
    public struct POINT { public int x; public int y; }

    [ComImport, Guid("cde725b0-ccc9-4519-917e-325d72fab4ce"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    public interface IFolderView
    {
        [PreserveSig] int GetCurrentViewMode(out uint pViewMode);
        [PreserveSig] int SetCurrentViewMode(uint ViewMode);
        [PreserveSig] int GetFolder(ref Guid riid, out IntPtr ppv);
        [PreserveSig] int Item(int iItemIndex, out IntPtr ppidl);
        [PreserveSig] int ItemCount(uint uFlags, out int pcItems);
        [PreserveSig] int Items(uint uFlags, ref Guid riid, out IntPtr ppv);
        [PreserveSig] int GetSelectionMarkedItem(out int piItem);
        [PreserveSig] int GetFocusedItem(out int piItem);
        [PreserveSig] int GetItemPosition(IntPtr pidl, out POINT ppt);
        [PreserveSig] int GetSpacing(ref POINT ppt);
        [PreserveSig] int GetDefaultSpacing(out POINT ppt);
        [PreserveSig] int GetAutoArrange();
        [PreserveSig] int SelectItem(int iItem, uint dwFlags);
        [PreserveSig] int SelectAndPositionItems(uint cidl, IntPtr apidl, IntPtr apt, uint dwFlags);
    }

    [StructLayout(LayoutKind.Explicit, Size = 272)]
    public struct STRRET
    {
        [FieldOffset(0)] public uint uType;
        [FieldOffset(8)] public IntPtr pOleStr;
    }

    [ComImport, Guid("000214E6-0000-0000-C000-000000000046"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    public interface IShellFolder
    {
        [PreserveSig] int ParseDisplayName(IntPtr hwnd, IntPtr pbc, [MarshalAs(UnmanagedType.LPWStr)] string pszDisplayName, out uint pchEaten, out IntPtr ppidl, ref uint pdwAttributes);
        [PreserveSig] int EnumObjects(IntPtr hwnd, uint grfFlags, out IntPtr ppenumIDList);
        [PreserveSig] int BindToObject(IntPtr pidl, IntPtr pbc, ref Guid riid, out IntPtr ppv);
        [PreserveSig] int BindToStorage(IntPtr pidl, IntPtr pbc, ref Guid riid, out IntPtr ppv);
        [PreserveSig] int CompareIDs(IntPtr lParam, IntPtr pidl1, IntPtr pidl2);
        [PreserveSig] int CreateViewObject(IntPtr hwndOwner, ref Guid riid, out IntPtr ppv);
        [PreserveSig] int GetAttributesOf(uint cidl, IntPtr apidl, ref uint rgfInOut);
        [PreserveSig] int GetUIObjectOf(IntPtr hwndOwner, uint cidl, IntPtr apidl, ref Guid riid, IntPtr rgfReserved, out IntPtr ppv);
        [PreserveSig] int GetDisplayNameOf(IntPtr pidl, uint uFlags, out STRRET pName);
        [PreserveSig] int SetNameOf(IntPtr hwnd, IntPtr pidl, [MarshalAs(UnmanagedType.LPWStr)] string pszName, uint uFlags, out IntPtr ppidlOut);
    }

    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    public struct SHFILEINFO
    {
        public IntPtr hIcon;
        public int iIcon;
        public uint dwAttributes;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 260)] public string szDisplayName;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 80)] public string szTypeName;
    }

    [ComImport, Guid("000214E8-0000-0000-C000-000000000046"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    public interface IShellExtInit
    {
        [PreserveSig] int Initialize(IntPtr pidlFolder, IntPtr pdtobj, IntPtr hkeyProgID);
    }

    [ComImport, Guid("FC4801A3-2BA9-11CF-A229-00AA003D7352"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    public interface IObjectWithSite
    {
        [PreserveSig] int SetSite([MarshalAs(UnmanagedType.IUnknown)] object pUnkSite);
        [PreserveSig] int GetSite(ref Guid riid, out IntPtr ppvSite);
    }

    [StructLayout(LayoutKind.Sequential)]
    public struct CMINVOKECOMMANDINFO
    {
        public uint cbSize;
        public uint fMask;
        public IntPtr hwnd;
        public IntPtr lpVerb;
        public IntPtr lpParameters;
        public IntPtr lpDirectory;
        public int nShow;
        public uint dwHotKey;
        public IntPtr hIcon;
    }

    [ComImport, Guid("000214E4-0000-0000-C000-000000000046"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    public interface IContextMenu
    {
        [PreserveSig] int QueryContextMenu(IntPtr hmenu, uint indexMenu, uint idCmdFirst, uint idCmdLast, uint uFlags);
        [PreserveSig] int InvokeCommand(ref CMINVOKECOMMANDINFO pici);
        [PreserveSig] int GetCommandString(UIntPtr idCmd, uint uType, IntPtr pReserved, IntPtr pszName, uint cchMax);
    }

    [ComImport, Guid("000214F4-0000-0000-C000-000000000046"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    public interface IContextMenu2
    {
        [PreserveSig] int QueryContextMenu(IntPtr hmenu, uint indexMenu, uint idCmdFirst, uint idCmdLast, uint uFlags);
        [PreserveSig] int InvokeCommand(ref CMINVOKECOMMANDINFO pici);
        [PreserveSig] int GetCommandString(UIntPtr idCmd, uint uType, IntPtr pReserved, IntPtr pszName, uint cchMax);
        [PreserveSig] int HandleMenuMsg(uint uMsg, IntPtr wParam, IntPtr lParam);
    }

    public class Native
    {
        [DllImport("shell32.dll", CharSet = CharSet.Unicode)]
        public static extern int SHParseDisplayName(string pszName, IntPtr pbc, out IntPtr ppidl, uint sfgaoIn, out uint psfgaoOut);

        [DllImport("user32.dll")] public static extern IntPtr CreatePopupMenu();
        [DllImport("user32.dll")] public static extern bool DestroyMenu(IntPtr hMenu);
        [DllImport("user32.dll")] public static extern int GetMenuItemCount(IntPtr hMenu);
        [DllImport("user32.dll")] public static extern IntPtr GetSubMenu(IntPtr hMenu, int nPos);
        [DllImport("user32.dll")] public static extern uint GetMenuItemID(IntPtr hMenu, int nPos);
        [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetMenuStringW(IntPtr hMenu, uint uIDItem, StringBuilder lpString, int cchMax, uint flags);

        public static string MenuText(IntPtr hMenu, int pos)
        {
            var sb = new StringBuilder(512);
            GetMenuStringW(hMenu, (uint)pos, sb, sb.Capacity, 0x400 /* MF_BYPOSITION */);
            return sb.ToString();
        }

        public static List<string> MenuItems(IntPtr hMenu)
        {
            var list = new List<string>();
            int n = GetMenuItemCount(hMenu);
            for (int i = 0; i < n; i++) list.Add(MenuText(hMenu, i).Replace("&", ""));
            return list;
        }

        // Second way to create a note: ask Windows' own "New" menu handler (CLSID_NewMenu, the handler behind
        // Explorer's New submenu) to run the entry for our file type, the same thing a user clicks.
        // Returns a log of what happened. If siteOnView is true the handler is given the active shell view as its
        // site, which is how Explorer itself hosts it, so it can select the new file and start the rename.
        public static List<string> InvokeNewMenuEntry(object webBrowser, string folderPath, string entryText, bool siteOnView)
        {
            var log = new List<string>();
            var browser = GetShellBrowser(webBrowser);
            var view = GetActiveShellView(browser);
            IntPtr tabHwnd; browser.GetWindow(out tabHwnd);
            IntPtr pidl; uint attrs;
            int hr = SHParseDisplayName(folderPath, IntPtr.Zero, out pidl, 0, out attrs);
            if (hr != 0) { log.Add("SHParseDisplayName failed 0x" + hr.ToString("X8")); return log; }
            var clsid = new Guid("D969A300-E7FF-11d0-A93B-00A0C90F2719");
            object handler = Activator.CreateInstance(Type.GetTypeFromCLSID(clsid));
            try
            {
                if (siteOnView)
                {
                    hr = ((IObjectWithSite)handler).SetSite(view);
                    log.Add("SetSite(view) hr=0x" + hr.ToString("X8"));
                }
                hr = ((IShellExtInit)handler).Initialize(pidl, IntPtr.Zero, IntPtr.Zero);
                log.Add("Initialize hr=0x" + hr.ToString("X8"));
                var cm = (IContextMenu)handler;
                IntPtr hmenu = CreatePopupMenu();
                hr = cm.QueryContextMenu(hmenu, 0, 1, 0x7FFF, 0);
                log.Add("QueryContextMenu hr=0x" + hr.ToString("X8") + " top items: " + string.Join(" | ", MenuItems(hmenu)));
                int n = GetMenuItemCount(hmenu);
                for (int i = 0; i < n; i++)
                {
                    IntPtr sub = GetSubMenu(hmenu, i);
                    if (sub == IntPtr.Zero) continue;
                    // The submenu fills itself when it is about to show. Send it that message.
                    var cm2 = handler as IContextMenu2;
                    if (cm2 != null) { hr = cm2.HandleMenuMsg(0x0117 /* WM_INITMENUPOPUP */, sub, (IntPtr)i); log.Add("WM_INITMENUPOPUP hr=0x" + hr.ToString("X8")); }
                    var items = MenuItems(sub);
                    log.Add("submenu '" + MenuText(hmenu, i).Replace("&", "") + "': " + string.Join(" | ", items));
                    for (int j = 0; j < items.Count; j++)
                    {
                        if (!string.Equals(items[j], entryText, StringComparison.OrdinalIgnoreCase)) continue;
                        uint id = GetMenuItemID(sub, j);
                        var ici = new CMINVOKECOMMANDINFO();
                        ici.cbSize = (uint)Marshal.SizeOf(ici);
                        ici.hwnd = tabHwnd;
                        ici.lpVerb = (IntPtr)(id - 1);
                        ici.nShow = 1;
                        hr = cm.InvokeCommand(ref ici);
                        log.Add("InvokeCommand id=" + id + " hr=0x" + hr.ToString("X8"));
                    }
                }
                DestroyMenu(hmenu);
            }
            finally
            {
                CoTaskMemFree(pidl);
                Marshal.ReleaseComObject(handler);
            }
            return log;
        }

        public static readonly Guid SID_STopLevelBrowser = new Guid("4C96BE40-915C-11CF-99D3-00AA004AE837");
        public static readonly Guid IID_IShellBrowser = new Guid("000214E2-0000-0000-C000-000000000046");
        public static readonly Guid IID_IShellFolder = new Guid("000214E6-0000-0000-C000-000000000046");

        public const uint SHGDN_NORMAL = 0x0000;
        public const uint SHGDN_INFOLDER = 0x0001;
        public const uint SHGDN_FORPARSING = 0x8000;
        public const uint SVGIO_ALLVIEW = 0x00000002;

        public const uint SVSI_SELECT = 0x1;
        public const uint SVSI_EDIT = 0x3;
        public const uint SVSI_DESELECTOTHERS = 0x4;
        public const uint SVSI_ENSUREVISIBLE = 0x8;
        public const uint SVSI_FOCUSED = 0x10;

        public const uint SHGFI_ICON = 0x100;
        public const uint SHGFI_DISPLAYNAME = 0x200;
        public const uint SHGFI_TYPENAME = 0x400;
        public const uint SHGFI_LARGEICON = 0x0;
        public const uint SHGFI_SMALLICON = 0x1;
        public const uint SHGFI_SYSICONINDEX = 0x4000;

        [DllImport("shlwapi.dll", CharSet = CharSet.Unicode)]
        public static extern int StrCmpLogicalW(string psz1, string psz2);

        [DllImport("shlwapi.dll", CharSet = CharSet.Unicode)]
        public static extern int StrRetToBufW(ref STRRET pstr, IntPtr pidl, StringBuilder pszBuf, uint cchBuf);

        [DllImport("shell32.dll", CharSet = CharSet.Unicode)]
        public static extern IntPtr SHGetFileInfoW(string pszPath, uint dwFileAttributes, ref SHFILEINFO psfi, uint cbFileInfo, uint uFlags);

        [DllImport("shell32.dll")]
        public static extern void SHChangeNotify(int wEventId, uint uFlags, IntPtr dwItem1, IntPtr dwItem2);

        [DllImport("ole32.dll")]
        public static extern void CoTaskMemFree(IntPtr pv);

        [DllImport("user32.dll")]
        public static extern bool IsWindowVisible(IntPtr hWnd);

        [DllImport("user32.dll")]
        public static extern IntPtr GetForegroundWindow();

        [DllImport("user32.dll")]
        public static extern bool SetForegroundWindow(IntPtr hWnd);

        [DllImport("user32.dll")]
        public static extern IntPtr GetAncestor(IntPtr hwnd, uint gaFlags);

        [DllImport("user32.dll", CharSet = CharSet.Unicode)]
        public static extern int GetClassNameW(IntPtr hWnd, StringBuilder lpClassName, int nMaxCount);

        [DllImport("user32.dll")]
        public static extern bool DestroyIcon(IntPtr hIcon);

        [StructLayout(LayoutKind.Sequential)]
        public struct RECT { public int left, top, right, bottom; }

        [DllImport("user32.dll")]
        public static extern bool GetWindowRect(IntPtr hWnd, out RECT lpRect);

        [StructLayout(LayoutKind.Sequential)]
        public struct GUITHREADINFO
        {
            public int cbSize; public int flags; public IntPtr hwndActive; public IntPtr hwndFocus; public IntPtr hwndCapture;
            public IntPtr hwndMenuOwner; public IntPtr hwndMoveSize; public IntPtr hwndCaret; public RECT rcCaret;
        }

        [DllImport("user32.dll")] public static extern bool GetGUIThreadInfo(uint idThread, ref GUITHREADINFO lpgui);
        [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint pid);
        [DllImport("user32.dll")] public static extern IntPtr GetParent(IntPtr hWnd);
        [DllImport("user32.dll")] public static extern IntPtr GetWindow(IntPtr hWnd, uint uCmd);
        [DllImport("user32.dll")] public static extern int GetWindowLongW(IntPtr hWnd, int nIndex);
        [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr SendMessageW(IntPtr hWnd, uint Msg, IntPtr wParam, string lParam);
        [DllImport("user32.dll")] public static extern IntPtr SendMessageW(IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam);
        [DllImport("user32.dll")] public static extern bool PostMessageW(IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam);
        [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr hwnd, IntPtr hdcBlt, uint nFlags);
        [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetWindowTextW(IntPtr hWnd, StringBuilder lpString, int nMaxCount);

        // The window with keyboard focus on the thread that owns hwnd, and the ShellTabWindowClass above it, if any.
        public static string FocusInfo(IntPtr hwnd)
        {
            uint pid; uint tid = GetWindowThreadProcessId(hwnd, out pid);
            var gti = new GUITHREADINFO(); gti.cbSize = Marshal.SizeOf(gti);
            if (!GetGUIThreadInfo(tid, ref gti)) return "GetGUIThreadInfo failed";
            IntPtr tab = TabWindowAbove(gti.hwndFocus);
            return "active=" + gti.hwndActive + " focus=" + gti.hwndFocus + " (" + (gti.hwndFocus == IntPtr.Zero ? "" : ClassName(gti.hwndFocus)) + ") tabOfFocus=" + tab;
        }

        public static IntPtr TabWindowAbove(IntPtr hwnd)
        {
            for (IntPtr h = hwnd; h != IntPtr.Zero; h = GetParent(h)) { if (ClassName(h) == "ShellTabWindowClass") return h; }
            return IntPtr.Zero;
        }

        public static string Describe(IntPtr h)
        {
            RECT r; GetWindowRect(h, out r);
            int style = GetWindowLongW(h, -16);
            return string.Format("{0} {1} visible={2} styleVisibleBit={3} rect=({4},{5})-({6},{7})", h, ClassName(h), IsWindowVisible(h), (style & 0x10000000) != 0, r.left, r.top, r.right, r.bottom);
        }

        // Direct children of hwnd in Z order, top first.
        public static List<IntPtr> ChildrenInZOrder(IntPtr hwnd)
        {
            var list = new List<IntPtr>();
            for (IntPtr h = GetWindow(hwnd, 5 /* GW_CHILD */); h != IntPtr.Zero; h = GetWindow(h, 2 /* GW_HWNDNEXT */)) list.Add(h);
            return list;
        }

        public static IntPtr ShellViewWindow(object webBrowser)
        {
            IntPtr h; GetActiveShellView(GetShellBrowser(webBrowser)).GetWindow(out h); return h;
        }

        [DllImport("user32.dll")]
        public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);

        [DllImport("user32.dll")]
        public static extern bool MoveWindow(IntPtr hWnd, int X, int Y, int nWidth, int nHeight, bool bRepaint);

        [DllImport("user32.dll")]
        public static extern void keybd_event(byte bVk, byte bScan, uint dwFlags, UIntPtr dwExtraInfo);

        // ASSOCSTR values from shlwapi.h
        public const int ASSOCSTR_COMMAND = 1, ASSOCSTR_EXECUTABLE = 2, ASSOCSTR_FRIENDLYDOCNAME = 3, ASSOCSTR_FRIENDLYAPPNAME = 4,
            ASSOCSTR_DEFAULTICON = 15, ASSOCSTR_SHELLEXTENSION = 16, ASSOCSTR_PROGID = 20, ASSOCSTR_CONTENTTYPE = 14;

        [DllImport("shlwapi.dll", CharSet = CharSet.Unicode)]
        public static extern int AssocQueryStringW(uint flags, int str, string pszAssoc, string pszExtra, StringBuilder pszOut, ref uint pcchOut);

        public static string AssocString(string ext, int which, string extra)
        {
            var sb = new StringBuilder(2048);
            uint cch = (uint)sb.Capacity;
            int hr = AssocQueryStringW(0x40 /* ASSOCF_NOTRUNCATE */, which, ext, extra, sb, ref cch);
            return hr == 0 ? sb.ToString() : "<none, hr=0x" + hr.ToString("X8") + ">";
        }

        public static bool BringToFront(IntPtr hwnd)
        {
            // Pressing and releasing Alt first lets a background process take the foreground.
            keybd_event(0x12, 0, 0, UIntPtr.Zero);
            keybd_event(0x12, 0, 2, UIntPtr.Zero);
            ShowWindow(hwnd, 9 /* SW_RESTORE */);
            return SetForegroundWindow(hwnd);
        }

        public delegate bool EnumChildProc(IntPtr hwnd, IntPtr lParam);

        [DllImport("user32.dll")]
        public static extern bool EnumChildWindows(IntPtr hwndParent, EnumChildProc lpEnumFunc, IntPtr lParam);

        public static string ClassName(IntPtr hwnd)
        {
            var sb = new StringBuilder(256);
            GetClassNameW(hwnd, sb, sb.Capacity);
            return sb.ToString();
        }

        // Every child window of hwnd whose class name matches, visible or not.
        public static List<IntPtr> FindChildrenByClass(IntPtr hwnd, string className)
        {
            var found = new List<IntPtr>();
            EnumChildWindows(hwnd, (h, l) => { if (ClassName(h) == className) found.Add(h); return true; }, IntPtr.Zero);
            return found;
        }

        // The IShellBrowser behind one ShellWindows entry (an IWebBrowser2 object).
        public static IShellBrowser GetShellBrowser(object webBrowser)
        {
            var sp = (IServiceProvider)webBrowser;
            Guid sid = SID_STopLevelBrowser, iid = IID_IShellBrowser;
            IntPtr p;
            int hr = sp.QueryService(ref sid, ref iid, out p);
            if (hr != 0) Marshal.ThrowExceptionForHR(hr);
            return (IShellBrowser)Marshal.GetObjectForIUnknown(p);
        }

        public static IShellView GetActiveShellView(IShellBrowser browser)
        {
            IShellView view;
            int hr = browser.QueryActiveShellView(out view);
            if (hr != 0) Marshal.ThrowExceptionForHR(hr);
            return view;
        }

        // The window that holds this tab's content. On Windows 11 its class is ShellTabWindowClass.
        public static IntPtr GetTabWindow(object webBrowser)
        {
            IntPtr h;
            GetShellBrowser(webBrowser).GetWindow(out h);
            return h;
        }

        // Names of the items as the view shows them, in the view's own order.
        // Each entry is "display name" + '	' + "parsing name" (the real file name).
        public static List<string> GetItemsInViewOrder(object webBrowser)
        {
            var view = GetActiveShellView(GetShellBrowser(webBrowser));
            var result = new List<string>();
            var fv = (IFolderView)view;
            IntPtr pFolder;
            Guid iid = IID_IShellFolder;
            int hr = fv.GetFolder(ref iid, out pFolder);
            if (hr != 0) Marshal.ThrowExceptionForHR(hr);
            var folder = (IShellFolder)Marshal.GetObjectForIUnknown(pFolder);
            int count;
            fv.ItemCount(SVGIO_ALLVIEW, out count);
            for (int i = 0; i < count; i++)
            {
                IntPtr pidl;
                if (fv.Item(i, out pidl) != 0) continue;
                try
                {
                    result.Add(NameOf(folder, pidl, SHGDN_INFOLDER) + "	" + NameOf(folder, pidl, SHGDN_INFOLDER | SHGDN_FORPARSING));
                }
                finally { CoTaskMemFree(pidl); }
            }
            return result;
        }

        // Select one item by its real file name and, if edit is true, put it into rename mode. Returns the HRESULT,
        // or 1 (S_FALSE) when the view does not list the item yet.
        public static int SelectItemForEdit(object webBrowser, string fileName, bool edit)
        {
            var view = GetActiveShellView(GetShellBrowser(webBrowser));
            var fv = (IFolderView)view;
            IntPtr pFolder;
            Guid iid = IID_IShellFolder;
            int hr = fv.GetFolder(ref iid, out pFolder);
            if (hr != 0) return hr;
            var folder = (IShellFolder)Marshal.GetObjectForIUnknown(pFolder);
            int count;
            fv.ItemCount(SVGIO_ALLVIEW, out count);
            for (int i = 0; i < count; i++)
            {
                IntPtr pidl;
                if (fv.Item(i, out pidl) != 0) continue;
                try
                {
                    if (string.Equals(NameOf(folder, pidl, SHGDN_INFOLDER | SHGDN_FORPARSING), fileName, StringComparison.OrdinalIgnoreCase))
                    {
                        uint flags = SVSI_SELECT | SVSI_DESELECTOTHERS | SVSI_ENSUREVISIBLE | SVSI_FOCUSED;
                        if (edit) flags |= SVSI_EDIT;
                        return view.SelectItem(pidl, flags);
                    }
                }
                finally { CoTaskMemFree(pidl); }
            }
            return 1;
        }

        public static string NameOf(IShellFolder folder, IntPtr pidl, uint flags)
        {
            STRRET sr;
            int hr = folder.GetDisplayNameOf(pidl, flags, out sr);
            if (hr != 0) return "<error " + hr.ToString("X") + ">";
            var sb = new StringBuilder(1024);
            StrRetToBufW(ref sr, pidl, sb, (uint)sb.Capacity);
            return sb.ToString();
        }

        // Select one item by its real file name and put it into rename mode. Returns the HRESULT.
        public static string DisplayNameAsExplorerShows(string path)
        {
            var info = new SHFILEINFO();
            SHGetFileInfoW(path, 0, ref info, (uint)Marshal.SizeOf(info), SHGFI_DISPLAYNAME | SHGFI_TYPENAME);
            return info.szDisplayName + "\t" + info.szTypeName;
        }

        public static IntPtr IconHandle(string path, bool large)
        {
            var info = new SHFILEINFO();
            SHGetFileInfoW(path, 0, ref info, (uint)Marshal.SizeOf(info), SHGFI_ICON | (large ? SHGFI_LARGEICON : SHGFI_SMALLICON));
            return info.hIcon;
        }

        public static int IconIndex(string path)
        {
            var info = new SHFILEINFO();
            SHGetFileInfoW(path, 0, ref info, (uint)Marshal.SizeOf(info), SHGFI_SYSICONINDEX | SHGFI_SMALLICON);
            return info.iIcon;
        }
    }
}
'@

if (-not ('ExplorerNoteExperiments.Native' -as [type])) {
    Add-Type -TypeDefinition $source -Language CSharp
}

# One object per open Explorer folder view (one per tab on Windows 11).
function Get-ExplorerViews {
    $shell = New-Object -ComObject Shell.Application
    $foreground = [ExplorerNoteExperiments.Native]::GetForegroundWindow()
    foreach ($w in @($shell.Windows())) {
        $path = $null
        try {
            if ($w.Document -and $w.Document.Folder -and $w.Document.Folder.Self) { $path = $w.Document.Folder.Self.Path }
        } catch { }
        $name = $null
        try { $name = [System.IO.Path]::GetFileName($w.FullName) } catch { }
        if ($name -ne 'explorer.exe') { continue }
        $tabHwnd = [IntPtr]::Zero; $visible = $false; $err = $null
        try {
            $tabHwnd = [ExplorerNoteExperiments.Native]::GetTabWindow($w)
            $visible = [ExplorerNoteExperiments.Native]::IsWindowVisible($tabHwnd)
        } catch { $err = $_.Exception.GetBaseException().Message }
        [pscustomobject]@{
            Hwnd         = [IntPtr]$w.HWND
            IsForeground = ([IntPtr]$w.HWND -eq $foreground)
            TabHwnd      = $tabHwnd
            TabClass     = if ($tabHwnd -ne [IntPtr]::Zero) { [ExplorerNoteExperiments.Native]::ClassName($tabHwnd) } else { '' }
            TabVisible   = $visible
            Path         = $path
            LocationUrl  = $w.LocationURL
            Window       = $w
            Error        = $err
        }
    }
}

function Get-ViewItemsInOrder($viewInfo) {
    foreach ($line in [ExplorerNoteExperiments.Native]::GetItemsInViewOrder($viewInfo.Window)) {
        $parts = $line.Split("`t")
        [pscustomobject]@{ Display = $parts[0]; FileName = $parts[1] }
    }
}

function Compare-Logical([string]$a, [string]$b) {
    [ExplorerNoteExperiments.Native]::StrCmpLogicalW($a, $b)
}

function Sort-Logical([string[]]$names) {
    $list = [System.Collections.Generic.List[string]]::new()
    $names | ForEach-Object { $list.Add($_) }
    $cmp = [System.Comparison[string]]{ param($x, $y) [ExplorerNoteExperiments.Native]::StrCmpLogicalW($x, $y) }
    $list.Sort($cmp)
    $list
}

# Opens an Explorer window on a folder and waits until ShellWindows lists it. Returns the view info.
function Open-ExplorerOn([string]$path, [int]$timeoutSeconds = 15) {
    $full = (Resolve-Path $path).Path.TrimEnd('\')
    $before = @(Get-ExplorerViews | Where-Object { $_.Path -and $_.Path.TrimEnd('\') -ieq $full } | ForEach-Object { $_.TabHwnd })
    Start-Process explorer.exe -ArgumentList "`"$full`"" | Out-Null
    $deadline = (Get-Date).AddSeconds($timeoutSeconds)
    while ((Get-Date) -lt $deadline) {
        Start-Sleep -Milliseconds 250
        $v = Get-ExplorerViews | Where-Object { $_.Path -and $_.Path.TrimEnd('\') -ieq $full -and ($before -notcontains $_.TabHwnd) } | Select-Object -First 1
        if ($v) { return $v }
    }
    throw "Explorer did not open $full within $timeoutSeconds seconds"
}

function Close-ExplorerViewsUnder([string]$root) {
    $full = (Resolve-Path $root).Path.TrimEnd('\')
    foreach ($v in Get-ExplorerViews) {
        if ($v.Path -and $v.Path.StartsWith($full, [System.StringComparison]::OrdinalIgnoreCase)) {
            try { $v.Window.Quit() } catch { }
        }
    }
}

function Save-WindowScreenshot([IntPtr]$hwnd, [string]$path) {
    Add-Type -AssemblyName System.Drawing
    $r = New-Object ExplorerNoteExperiments.Native+RECT
    [ExplorerNoteExperiments.Native]::GetWindowRect($hwnd, [ref]$r) | Out-Null
    $w = $r.right - $r.left; $h = $r.bottom - $r.top
    $bmp = New-Object System.Drawing.Bitmap $w, $h
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.CopyFromScreen($r.left, $r.top, 0, 0, $bmp.Size)
    $g.Dispose()
    $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
}

function Get-AssocInfo([string]$ext) {
    $N = [ExplorerNoteExperiments.Native]
    [pscustomobject]@{
        ProgId          = $N::AssocString($ext, $N::ASSOCSTR_PROGID, $null)
        FriendlyDocName = $N::AssocString($ext, $N::ASSOCSTR_FRIENDLYDOCNAME, $null)
        FriendlyAppName = $N::AssocString($ext, $N::ASSOCSTR_FRIENDLYAPPNAME, $null)
        Command         = $N::AssocString($ext, $N::ASSOCSTR_COMMAND, $null)
        DefaultIcon     = $N::AssocString($ext, $N::ASSOCSTR_DEFAULTICON, $null)
        ContentType     = $N::AssocString($ext, $N::ASSOCSTR_CONTENTTYPE, $null)
        PreviewHandler  = $N::AssocString($ext, $N::ASSOCSTR_SHELLEXTENSION, '{8895b1c6-b41f-4c1c-a562-0d564250836f}')
    }
}

# UI Automation helpers. Targeted at one window; they send no keystrokes.
function Initialize-Uia { Add-Type -AssemblyName UIAutomationClient; Add-Type -AssemblyName UIAutomationTypes }

function Add-ExplorerTab([IntPtr]$hwnd) {
    Initialize-Uia
    $root = [System.Windows.Automation.AutomationElement]::FromHandle($hwnd)
    $cond = New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::AutomationIdProperty, 'AddButton')
    $btn = $root.FindFirst([System.Windows.Automation.TreeScope]::Descendants, $cond)
    if (-not $btn) { throw 'Add new tab button not found' }
    $btn.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern).Invoke()
}

function Get-ExplorerTabItems([IntPtr]$hwnd) {
    Initialize-Uia
    $root = [System.Windows.Automation.AutomationElement]::FromHandle($hwnd)
    $cond = New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ControlTypeProperty, [System.Windows.Automation.ControlType]::TabItem)
    foreach ($t in $root.FindAll([System.Windows.Automation.TreeScope]::Descendants, $cond)) {
        $sel = $null
        try { $sel = $t.GetCurrentPattern([System.Windows.Automation.SelectionItemPattern]::Pattern) } catch { }
        [pscustomobject]@{ Name = $t.Current.Name; Selected = if ($sel) { $sel.Current.IsSelected } else { $null }; Element = $t }
    }
}

function Select-ExplorerTab([IntPtr]$hwnd, [string]$name) {
    $t = Get-ExplorerTabItems $hwnd | Where-Object { $_.Name -eq $name } | Select-Object -First 1
    if (-not $t) { throw "Tab '$name' not found" }
    $t.Element.GetCurrentPattern([System.Windows.Automation.SelectionItemPattern]::Pattern).Select()
}
