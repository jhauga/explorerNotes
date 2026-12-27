using System.Runtime.InteropServices;

namespace ExplorerNote.App;

/// <summary>Where a new note would go: one File Explorer tab or the desktop, and the folder it shows.</summary>
internal sealed record ExplorerTarget(object Browser, string Path, bool IsFileSystem, bool IsDesktop);

/// <summary>
/// Talks to File Explorer through its documented automation objects: ShellWindows lists every open folder view, one
/// per tab on Windows 11; IShellBrowser and IShellView reach one view; the view's SelectItem call with the edit flag
/// starts a rename, the same as pressing F2. Experiment A in PLAN.md confirmed each step on this machine.
/// </summary>
internal static class ExplorerShell
{
    private const uint ShellWindowsDesktop = 8;
    private const uint FindNeedDispatch = 1;
    private const uint GetChild = 5;
    private const uint GetNext = 2;
    private const uint AllViewItems = 2;
    private const uint InFolderForParsing = 0x8001;

    private const uint SelectFlags = 0x1 | 0x4 | 0x8 | 0x10; // select, deselect others, ensure visible, focus
    private const uint EditFlag = 0x3;

    private static readonly Guid ShellWindowsClass = new("9BA05972-F6A8-11CF-A442-00A0C90A8F39");
    private static readonly Guid TopLevelBrowserService = new("4C96BE40-915C-11CF-99D3-00AA004AE837");
    private static readonly Guid ShellBrowserInterface = new("000214E2-0000-0000-C000-000000000046");
    private static readonly Guid ShellFolderInterface = new("000214E6-0000-0000-C000-000000000046");

    /// <summary>
    /// The view the hotkey acts on for a top-level window: the active tab of a File Explorer window, found as the tab
    /// window that comes first in Z order, or the desktop. Null when no view matches.
    /// </summary>
    public static ExplorerTarget? FindTarget(nint window)
    {
        dynamic shellWindows = Activator.CreateInstance(Type.GetTypeFromCLSID(ShellWindowsClass)!)!;
        string windowClass = NativeMethods.ClassName(window);
        if (windowClass is "Progman" or "WorkerW")
        {
            object location = null!;
            object root = null!;
            int desktopWindow = 0;
            object? desktop = shellWindows.FindWindowSW(ref location, ref root, (int)ShellWindowsDesktop, ref desktopWindow, (int)FindNeedDispatch);
            return desktop is null ? null : Describe(desktop, isDesktop: true);
        }

        nint activeTab = FirstTabInZOrder(window);
        int count = shellWindows.Count;
        var seen = new List<string>();
        for (int i = 0; i < count; i++)
        {
            object? view = shellWindows.Item(i);
            if (view is null)
            {
                continue;
            }

            try
            {
                if ((nint)(long)((dynamic)view).HWND != window)
                {
                    continue;
                }

                nint tab = TabWindow(view);
                seen.Add($"0x{tab:X}");
                if (activeTab == 0 || tab == activeTab)
                {
                    return Describe(view, isDesktop: false);
                }
            }
            catch (COMException ex)
            {
                // A view that is closing as it is asked. Skip it.
                AppLog.Write(LogLevel.Detail, $"view {i} skipped: 0x{ex.HResult:X}");
            }
        }

        AppLog.Write(LogLevel.Info, $"no view for window 0x{window:X}: first tab in Z order 0x{activeTab:X}, tabs of its views {string.Join(", ", seen)}");
        return null;
    }

    /// <summary>
    /// Selects a file in the view and, when <paramref name="edit"/> is true, opens its name for editing. Returns 0 on
    /// success, 1 when the view does not list the file yet, or the error Windows gave.
    /// </summary>
    public static unsafe int SelectItem(ExplorerTarget target, string fileName, bool edit)
    {
        IShellBrowser browser = Browser(target.Browser);
        int hr = browser.QueryActiveShellView(out IShellView view);
        if (hr != 0)
        {
            return hr;
        }

        var folderView = (IFolderView)view;
        Guid folderInterface = ShellFolderInterface;
        hr = folderView.GetFolder(ref folderInterface, out nint folderPointer);
        if (hr != 0)
        {
            return hr;
        }

        var folder = (IShellFolder)Marshal.GetObjectForIUnknown(folderPointer);
        Marshal.Release(folderPointer);
        _ = folderView.ItemCount(AllViewItems, out int count);
        for (int i = 0; i < count; i++)
        {
            if (folderView.Item(i, out nint pidl) != 0)
            {
                continue;
            }

            try
            {
                if (string.Equals(ParsingName(folder, pidl), fileName, StringComparison.OrdinalIgnoreCase))
                {
                    return view.SelectItem(pidl, SelectFlags | (edit ? EditFlag : 0));
                }
            }
            finally
            {
                NativeMethods.CoTaskMemFree(pidl);
            }
        }

        return 1;
    }

    private static ExplorerTarget? Describe(object view, bool isDesktop)
    {
        dynamic self = ((dynamic)view).Document.Folder.Self;
        string path = self.Path;
        bool isFileSystem = self.IsFileSystem;
        return new ExplorerTarget(view, path, isFileSystem, isDesktop);
    }

    private static IShellBrowser Browser(object view)
    {
        var provider = (IShellServiceProvider)view;
        Guid service = TopLevelBrowserService;
        Guid shellBrowser = ShellBrowserInterface;
        Marshal.ThrowExceptionForHR(provider.QueryService(ref service, ref shellBrowser, out nint pointer));
        try
        {
            return (IShellBrowser)Marshal.GetObjectForIUnknown(pointer);
        }
        finally
        {
            Marshal.Release(pointer);
        }
    }

    private static nint TabWindow(object view)
    {
        _ = Browser(view).GetWindow(out nint hwnd);
        return hwnd;
    }

    private static nint FirstTabInZOrder(nint window)
    {
        for (nint child = NativeMethods.GetWindow(window, GetChild); child != 0; child = NativeMethods.GetWindow(child, GetNext))
        {
            if (NativeMethods.ClassName(child) == "ShellTabWindowClass")
            {
                return child;
            }
        }

        return 0;
    }

    private static unsafe string ParsingName(IShellFolder folder, nint pidl)
    {
        if (folder.GetDisplayNameOf(pidl, InFolderForParsing, out StrRet name) != 0)
        {
            return string.Empty;
        }

        char* buffer = stackalloc char[1024];
        return NativeMethods.StrRetToBufW(&name, pidl, buffer, 1024) == 0 ? new string(buffer) : string.Empty;
    }
}
