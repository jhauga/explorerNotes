using System.Runtime.InteropServices;

namespace ExplorerNote.App;

/// <summary>
/// File Explorer's rename box: the edit box it shows while a name is typed. In a folder window it is an Edit window
/// whose parent is a CtrlNotifySink; on the desktop, an Edit window whose parent is the desktop's SysListView32
/// (measured in Windows Sandbox, PLAN.md section 5.7). Finding it reads only the window tree, which sends File Explorer
/// no message, so it cannot be held up by a File Explorer that does not answer.
/// </summary>
internal static unsafe class RenameBox
{
    /// <summary>The rename box open in a File Explorer window or on the desktop, or 0.</summary>
    public static nint Find(nint window)
    {
        foreach (nint root in Roots(window))
        {
            foreach (nint child in Children(root))
            {
                if (NativeMethods.IsWindowVisible(child)
                    && NativeMethods.ClassName(child) == "Edit"
                    && NativeMethods.ClassName(NativeMethods.GetParent(child)) is "CtrlNotifySink" or "SysListView32")
                {
                    return child;
                }
            }
        }

        return 0;
    }

    /// <summary>Whether a rename box found earlier is still open.</summary>
    public static bool IsOpen(nint box) =>
        box != 0 && NativeMethods.IsWindowVisible(box) && NativeMethods.ClassName(box) == "Edit";

    // The desktop's list can sit under Progman or under one of the WorkerW windows File Explorer makes, so on the
    // desktop all of them are searched.
    private static List<nint> Roots(nint window)
    {
        if (NativeMethods.ClassName(window) is not ("Progman" or "WorkerW"))
        {
            return [window];
        }

        List<nint> all = Collect(static (callback, state) => NativeMethods.EnumWindows(callback, state));
        return [.. all.Where(w => NativeMethods.ClassName(w) is "Progman" or "WorkerW")];
    }

    private static List<nint> Children(nint parent) =>
        Collect((callback, state) => NativeMethods.EnumChildWindows(parent, callback, state));

    private static List<nint> Collect(Func<nint, nint, bool> enumerate)
    {
        var found = new List<nint>();
        GCHandle handle = GCHandle.Alloc(found);
        try
        {
            _ = enumerate((nint)(delegate* unmanaged<nint, nint, int>)&OnWindow, GCHandle.ToIntPtr(handle));
        }
        finally
        {
            handle.Free();
        }

        return found;
    }

    [UnmanagedCallersOnly]
    private static int OnWindow(nint hwnd, nint state)
    {
        if (GCHandle.FromIntPtr(state).Target is List<nint> found)
        {
            found.Add(hwnd);
        }

        return 1;
    }
}

internal static partial class NativeMethods
{
    public const int ShcneRenameItem = 0x00000001;
    public const int ShcneCreate = 0x00000002;
    public const uint ShcnfPathW = 0x0005;
    public const uint ShcnfFlushNoWait = 0x3000;

    [LibraryImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool EnumWindows(nint callback, nint state);

    [LibraryImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool EnumChildWindows(nint parent, nint callback, nint state);

    [LibraryImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool IsWindowVisible(nint hwnd);

    [LibraryImport("user32.dll")]
    public static partial nint GetParent(nint hwnd);

    /// <summary>Tells File Explorer about a change to files, so its views show it at once.</summary>
    [LibraryImport("shell32.dll", EntryPoint = "SHChangeNotify", StringMarshalling = StringMarshalling.Utf16)]
    public static partial void SHChangeNotifyPaths(int eventId, uint flags, string item1, string? item2);
}
