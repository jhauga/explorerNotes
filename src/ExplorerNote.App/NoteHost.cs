using System.Reflection;
using ExplorerNote.Core;
using Microsoft.UI.Dispatching;

namespace ExplorerNote.App;

/// <summary>
/// The app running in the background: the hotkey, the tray icon, the settings, and the one note window open at a
/// time. Keeps running after a note closes, so the hotkey keeps working, until Quit is chosen.
/// </summary>
internal sealed class NoteHost : IDisposable
{
    private static readonly TimeSpan RenameWait = TimeSpan.FromSeconds(3);
    private static readonly TimeSpan PrefixWait = TimeSpan.FromSeconds(60);

    private readonly DispatcherQueue _queue;
    private readonly Action _exit;
    private readonly ISettingsStore _settings;
    private readonly HostWindow _window;
    private readonly ExplorerHotkey _hotkey;
    private readonly TrayIcon _tray;
    private readonly List<FileSystemWatcher> _renameWatchers = [];
    private NoteWindow? _note;

    public NoteHost(DispatcherQueue queue, ISettingsStore settings, Action exit)
    {
        _queue = queue;
        _exit = exit;
        _settings = settings;
        _window = new HostWindow();
        _tray = new TrayIcon(_window, Path.Combine(AppContext.BaseDirectory, "note.ico"));
        _tray.Command += OnTrayCommand;
        _ = HotkeyGesture.TryParse(_settings.Current.Hotkey, out HotkeyGesture gesture);
        _hotkey = new ExplorerHotkey(_window, gesture);
        _hotkey.Pressed += (_, explorer) => NewNoteIn(explorer);
        _hotkey.Taken += (_, _) => _tray.Notify(AppStrings.NoticeHotkeyTaken(_settings.Current.Hotkey), warning: true);
        _settings.Changed += OnSettingsChanged;
        if (_settings.Problem.Length > 0)
        {
            _tray.Notify(_settings.Problem, warning: true);
        }
    }

    /// <summary>Runs one command: "open", a tab and a path; "new-note"; "quit"; or an empty line, which does nothing.</summary>
    public void Handle(string command)
    {
        DebugLog.Write("command: " + command);
        if (command.StartsWith("open\t", StringComparison.Ordinal))
        {
            Open(command["open\t".Length..]);
        }
        else if (command == "new-note")
        {
            NewNoteIn(ExplorerHotkey.IsExplorerWindow(NativeMethods.GetForegroundWindow())
                ? NativeMethods.GetForegroundWindow()
                : _hotkey.LastExplorerWindow);
        }
        else if (command == "quit")
        {
            Quit();
        }
    }

    public void Dispose()
    {
        foreach (FileSystemWatcher watcher in _renameWatchers)
        {
            watcher.Dispose();
        }

        _hotkey.Dispose();
        _tray.Dispose();
        _window.Dispose();
        _settings.Dispose();
    }

    /// <summary>
    /// Opens a note. A note already open comes to the front. Another open note saves and closes first, since one note
    /// is open at a time; if it cannot save, it stays open with the reason shown.
    /// </summary>
    private void Open(string path)
    {
        string full = Path.GetFullPath(path);
        if (_note is not null)
        {
            if (string.Equals(_note.CurrentPath, full, StringComparison.OrdinalIgnoreCase))
            {
                _note.BringForward();
                return;
            }

            if (!_note.CloseIfSaved())
            {
                _note.BringForward();
                return;
            }
        }

        var note = new NoteWindow(full, _settings.Current.Prefix);
        note.Closed += (_, _) =>
        {
            if (_note == note)
            {
                _note = null;
            }
        };
        _note = note;
        note.Open();
    }

    /// <summary>
    /// Creates a note in the folder the File Explorer window shows, in its active tab, or on the desktop, and opens its
    /// name for typing a title. Places that are not real folders get a notification instead.
    /// </summary>
    private void NewNoteIn(nint explorer)
    {
        ExplorerTarget? target = explorer == 0 ? null : ExplorerShell.FindTarget(explorer);
        if (target is null || !target.IsFileSystem || !Directory.Exists(target.Path))
        {
            // A zip folder reports the zip file itself as its path, and Windows counts it as part of the file system.
            bool zip = target is not null && File.Exists(target.Path);
            _tray.Notify(zip ? AppStrings.NoticeZipFolder : AppStrings.NoticeOpenFolderFirst, warning: true);
            return;
        }

        string prefix = _settings.Current.Prefix;
        NoteResult<string> created = NoteFile.Create(target.Path, NoteName.DefaultTitle, prefix);
        if (!created.Succeeded)
        {
            _tray.Notify(AppStrings.NoticeNotCreated(created.Reason), warning: true);
            return;
        }

        string path = created.Value!;
        DebugLog.Write($"created {path}");
        WatchForRename(path, prefix);
        StartRename(target, path);
    }

