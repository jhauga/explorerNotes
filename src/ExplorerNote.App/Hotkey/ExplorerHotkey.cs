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
    /// Sets the key combination. False when another program already uses it; the listener then tries again when the
    /// active window changes or after a few seconds.
    /// </summary>
    bool SetGesture(HotkeyGesture gesture);
}

/// <summary>
/// Holds the hotkey only while a File Explorer window or the desktop is the active window, so in every other program
/// the keys reach that program. Whether to hold it is decided by HotkeyHolder from the window really in front, read at
/// each of Windows' foreground events, whatever window the event names, and every 200 milliseconds on a timer of the
/// hidden window: the events alone were found to miss some changes and to name windows that never came to the front
/// (PLAN.md, section 11, experiment F). A press is acted on only if File Explorer is in front when it arrives.
/// </summary>
internal sealed unsafe class ExplorerHotkey : IHotkeyListener
{
    /// <summary>How often the window in front is read, besides at each foreground event.</summary>
    public const uint CheckMilliseconds = 200;

    private const int HotkeyId = 0x4E4F; // "NO"
    private const nuint CheckTimerId = 0x4E50;
    private static readonly Dictionary<uint, string> s_processNames = [];
    private static DateTime s_processNamesSince = DateTime.UtcNow;
    private static ExplorerHotkey? s_instance;

    private readonly HostWindow _window;
    private readonly nint _hook;
    private readonly HotkeyHolder _holder = new();
    private HotkeyGesture _gesture;
    private nint _lastSeen = -1;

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
        _ = NativeMethods.SetTimer(_window.Handle, CheckTimerId, CheckMilliseconds, 0);
        Check("at start", 0);
    }

    public event EventHandler<nint>? Pressed;

    /// <summary>Raised once each time the combination is found taken by another program.</summary>
    public event EventHandler? Taken;

    public nint LastExplorerWindow { get; private set; }

    /// <summary>Whether the hotkey is registered now. For the checks.</summary>
    public bool IsRegistered => _holder.Held;

    public bool SetGesture(HotkeyGesture gesture)
    {
        Release("the key combination changed");
        _gesture = gesture;
        _holder.Reset();
        Check("with the new key combination", 0);
        return !_holder.Taken;
    }

    public void Dispose()
    {
        _ = NativeMethods.KillTimer(_window.Handle, CheckTimerId);
        Release("the app is stopping");
        _ = NativeMethods.UnhookWinEvent(_hook);
        _window.Message -= OnMessage;
        if (s_instance == this)
        {
            s_instance = null;
        }
    }

    /// <summary>Whether a window is a File Explorer folder window or the desktop.</summary>
    public static bool IsExplorerWindow(nint hwnd) =>
        hwnd != 0 && HotkeyHolder.IsExplorer(NativeMethods.ClassName(hwnd), ProcessName(hwnd));

    /// <summary>A window as the log shows it: its handle, class and program.</summary>
    public static string Describe(nint hwnd) =>
        hwnd == 0 ? "none" : $"0x{hwnd:X} {NativeMethods.ClassName(hwnd)} of {ProcessName(hwnd)}";

    // The program a window belongs to. Names are kept for a minute, since the window in front is read five times a
    // second and a process's name does not change while it runs.
    private static string ProcessName(nint hwnd)
    {
        _ = NativeMethods.GetWindowThreadProcessId(hwnd, out uint processId);
        if (DateTime.UtcNow - s_processNamesSince > TimeSpan.FromMinutes(1))
        {
            s_processNames.Clear();
            s_processNamesSince = DateTime.UtcNow;
        }

        if (s_processNames.TryGetValue(processId, out string? known))
        {
            return known;
        }

        string name;
        try
        {
            using var process = Process.GetProcessById((int)processId);
            name = process.ProcessName;
        }
        catch (ArgumentException)
        {
            name = string.Empty;
        }

        s_processNames[processId] = name;
        return name;
    }

    [UnmanagedCallersOnly]
    private static void OnForeground(nint hook, uint eventType, nint hwnd, int objectId, int childId, uint thread, uint time)
    {
        try
        {
            s_instance?.Check("from the foreground event", hwnd);
        }
        catch (Exception ex) when (ex is not OutOfMemoryException)
        {
            AppLog.Write(LogLevel.Error, "error in the foreground event, the app carries on: " + ex);
        }
    }

    // Reads the window really in front and holds or lets go of the keys as HotkeyHolder says. `named` is the window a
    // foreground event named, or 0; it is only logged, and only when it is not the window in front.
    private void Check(string source, nint named)
    {
        nint front = NativeMethods.GetForegroundWindow();
        if (AppLog.Detail)
        {
            if (front != _lastSeen)
            {
                AppLog.Write(LogLevel.Detail, $"active window: {Describe(front)}, {source}");
            }

            if (named != 0 && named != front)
            {
                AppLog.Write(LogLevel.Detail, $"the foreground event named {Describe(named)}, but {Describe(front)} is in front");
            }
        }

        _lastSeen = front;
        bool explorer = IsExplorerWindow(front);
        if (explorer)
        {
            LastExplorerWindow = front;
        }

        switch (_holder.Decide(front, explorer, DateTime.UtcNow))
        {
            case HotkeyStep.Register:
                Register(front);
                break;
            case HotkeyStep.Release:
                Release($"active window 0x{front:X}");
                break;
            case HotkeyStep.None:
                break;
        }
    }

    private void Register(nint front)
    {
        bool registered = NativeMethods.RegisterHotKey(_window.Handle, HotkeyId, _gesture.Modifiers | HotkeyGesture.ModNoRepeat, _gesture.Key);
        int error = registered ? 0 : Marshal.GetLastPInvokeError();
        AppLog.Write(
            LogLevel.Info,
            registered
                ? $"hotkey {_gesture.Text} registered, active window 0x{front:X}"
                : $"hotkey {_gesture.Text} not registered, Windows error {error}, active window 0x{front:X}");
        if (_holder.Registered(registered, front, DateTime.UtcNow))
        {
            Taken?.Invoke(this, EventArgs.Empty);
        }
    }

    private void Release(string why)
    {
        if (_holder.Held)
        {
            _ = NativeMethods.UnregisterHotKey(_window.Handle, HotkeyId);
            _holder.Released();
            AppLog.Write(LogLevel.Info, "hotkey released, " + why);
        }
    }

    private bool OnMessage(uint message, nint wParam, nint lParam)
    {
        if (message == NativeMethods.WmTimer && (nuint)wParam == CheckTimerId)
        {
            Check("found by the check", 0);
            return true;
        }

        if (message != NativeMethods.WmHotkey || wParam != HotkeyId)
        {
            return false;
        }

        // The keys may still be held for a moment after another window came to the front unannounced. A press then
        // does nothing, and the keys are let go at once.
        nint front = NativeMethods.GetForegroundWindow();
        if (!IsExplorerWindow(front))
        {
            AppLog.Write(LogLevel.Info, $"hotkey pressed, but the active window is {Describe(front)}, not File Explorer: nothing done");
            Check("after a press outside File Explorer", 0);
            return true;
        }

        AppLog.Write(LogLevel.Info, $"hotkey pressed, active window {Describe(front)}");
        LastExplorerWindow = front;
        Pressed?.Invoke(this, front);
        return true;
    }
}
