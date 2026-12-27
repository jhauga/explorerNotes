using ExplorerNote.Core;
using Microsoft.UI.Dispatching;

namespace ExplorerNote.App;

/// <summary>
/// The rename of one new note in File Explorer, from the moment its name opens for typing until File Explorer has
/// finished with it. File Explorer's rename box selects the whole name, so a typed title replaces the prefix, and the
/// session adds it back. It does so only once File Explorer is done: its rename box gone, and 300 milliseconds more.
/// Adding the prefix the moment File Explorer renamed the file, within 4 milliseconds as the first version did, made
/// File Explorer show "The file or folder does not exist." every time (PLAN.md section 11, experiment F); added 30
/// milliseconds or more after, it never did. The session ends when its note is named, when the rename is cancelled,
/// after a minute, or when another new note takes the same placeholder name, so it never acts on a note not its own.
/// </summary>
internal sealed class RenameSession : IDisposable
{
    /// <summary>How long after File Explorer has finished the prefix is added.</summary>
    public static readonly TimeSpan Settle = TimeSpan.FromMilliseconds(300);

    /// <summary>How long after File Explorer's rename to wait when its rename box was never seen.</summary>
    public static readonly TimeSpan NoBoxWait = TimeSpan.FromSeconds(1);

    /// <summary>How long a session waits for a rename at all.</summary>
    public static readonly TimeSpan GiveUp = TimeSpan.FromSeconds(60);

    private readonly string _placeholder;
    private readonly string _prefix;
    private readonly DateTime _pressed;
    private readonly nint _window;
    private readonly DispatcherQueue _queue;
    private readonly Func<string, Task> _select;
    private readonly FileSystemWatcher _watcher;
    private readonly DispatcherQueueTimer _timer;
    private readonly DateTime _started = DateTime.UtcNow;
    private nint _box;
    private DateTime? _boxGone;
    private string? _renamedTo;
    private DateTime? _renamedAt;
    private bool _ended;

    /// <param name="placeholder">The new note, under the name it was made with.</param>
    /// <param name="prefix">The prefix to add back.</param>
    /// <param name="pressed">When the note was asked for; a note made before then is never touched.</param>
    /// <param name="window">The File Explorer window or desktop the note was made in, where the rename box opens.</param>
    /// <param name="queue">The window thread's queue.</param>
    /// <param name="select">Selects a note in that window again, once it has its final name.</param>
    public RenameSession(string placeholder, string prefix, DateTime pressed, nint window, DispatcherQueue queue, Func<string, Task> select)
    {
        _placeholder = placeholder;
        _prefix = prefix;
        _pressed = pressed;
        _window = window;
        _queue = queue;
        _select = select;
        _watcher = new FileSystemWatcher(Path.GetDirectoryName(placeholder)!) { NotifyFilter = NotifyFilters.FileName };
        _watcher.Renamed += (_, e) => Guard.Run("the rename watcher", () =>
        {
            if (string.Equals(e.OldFullPath, _placeholder, StringComparison.OrdinalIgnoreCase))
            {
                DateTime at = DateTime.UtcNow;
                string to = e.FullPath;
                Guard.Enqueue(_queue, "the rename watcher", () => Renamed(to, at));
            }
        });
        _watcher.EnableRaisingEvents = true;
        _timer = queue.CreateTimer();
        _timer.Interval = TimeSpan.FromMilliseconds(100);
        _timer.Tick += Guard.Tick("the rename", Look);
        _timer.Start();
    }

    /// <summary>Raised on the window thread when the session has ended.</summary>
    public event EventHandler? Ended;

    /// <summary>The new note's name when it was made.</summary>
    public string Placeholder => _placeholder;

    public void Dispose()
    {
        _ended = true;
        _timer.Stop();
        _watcher.Dispose();
    }

    private void Renamed(string to, DateTime at)
    {
        if (_renamedTo is null)
        {
            _renamedTo = to;
            _renamedAt = at;
            AppLog.Write(LogLevel.Detail, $"File Explorer renamed {Path.GetFileName(_placeholder)} to {Path.GetFileName(to)}");
        }
    }