    /// <summary>
    /// File Explorer lists a new file about a second after it is created, so the rename is asked for every 50
    /// milliseconds until the view has the file, for up to three seconds.
    /// </summary>
    private void StartRename(ExplorerTarget target, string path)
    {
        string fileName = Path.GetFileName(path);
        DateTime until = DateTime.UtcNow + RenameWait;
        DispatcherQueueTimer timer = _queue.CreateTimer();
        timer.Interval = TimeSpan.FromMilliseconds(50);
        timer.Tick += (_, _) =>
        {
            int hr;
            try
            {
                hr = ExplorerShell.SelectItem(target, fileName, edit: true);
            }
            catch (System.Runtime.InteropServices.COMException ex)
            {
                hr = ex.HResult;
            }

            if (hr == 0)
            {
                timer.Stop();
                DebugLog.Write($"rename started for {fileName}");
            }
            else if (DateTime.UtcNow > until)
            {
                timer.Stop();
                DebugLog.Write($"rename not started for {fileName}: 0x{hr:X}");
                _tray.Notify(AppStrings.NoticeRenameNotStarted, warning: false);
            }
        };
        timer.Start();
    }

    /// <summary>
    /// File Explorer's rename box selects the whole name, so typing a title replaces the prefix. When the rename
    /// finishes, the prefix is added back. A cancelled rename leaves the placeholder name, which has the prefix already.
    /// </summary>
    private void WatchForRename(string path, string prefix)
    {
        var watcher = new FileSystemWatcher(Path.GetDirectoryName(path)!)
        {
            NotifyFilter = NotifyFilters.FileName,
            EnableRaisingEvents = true,
        };
        void Finish()
        {
            _renameWatchers.Remove(watcher);
            watcher.Dispose();
        }

        watcher.Renamed += (_, e) =>
        {
            if (!string.Equals(e.OldFullPath, path, StringComparison.OrdinalIgnoreCase))
            {
                return;
            }

            _queue.TryEnqueue(() =>
            {
                Finish();
                if (NoteName.IsNoteFile(e.FullPath))
                {
                    NoteResult<string> named = NoteFile.AddPrefix(e.FullPath, prefix);
                    DebugLog.Write($"renamed to {Path.GetFileName(e.FullPath)}, prefix: {(named.Succeeded ? Path.GetFileName(named.Value) : named.Reason)}");
                }
            });
        };
        _renameWatchers.Add(watcher);

        DispatcherQueueTimer timeout = _queue.CreateTimer();
        timeout.Interval = PrefixWait;
        timeout.IsRepeating = false;
        timeout.Tick += (_, _) =>
        {
            if (_renameWatchers.Contains(watcher))
            {
                Finish();
            }
        };
        timeout.Start();
    }

    private void OnSettingsChanged(object? sender, EventArgs e)
    {
        DebugLog.Write($"settings read: prefix '{_settings.Current.Prefix}', hotkey {_settings.Current.Hotkey}");
        if (_settings.Problem.Length > 0)
        {
            _tray.Notify(_settings.Problem, warning: true);
        }

        if (HotkeyGesture.TryParse(_settings.Current.Hotkey, out HotkeyGesture gesture))
        {
            _hotkey.SetGesture(gesture);
        }
    }

    private void OnTrayCommand(object? sender, TrayCommand command)
    {
        switch (command)
        {
            case TrayCommand.NewNote:
                NewNoteIn(_hotkey.LastExplorerWindow);
                break;
            case TrayCommand.OpenSettings:
                Launcher.OpenAsText(_settings.FilePath, _window.Handle);
                break;
            case TrayCommand.About:
                string version = Assembly.GetExecutingAssembly().GetName().Version?.ToString(3) ?? string.Empty;
                _ = NativeMethods.MessageBoxW(_window.Handle, AppStrings.AboutText(version, _settings.Current.Hotkey), AppStrings.AppName, NativeMethods.MbIconInformation);
                break;
            case TrayCommand.Quit:
                Quit();
                break;
        }
    }

    private void Quit()
    {
        if (_note is not null && !_note.CloseIfSaved())
        {
            // The open note cannot save; it stays open and says why, and the app keeps running with it.
            _note.BringForward();
            return;
        }

        _exit();
    }
}
