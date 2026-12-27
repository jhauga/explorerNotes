using System.Runtime.InteropServices;
using Microsoft.UI.Dispatching;

namespace ExplorerNote.App;

/// <summary>
/// Reports a mouse button pressed anywhere outside this app's windows, through Windows' documented low-level mouse
/// hook. The click still reaches whatever was clicked. A press inside the note, including its see-through margin, or
/// inside any other window of this app, such as a menu the note opened, is not outside. A press that starts a drag
/// inside the note ends outside it, so a drag is never reported.
/// </summary>
internal sealed unsafe class ClickOutsideWatcher : IDisposable
{
    private static ClickOutsideWatcher? s_current;

    private readonly DispatcherQueue _queue;
    private readonly uint _processId = (uint)Environment.ProcessId;
    private nint _hook;

    public ClickOutsideWatcher(DispatcherQueue queue)
    {
        _queue = queue;
        s_current = this;
        _hook = NativeMethods.SetWindowsHookExW(NativeMethods.WhMouseLl, &OnMouse, NativeMethods.GetModuleHandleW(null), 0);
    }

    public event EventHandler? ClickedOutside;

    public void Dispose()
    {
        if (_hook != 0)
        {
            _ = NativeMethods.UnhookWindowsHookEx(_hook);
            _hook = 0;
        }

        if (s_current == this)
        {
            s_current = null;
        }
    }

    [UnmanagedCallersOnly]
    private static nint OnMouse(int code, nint message, nint info)
    {
        ClickOutsideWatcher? watcher = s_current;
        if (code >= 0 && watcher is not null && IsButtonDown((int)message))
        {
            var hookInfo = (NativeMethods.MouseLowLevelHookInfo*)info;
            nint clicked = NativeMethods.WindowFromPoint(hookInfo->Pt);
            nint top = clicked == 0 ? 0 : NativeMethods.GetAncestor(clicked, NativeMethods.GaRoot);
            _ = NativeMethods.GetWindowThreadProcessId(top, out uint owner);
            if (owner != watcher._processId)
            {
                DebugLog.Write($"button press 0x{(int)message:X} outside at {hookInfo->Pt.X},{hookInfo->Pt.Y} on a window of process {owner}, flags 0x{hookInfo->Flags:X}");
                watcher._queue.TryEnqueue(() => watcher.ClickedOutside?.Invoke(watcher, EventArgs.Empty));
            }
        }

        return NativeMethods.CallNextHookEx(0, code, message, info);
    }

    private static bool IsButtonDown(int message) =>
        message is NativeMethods.WmLButtonDown or NativeMethods.WmRButtonDown or NativeMethods.WmMButtonDown or NativeMethods.WmXButtonDown;
}
