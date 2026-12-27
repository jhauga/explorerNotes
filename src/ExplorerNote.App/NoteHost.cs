using System.Diagnostics;
using System.Runtime.InteropServices;
using ExplorerNote.Core;
using Microsoft.UI.Dispatching;

namespace ExplorerNote.App;

/// <summary>What the place a File Explorer window shows turned out to be.</summary>
internal enum Place
{
    Folder,
    NoView,
    Zip,
    NotFolder,
}

/// <summary>
/// The app running in the background: the hotkey, the tray icon, the settings, and the one note window open at a
/// time. Keeps running after a note closes, so the hotkey keeps working, until Quit is chosen.
/// </summary>
internal sealed class NoteHost : IDisposable
{
    private static readonly TimeSpan RenameWait = TimeSpan.FromSeconds(3);

    private readonly DispatcherQueue _queue;
    private readonly Action _exit;
    private readonly ISettingsStore _settings;
    private readonly HostWindow _window;
    private readonly ExplorerHotkey _hotkey;
    private readonly TrayIcon _tray;
    private readonly Dictionary<string, RenameSession> _renames = new(StringComparer.OrdinalIgnoreCase);
    private NoteWindow? _note;

    public NoteHost(DispatcherQueue queue, ISettingsStore settings, Action exit)
    {
        _queue = queue;
        _exit = exit;
        _settings = settings;
        AppLog.Detail = _settings.Current.DetailedLog;
        _window = new HostWindow();
        _tray = new TrayIcon(_window, Path.Combine(AppContext.BaseDirectory, "note.ico"));
        _tray.Command += OnTrayCommand;
        _ = HotkeyGesture.TryParse(_settings.Current.Hotkey, out HotkeyGesture gesture);
        _hotkey = new ExplorerHotkey(_window, gesture);
        _hotkey.Pressed += (_, explorer) => NewNoteIn(explorer, "hotkey");
        _hotkey.Taken += (_, _) => _tray.Notify(AppStrings.NoticeHotkeyTaken(_settings.Current.Hotkey), warning: true);
        _settings.Changed += OnSettingsChanged;
        if (_settings.Problem.Length > 0)
        {
            _tray.Notify(_settings.Problem, warning: true);
        }
    }

    /// <summary>
    /// Runs one command: "open", a tab and a path; "new-note"; "quit"; or an empty line, which does nothing. For "open"
    /// it returns the handle of the note window now showing, in hexadecimal, so the copy that sent the command can bring
    /// it to the front; otherwise nothing.
    /// </summary>
    public string Handle(string command)
    {
        AppLog.Write(LogLevel.Detail, "command: " + command);
        if (command.StartsWith("open\t", StringComparison.Ordinal))
        {
            nint shown = Open(command["open\t".Length..]);
            return shown == 0 ? string.Empty : shown.ToString("X", System.Globalization.CultureInfo.InvariantCulture);
        }
        else if (command == "new-note")
        {
            NewNoteIn(
                ExplorerHotkey.IsExplorerWindow(NativeMethods.GetForegroundWindow())
                    ? NativeMethods.GetForegroundWindow()
                    : _hotkey.LastExplorerWindow,
                "--new-note");
        }
        else if (command == "quit")
        {
            Quit("--quit");
        }
#if DEBUG
        else if (command.StartsWith("fault\t", StringComparison.Ordinal))
        {
            FaultCheck.Run(command["fault\t".Length..], _queue, _window);
        }
#endif

        return string.Empty;
    }

    public void Dispose()
    {
        foreach (RenameSession rename in _renames.Values)
        {
            rename.Dispose();
        }

        _hotkey.Dispose();
        _tray.Dispose();
        _window.Dispose();
        _settings.Dispose();
    }

    /// <summary>
    /// Opens a note. A note already open comes to the front. Another open note saves and closes first, since one note
    /// is open at a time; if it cannot save, it stays open with the reason shown. Returns the window now showing.
    /// </summary>
    private nint Open(string path)
    {
        string full = Path.GetFullPath(path);
        if (_note is not null)
        {
            if (string.Equals(_note.CurrentPath, full, StringComparison.OrdinalIgnoreCase))
            {
                AppLog.Write(LogLevel.Detail, $"open {full}: already open, brought forward");
                _note.BringForward();
                return _note.Handle;
            }

            if (!_note.CloseIfSaved())
            {
                AppLog.Write(LogLevel.Detail, $"open {full}: the open note cannot save, so it stays open instead");
                _note.BringForward();
                return _note.Handle;
            }
        }

        AppLog.Write(LogLevel.Detail, $"open {full}");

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
        return note.Handle;
    }

