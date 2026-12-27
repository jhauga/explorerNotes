using System.Runtime.InteropServices;
using Microsoft.UI.Dispatching;

namespace ExplorerNote.App;

/// <summary>
/// Reports a mouse button pressed outside this app's windows while one of them is the active window, through Windows'
/// documented low-level mouse hook. The click still reaches whatever was clicked. A press inside the note, including
/// its see-through margin, or inside any other window of this app, such as a menu the note opened, is not outside. A
/// press that starts a drag inside the note ends outside it, so a drag is never reported. Whether the note is active is
/// read at the moment of each press, so a press while another program is active, such as on the note's own taskbar
/// button to bring it forward, never closes it (PLAN.md section 5.4). The note starts the watcher as it opens.
/// </summary>
internal sealed unsafe class ClickOutsideWatcher : IDisposable
{
    private static ClickOutsideWatcher? s_current;

    private readonly DispatcherQueue _queue;
    private readonly uint _processId = (uint)Environment.ProcessId;
    private nint _hook;
    private bool _disposed;

    public ClickOutsideWatcher(DispatcherQueue queue) => _queue = queue;

    public event EventHandler? ClickedOutside;

    /// <summary>Starts watching.</summary>
    public void Start()
    {
        if (_disposed || _hook != 0)
        {
            return;
        }

        s_current = this;
        _hook = NativeMethods.SetWindowsHookExW(NativeMethods.WhMouseLl, &OnMouse, NativeMethods.GetModuleHandleW(null), 0);
        AppLog.Write(LogLevel.Detail, $"watching for clicks outside: {_hook != 0}");
    }

    /// <summary>Stops watching.</summary>
    public void Stop()
    {
        if (_hook != 0)
        {
            _ = NativeMethods.UnhookWindowsHookEx(_hook);
            _hook = 0;
            AppLog.Write(LogLevel.Detail, "no longer watching for clicks outside");
        }

        if (s_current == this)
        {
            s_current = null;
        }
    }

    public void Dispose()
    {
        _disposed = true;
        Stop();
    }

    [UnmanagedCallersOnly]
    private static nint OnMouse(int code, nint message, nint info)
    {
        try
        {
            ClickOutsideWatcher? watcher = s_current;
            if (code >= 0 && watcher is not null && IsButtonDown((int)message))
            {
                var hookInfo = (NativeMethods.MouseLowLevelHookInfo*)info;
                nint clicked = NativeMethods.WindowFromPoint(hookInfo->Pt);
                nint top = clicked == 0 ? 0 : NativeMethods.GetAncestor(clicked, NativeMethods.GaRoot);
                _ = NativeMethods.GetWindowThreadProcessId(top, out uint owner);

                // Only a press made while one of this app's windows is the active window counts: the press that takes
                // the front away from the note is made while the note still has it.
                _ = NativeMethods.GetWindowThreadProcessId(NativeMethods.GetForegroundWindow(), out uint active);
                if (owner != watcher._processId && active == watcher._processId)
                {
                    AppLog.Write(LogLevel.Detail, $"button press 0x{(int)message:X} outside at {hookInfo->Pt.X},{hookInfo->Pt.Y} on a window of process {owner}, flags 0x{hookInfo->Flags:X}");
                    Guard.Enqueue(watcher._queue, "a click outside", () => watcher.ClickedOutside?.Invoke(watcher, EventArgs.Empty));
                }
                else if (owner != watcher._processId)
                {
                    AppLog.Write(LogLevel.Detail, $"button press 0x{(int)message:X} outside while process {active} is active: the note stays open");
                }
            }
        }
        catch (Exception ex) when (ex is not OutOfMemoryException)
        {
            // An error must not cross back into Windows from here, and the press still goes on to what was clicked.
            Guard.Report("the mouse hook", ex);
        }

        return NativeMethods.CallNextHookEx(0, code, message, info);
    }

    private static bool IsButtonDown(int message) =>
        message is NativeMethods.WmLButtonDown or NativeMethods.WmRButtonDown or NativeMethods.WmMButtonDown or NativeMethods.WmXButtonDown;
}