    // Looks, ten times a second, at where File Explorer's rename stands.
    private void Look()
    {
        if (_ended)
        {
            return;
        }

        DateTime now = DateTime.UtcNow;
        if (_box == 0)
        {
            _box = RenameBox.Find(_window);
            if (_box != 0)
            {
                AppLog.Write(LogLevel.Detail, $"rename box open for {Path.GetFileName(_placeholder)}");
            }
        }
        else if (_boxGone is null && !RenameBox.IsOpen(_box))
        {
            _boxGone = now;
            AppLog.Write(LogLevel.Detail, $"rename box closed for {Path.GetFileName(_placeholder)}");
        }

        if (now - _started > GiveUp)
        {
            End($"no rename of {Path.GetFileName(_placeholder)} within {GiveUp.TotalSeconds:F0} seconds; it keeps its name");
            return;
        }

        // File Explorer is done when its rename box has closed, or, if the box was never seen, a while after its rename.
        DateTime? done = _boxGone ?? (_box == 0 && _renamedAt is not null ? _renamedAt + NoBoxWait : null);
        if (done is null || now - done < Settle || (_renamedAt is not null && now - _renamedAt < Settle))
        {
            return;
        }

        if (_renamedTo is not null)
        {
            Finish(_renamedTo, "after File Explorer's rename");
            return;
        }

        // The box closed with no rename seen. If the note still has its placeholder name, the rename was cancelled or
        // the name left as it was. A rename may still be on its way, so the session waits a moment more.
        if (now - done < NoBoxWait)
        {
            return;
        }

        if (File.Exists(_placeholder))
        {
            End($"rename of {Path.GetFileName(_placeholder)} cancelled or unchanged; it keeps its name");
            return;
        }

        // The placeholder is gone and no rename was seen: the newest note made since the press, without the prefix.
        string? found = NewestUnprefixedSince(Path.GetDirectoryName(_placeholder)!);
        if (found is null)
        {
            End($"{Path.GetFileName(_placeholder)} is gone and no new note without the prefix was found; nothing done");
            return;
        }

        Finish(found, "found as the newest note made since the press");
    }

    private string? NewestUnprefixedSince(string folder)
    {
        try
        {
            return new DirectoryInfo(folder)
                .EnumerateFiles("*" + NoteName.Extension)
                .Where(f => f.CreationTimeUtc >= _pressed.AddMilliseconds(-50) && !NoteName.HasPrefix(NoteName.DisplayName(f.FullName), _prefix))
                .OrderByDescending(f => f.CreationTimeUtc)
                .Select(f => f.FullName)
                .FirstOrDefault();
        }
        catch (Exception ex) when (ex is IOException or UnauthorizedAccessException)
        {
            return null;
        }
    }

    private void Finish(string path, string how)
    {
        _ended = true;
        _timer.Stop();
        Guard.Forget(FinishAsync(path, how), "adding the prefix");
    }

    private async Task FinishAsync(string path, string how)
    {
        if (!NoteName.IsNoteFile(path))
        {
            End($"{Path.GetFileName(path)} is no longer a note; nothing done");
            return;
        }

        NoteResult<string> named = await Task.Run(() => NoteFile.AddPrefix(path, _prefix));
        if (!named.Succeeded)
        {
            End($"renamed to {Path.GetFileName(path)}, {how}; the prefix could not be added: {named.Reason}", LogLevel.Info);
            return;
        }

        string final = named.Value!;
        if (!string.Equals(final, path, StringComparison.OrdinalIgnoreCase))
        {
            // Told through the shell, so File Explorer's view shows the new name at once: after a bare move it did not
            // show it two seconds later (PLAN.md section 7).
            NativeMethods.SHChangeNotifyPaths(NativeMethods.ShcneRenameItem, NativeMethods.ShcnfPathW | NativeMethods.ShcnfFlushNoWait, path, final);
            await _select(final);
        }

        End($"renamed to {Path.GetFileName(path)}, {how}; prefix: {Path.GetFileName(final)}");
    }

    private void End(string what, LogLevel level = LogLevel.Detail)
    {
        AppLog.Write(level, what);
        Dispose();
        Ended?.Invoke(this, EventArgs.Empty);
    }
}
