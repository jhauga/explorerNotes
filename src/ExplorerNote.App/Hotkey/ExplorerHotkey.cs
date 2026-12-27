using System.Diagnostics;
using System.Runtime.InteropServices;

namespace ExplorerNote.App;

/// <summary>Hears the note hotkey. PowerToys replaces this with its own hotkey system.</summary>
internal interface IHotkeyListener : IDisposable
{
    /// <summary>Raised on the UI thread when the hotkey is pressed, with the File Explorer window that was active.</summary>
    event EventHandler<nint>? Pressed;

    /// <summary>The File Explorer window or desktop that was active most recently, or 0.</summary>
    nint LastExplorerWindow { get; }

    /// <summary>
    /// Sets the key combination. False when another program already uses it; the listener then tries again each time
    /// File Explorer becomes active.
    /// </summary>
    bool SetGesture(HotkeyGesture gesture);
}

/// <summary>
/// Holds the hotkey only while a File Explorer window or the desktop is the active window. Windows' documented
/// foreground event says when the active window changes; the hotkey is registered with RegisterHotKey as File Explorer
/// becomes active and released as soon as anything else does, so in every other program the keys reach that program.
/// </summary>
internal sealed unsafe class ExplorerHotkey : IHotkeyListener
{
    private const int HotkeyId = 0x4E4F; // "NO"
    private static ExplorerHotkey? s_instance;

    private readonly HostWindow _window;
    private readonly nint _hook;
    private HotkeyGesture _gesture;
    private bool _registered;
    private bool _taken;

    public ExplorerHotkey(HostWindow window, HotkeyGesture gesture)
    {
        _window = window;
        _gesture = gesture;
        s_instance = this;
        _window.Message += OnMessage;
        _hook = NativeMethods.SetWinEventHook(
            NativeMethods.EventSystemForeground,
            NativeMethods.EventSystemForeground,
            0,
            &OnForeground,
            0,
            0,
            NativeMethods.WineventOutOfContext);
        Update(NativeMethods.GetForegroundWindow());
    }

    public event EventHandler<nint>? Pressed;

    /// <summary>Raised once each time the combination is found taken by another program.</summary>
    public event EventHandler? Taken;

    public nint LastExplorerWindow { get; private set; }

    /// <summary>Whether the hotkey is registered now. For the checks.</summary>
    public bool IsRegistered => _registered;

    public bool SetGesture(HotkeyGesture gesture)
    {
        Release();
        _gesture = gesture;
        _taken = false;
        Update(NativeMethods.GetForegroundWindow());
        return !_taken;
    }

    public void Dispose()
    {
        Release();
        _ = NativeMethods.UnhookWinEvent(_hook);
        _window.Message -= OnMessage;
        if (s_instance == this)
        {
            s_instance = null;
        }
    }

    /// <summary>Whether a window is a File Explorer folder window or the desktop.</summary>
    public static bool IsExplorerWindow(nint hwnd)
    {
        if (hwnd == 0)
        {
            return false;
        }

        string windowClass = NativeMethods.ClassName(hwnd);
        if (windowClass is not ("CabinetWClass" or "Progman" or "WorkerW"))
        {
            return false;
        }

        _ = NativeMethods.GetWindowThreadProcessId(hwnd, out uint processId);
        try
        {
            using var process = Process.GetProcessById((int)processId);
            return process.ProcessName.Equals("explorer", StringComparison.OrdinalIgnoreCase);
        }
        catch (ArgumentException)
        {
            return false;
        }
    }

    [UnmanagedCallersOnly]
    private static void OnForeground(nint hook, uint eventType, nint hwnd, int objectId, int childId, uint thread, uint time)
    {
        try
        {
            s_instance?.Update(hwnd);
        }
        catch (Exception ex) when (ex is not OutOfMemoryException)
        {
            DebugLog.Write("foreground change failed: " + ex);
        }
    }

    private void Update(nint foreground)
    {
        bool explorer = IsExplorerWindow(foreground);
        if (explorer)
        {
            LastExplorerWindow = foreground;
            if (!_registered)
            {
                _registered = NativeMethods.RegisterHotKey(_window.Handle, HotkeyId, _gesture.Modifiers | HotkeyGesture.ModNoRepeat, _gesture.Key);
                DebugLog.Write($"hotkey {_gesture.Text} registered: {_registered}");
                if (!_registered && !_taken)
                {
                    _taken = true;
                    Taken?.Invoke(this, EventArgs.Empty);
                }
            }
        }
        else
        {
            Release();
        }
    }

    private void Release()
    {
        if (_registered)
        {
            _ = NativeMethods.UnregisterHotKey(_window.Handle, HotkeyId);
            _registered = false;
            DebugLog.Write("hotkey released");
        }
    }

    private bool OnMessage(uint message, nint wParam, nint lParam)
    {
        if (message != NativeMethods.WmHotkey || wParam != HotkeyId)
        {
            return false;
        }

        nint foreground = NativeMethods.GetForegroundWindow();
        Pressed?.Invoke(this, IsExplorerWindow(foreground) ? foreground : LastExplorerWindow);
        return true;
    }
}