    /// <summary>
    /// Creates a note in the folder the File Explorer window shows, in its active tab, or on the desktop, and opens its
    /// name for typing a title. Places that are not real folders get a notification instead.
    /// </summary>
    /// <param name="explorer">The File Explorer window or desktop to act on, or 0.</param>
    /// <param name="source">What asked for the note, for the log: the hotkey, --new-note or the tray menu.</param>
    private void NewNoteIn(nint explorer, string source) => Guard.Forget(NewNoteInAsync(explorer, source), "making a note");

    private async Task NewNoteInAsync(nint explorer, string source)
    {
        DateTime pressed = DateTime.UtcNow;
        if (explorer == 0)
        {
            Refuse(source, "no File Explorer window has been active yet", AppStrings.NoticeOpenFolderFirst);
            return;
        }

        // Finding the folder asks File Explorer, so it runs off this thread with a time limit.
        ExplorerAnswer<ExplorerTarget?> found = await ExplorerCall.RunAsync(() => ExplorerShell.FindTarget(explorer), ExplorerCall.TimeLimit);
        if (!found.Answered)
        {
            Refuse(source, $"File Explorer did not answer within {ExplorerCall.TimeLimit.TotalSeconds:F0} seconds", AppStrings.NoticeExplorerNotAnswering);
            return;
        }

        if (found.Error is not null)
        {
            Guard.Report("finding the folder of window 0x" + explorer.ToString("X", System.Globalization.CultureInfo.InvariantCulture), found.Error);
            Refuse(source, "File Explorer answered with an error", AppStrings.NoticeExplorerNotAnswering);
            return;
        }

        // Looking at the path may wait on a slow drive, so it runs off this thread too. A zip folder reports the zip
        // file itself as its path, and Windows counts it as part of the file system.
        ExplorerTarget? target = found.Value;
        Place place = await Task.Run(() =>
            target is null ? Place.NoView
            : target.IsFileSystem && Directory.Exists(target.Path) ? Place.Folder
            : target.IsFileSystem && File.Exists(target.Path) ? Place.Zip
            : Place.NotFolder);
        if (place != Place.Folder)
        {
            string why = place switch
            {
                Place.NoView => $"no folder view found for window 0x{explorer:X}",
                Place.Zip => $"a zip folder, {target!.Path}",
                _ => $"not a folder: {target!.Path}, file system {target.IsFileSystem}",
            };
            Refuse(source, why, place == Place.Zip ? AppStrings.NoticeZipFolder : AppStrings.NoticeOpenFolderFirst);
            return;
        }

        string prefix = _settings.Current.Prefix;
        NoteResult<string> created = await Task.Run(() => NoteFile.Create(target!.Path, NoteName.DefaultTitle, prefix));
        if (!created.Succeeded)
        {
            Refuse(source, $"in {target!.Path}, {created.Reason}", AppStrings.NoticeNotCreated(created.Reason));
            return;
        }

        string path = created.Value!;
        AppLog.Write(LogLevel.Info, $"{source}: created {path}");

        // Told through the shell, so File Explorer's view lists the note sooner and its name opens for typing sooner.
        NativeMethods.SHChangeNotifyPaths(NativeMethods.ShcneCreate, NativeMethods.ShcnfPathW | NativeMethods.ShcnfFlushNoWait, path, null);
        WatchRename(path, prefix, pressed, explorer, target!);
        await StartRenameAsync(target!, path, pressed);
    }

    /// <summary>
    /// Starts the session that adds the prefix back once File Explorer has finished renaming the new note. A session
    /// still waiting on the same placeholder name belongs to an earlier note that no longer has that name, so it ends
    /// first and cannot act on this one.
    /// </summary>
    private void WatchRename(string path, string prefix, DateTime pressed, nint explorer, ExplorerTarget target)
    {
        if (_renames.Remove(path, out RenameSession? earlier))
        {
            earlier.Dispose();
        }

        var session = new RenameSession(path, prefix, pressed, explorer, _queue, final => SelectAgainAsync(target, final));
        session.Ended += (_, _) =>
        {
            if (_renames.TryGetValue(path, out RenameSession? current) && current == session)
            {
                _ = _renames.Remove(path);
            }
        };
        _renames[path] = session;
    }

