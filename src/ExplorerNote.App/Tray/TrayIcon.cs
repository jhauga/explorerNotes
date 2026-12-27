namespace ExplorerNote.App;

/// <summary>The commands on the tray icon's menu.</summary>
internal enum TrayCommand
{
    None = 0,
    NewNote = 1,
    OpenSettings = 2,
    About = 3,
    Quit = 4,
}

/// <summary>
/// The app's icon in the notification area, with its menu and its notifications. PowerToys replaces this with its own
/// tray icon and settings.
/// </summary>
internal sealed unsafe class TrayIcon : IDisposable
{
    private const uint IconId = 1;
    private const uint CallbackMessage = NativeMethods.WmApp + 1;

    private readonly HostWindow _window;
    private readonly uint _taskbarCreated;
    private readonly nint _icon;
    private bool _added;

    public TrayIcon(HostWindow window, string iconPath)
    {
        _window = window;
        _taskbarCreated = NativeMethods.RegisterWindowMessageW("TaskbarCreated");
        _icon = NativeMethods.LoadImageW(
            0,
            iconPath,
            NativeMethods.ImageIcon,
            NativeMethods.GetSystemMetrics(NativeMethods.SmCxSmIcon),
            NativeMethods.GetSystemMetrics(NativeMethods.SmCySmIcon),
            NativeMethods.LrLoadFromFile);
        _window.Message += OnMessage;
        Add();
    }

    /// <summary>Raised on the UI thread when a menu command is chosen.</summary>
    public event EventHandler<TrayCommand>? Command;

    /// <summary>
    /// Shows a short message from the tray icon. Windows shows it as a notification. It is handed over from a background
    /// thread, since it goes to the taskbar, which is File Explorer's, and a File Explorer that does not answer must not
    /// hold up the thread that runs the windows.
    /// </summary>
    public void Notify(string message, bool warning)
    {
        NativeMethods.NotifyIconData data = InfoData(message, warning);
        Guard.Forget(
            Task.Run(() =>
            {
                bool accepted = Modify(data);

                // Windows taking the notification does not mean it was shown: Do Not Disturb, for one, holds back its
                // banner (PLAN.md section 5.7).
                AppLog.Write(LogLevel.Info, $"notice: {message} (taken by Windows: {accepted})");
            }),
            "a notification");
    }

    private static bool Modify(NativeMethods.NotifyIconData data) => NativeMethods.Shell_NotifyIconW(NativeMethods.NimModify, &data);

    private NativeMethods.NotifyIconData InfoData(string message, bool warning)
    {
        NativeMethods.NotifyIconData data = NewData(NativeMethods.NifInfo);
        Copy(AppStrings.AppName, data.InfoTitle, 64);
        Copy(message, data.Info, 256);
        data.InfoFlags = warning ? NativeMethods.NiifWarning : NativeMethods.NiifInfo;
        return data;
    }

    public void Dispose()
    {
        if (_added)
        {
            NativeMethods.NotifyIconData data = NewData(0);
            _ = NativeMethods.Shell_NotifyIconW(NativeMethods.NimDelete, &data);
            _added = false;
        }

        _window.Message -= OnMessage;
        if (_icon != 0)
        {
            _ = NativeMethods.DestroyIcon(_icon);
        }
    }

    private void Add()
    {
        NativeMethods.NotifyIconData data = NewData(NativeMethods.NifMessage | NativeMethods.NifIcon | NativeMethods.NifTip | NativeMethods.NifShowTip);
        data.CallbackMessage = CallbackMessage;
        data.Icon = _icon;
        Copy(AppStrings.AppName, data.Tip, 128);
        _added = NativeMethods.Shell_NotifyIconW(NativeMethods.NimAdd, &data);
        AppLog.Write(LogLevel.Info, $"tray icon added: {_added}");
        data.TimeoutOrVersion = NativeMethods.NotifyIconVersion4;
        _ = NativeMethods.Shell_NotifyIconW(NativeMethods.NimSetVersion, &data);
    }

    private NativeMethods.NotifyIconData NewData(uint flags) => new()
    {
        Size = (uint)sizeof(NativeMethods.NotifyIconData),
        Hwnd = _window.Handle,
        Id = IconId,
        Flags = flags,
    };

    private bool OnMessage(uint message, nint wParam, nint lParam)
    {
        if (message == _taskbarCreated)
        {
            // File Explorer restarted and the notification area with it: put the icon back.
            Add();
            return false;
        }

        if (message != CallbackMessage)
        {
            return false;
        }

        uint trayEvent = (uint)(lParam & 0xFFFF);
        if (trayEvent is NativeMethods.WmContextMenu or NativeMethods.NinSelect or NativeMethods.NinKeySelect)
        {
            ShowMenu();
        }

        return true;
    }

    private void ShowMenu()
    {
        nint menu = NativeMethods.CreatePopupMenu();
        _ = NativeMethods.AppendMenuW(menu, NativeMethods.MfString, (nuint)TrayCommand.NewNote, AppStrings.MenuNewNote);
        _ = NativeMethods.AppendMenuW(menu, NativeMethods.MfString, (nuint)TrayCommand.OpenSettings, AppStrings.MenuOpenSettings);
        _ = NativeMethods.AppendMenuW(menu, NativeMethods.MfString, (nuint)TrayCommand.About, AppStrings.MenuAbout);
        _ = NativeMethods.AppendMenuW(menu, NativeMethods.MfSeparator, 0, null);
        _ = NativeMethods.AppendMenuW(menu, NativeMethods.MfString, (nuint)TrayCommand.Quit, AppStrings.MenuQuit);

        // The menu's owner must be in front, or the menu does not close when the user clicks elsewhere.
        _ = NativeMethods.GetCursorPos(out NativeMethods.Point point);
        _ = NativeMethods.SetForegroundWindow(_window.Handle);
        int chosen = NativeMethods.TrackPopupMenuEx(menu, NativeMethods.TpmReturnCmd | NativeMethods.TpmRightButton, point.X, point.Y, _window.Handle, 0);
        _ = NativeMethods.PostMessageW(_window.Handle, NativeMethods.WmNull, 0, 0);
        _ = NativeMethods.DestroyMenu(menu);
        if (chosen != 0)
        {
            Command?.Invoke(this, (TrayCommand)chosen);
        }
    }

    private static void Copy(string text, char* target, int capacity)
    {
        int length = Math.Min(text.Length, capacity - 1);
        for (int i = 0; i < length; i++)
        {
            target[i] = text[i];
        }

        target[length] = '\0';
    }
}