    // Selects the note under its final name, so the owner sees where it went. The view lists the new name a moment
    // after the rename, so it is asked a few times.
    private static async Task SelectAgainAsync(ExplorerTarget target, string path)
    {
        string fileName = Path.GetFileName(path);
        for (int attempt = 0; attempt < 20; attempt++)
        {
            ExplorerAnswer<int> asked = await ExplorerCall.RunAsync(() => Ask(target, fileName, edit: false), ExplorerCall.TimeLimit);
            if (!asked.Answered || asked.Error is not null || asked.Value == 0)
            {
                return;
            }

            await Task.Delay(100);
        }
    }

    // A press that makes no note: the log says why, and so does a notification.
    private void Refuse(string source, string why, string notice)
    {
        AppLog.Write(LogLevel.Info, $"{source}: no note, {why}");
        _tray.Notify(notice, warning: true);
    }

    /// <summary>
    /// File Explorer lists a new file about a second after it is created, so the rename is asked for every 50
    /// milliseconds until the view has the file, for up to three seconds. Each ask is a call into File Explorer, made
    /// off this thread with a time limit.
    /// </summary>
    private async Task StartRenameAsync(ExplorerTarget target, string path, DateTime pressed)
    {
        string fileName = Path.GetFileName(path);
        var since = Stopwatch.StartNew();
        int hr;
        while (true)
        {
            ExplorerAnswer<int> asked = await ExplorerCall.RunAsync(() => Ask(target, fileName, edit: true), ExplorerCall.TimeLimit);
            if (!asked.Answered)
            {
                AppLog.Write(LogLevel.Info, $"rename not started for {fileName}: File Explorer did not answer within {ExplorerCall.TimeLimit.TotalSeconds:F0} seconds");
                _tray.Notify(AppStrings.NoticeRenameNotStarted, warning: false);
                return;
            }

            if (asked.Error is not null)
            {
                Guard.Report("opening the name of " + fileName + " for typing", asked.Error);
                hr = asked.Error.HResult;
                break;
            }

            hr = asked.Value;
            if (hr == 0)
            {
                AppLog.Write(LogLevel.Detail, $"rename started for {fileName}, {since.ElapsedMilliseconds} ms after it was created, {(DateTime.UtcNow - pressed).TotalMilliseconds:F0} ms after the press");
                return;
            }

            if (since.Elapsed > RenameWait)
            {
                break;
            }

            await Task.Delay(50);
        }

        AppLog.Write(LogLevel.Info, $"rename not started for {fileName}: 0x{hr:X}");
        _tray.Notify(AppStrings.NoticeRenameNotStarted, warning: false);
    }

    // Asks the view to select the file and, with edit, to open its name for typing. 0 when it did, 1 while the view does
    // not list the file yet, or the error File Explorer gave.
    private static int Ask(ExplorerTarget target, string fileName, bool edit)
    {
        try
        {
            return ExplorerShell.SelectItem(target, fileName, edit);
        }
        catch (COMException ex)
        {
            return ex.HResult;
        }
    }

    private void OnSettingsChanged(object? sender, EventArgs e)
    {
        AppLog.Detail = _settings.Current.DetailedLog;
        AppLog.Write(LogLevel.Info, $"settings read: prefix '{_settings.Current.Prefix}', hotkey {_settings.Current.Hotkey}, detailed log {_settings.Current.DetailedLog}");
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
        AppLog.Write(LogLevel.Detail, "tray menu: " + command);
        switch (command)
        {
            case TrayCommand.NewNote:
                NewNoteIn(_hotkey.LastExplorerWindow, "tray menu");
                break;
            case TrayCommand.OpenSettings:
                Launcher.OpenAsText(_settings.FilePath, _window.Handle);
                break;
            case TrayCommand.About:
                _ = NativeMethods.MessageBoxW(_window.Handle, AppStrings.AboutText(AppLog.Version, _settings.Current.Hotkey), AppStrings.AppName, NativeMethods.MbIconInformation);
                break;
            case TrayCommand.Quit:
                Quit("the tray menu");
                break;
        }
    }

    private void Quit(string source)
    {
        if (_note is not null && !_note.CloseIfSaved())
        {
            // The open note cannot save; it stays open and says why, and the app keeps running with it.
            AppLog.Write(LogLevel.Info, $"quit asked by {source}, refused: the open note cannot save");
            _note.BringForward();
            return;
        }

        AppLog.Write(LogLevel.Info, $"quit asked by {source}");
        _exit();
    }
}
