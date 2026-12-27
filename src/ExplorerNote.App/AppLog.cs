using System.Collections.Concurrent;
using System.Reflection;
using System.Text;

namespace ExplorerNote.App;

/// <summary>How much a log line matters.</summary>
internal enum LogLevel
{
    /// <summary>Each step: window changes, commands, note creation, clicks outside. Written only when switched on.</summary>
    Detail,

    /// <summary>Always written: start and stop, the hotkey's registration, what each press did, notifications.</summary>
    Info,

    /// <summary>Always written: an error, with its stack.</summary>
    Error,
}

/// <summary>
/// The app's log, explorer-note.log. Release builds keep it in %LOCALAPPDATA%\ExplorerNote beside the settings; debug
/// builds keep it beside the program, in the build output folder, so checks never write into the user's folder. It
/// holds about 1 MB, and the file before it is kept as explorer-note.old.log. A note's text is never written; file
/// names and folder paths are. Detail lines are written only when the settings switch them on, and always in debug
/// builds. Every line goes through <see cref="Write"/>, so the PowerToys version can send it to PowerToys' own Logger.
/// Lines are queued and written by a thread of their own, so a slow disk never holds up the thread that runs the
/// windows, and a write that fails is dropped rather than thrown into the app.
/// </summary>
internal static class AppLog
{
    public const string FileName = "explorer-note.log";
    public const string OldFileName = "explorer-note.old.log";
    public const long MaxBytes = 1024 * 1024;

    private const int MaxQueued = 10_000;
#if DEBUG
    private const bool DebugBuild = true;
#else
    private const bool DebugBuild = false;
#endif

    private static readonly ConcurrentQueue<string> s_lines = new();
    private static readonly AutoResetEvent s_added = new(false);
    private static readonly Lock s_fileLock = new();
    private static readonly Lazy<Thread> s_writer = new(StartWriter);
    private static int s_queued;
    private static bool s_detail;
    private static volatile bool s_closed;

    public static string Folder { get; } =
#if DEBUG
        AppContext.BaseDirectory;
#else
        Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "ExplorerNote");
#endif

    public static string FilePath { get; } = Path.Combine(Folder, FileName);

    public static string OldFilePath { get; } = Path.Combine(Folder, OldFileName);

    /// <summary>Whether detail lines are written. Debug builds always write them.</summary>
    public static bool Detail
    {
        get => DebugBuild || s_detail;
        set => s_detail = value;
    }

    /// <summary>The version the program was built as, as About and the Installed apps entry show it.</summary>
    public static string Version { get; } =
        Assembly.GetExecutingAssembly().GetCustomAttribute<AssemblyInformationalVersionAttribute>()?.InformationalVersion ?? "unknown";

    /// <summary>The commit the program was built from, or "unknown" when the build was made outside git.</summary>
    public static string Commit { get; } =
        Assembly.GetExecutingAssembly().GetCustomAttributes<AssemblyMetadataAttribute>().FirstOrDefault(a => a.Key == "Commit")?.Value ?? "unknown";

    /// <summary>Queues one line. Returns at once; never throws.</summary>
    public static void Write(LogLevel level, string message)
    {
        if (s_closed || (level == LogLevel.Detail && !Detail))
        {
            return;
        }

        if (Interlocked.Increment(ref s_queued) > MaxQueued)
        {
            // The disk has not kept up for a long while. Drop the line rather than grow without end.
            _ = Interlocked.Decrement(ref s_queued);
            return;
        }

        string label = level switch
        {
            LogLevel.Error => "ERROR ",
            LogLevel.Info => "info  ",
            _ => "detail",
        };
        s_lines.Enqueue($"{DateTime.Now:yyyy-MM-dd HH:mm:ss.fff} {Environment.ProcessId,6} {label} {message}");
        _ = s_writer.Value;
        _ = s_added.Set();
    }

    /// <summary>Writes every queued line now, on the calling thread. For the moments before the process ends.</summary>
    public static void Flush() => Drain();

    /// <summary>Writes every queued line, then takes no more. Called as the app stops.</summary>
    public static void Close()
    {
        Drain();
        s_closed = true;
    }

    /// <summary>Takes no more lines and deletes the log and the file before it. Used by uninstall.</summary>
    public static void Delete()
    {
        s_closed = true;
        lock (s_fileLock)
        {
            s_lines.Clear();
            File.Delete(FilePath);
            File.Delete(OldFilePath);
        }
    }

    private static Thread StartWriter()
    {
        var thread = new Thread(() =>
        {
            while (true)
            {
                _ = s_added.WaitOne();
                Drain();
            }
        })
        {
            IsBackground = true,
            Name = "Explorer Note log",
            Priority = ThreadPriority.BelowNormal,
        };
        thread.Start();
        return thread;
    }

    private static void Drain()
    {
        try
        {
            lock (s_fileLock)
            {
                var text = new StringBuilder();
                while (s_lines.TryDequeue(out string? line))
                {
                    _ = Interlocked.Decrement(ref s_queued);
                    _ = text.Append(line).Append("\r\n");
                }

                if (text.Length > 0 && !s_closed)
                {
                    Append(Encoding.UTF8.GetBytes(text.ToString()));
                }
            }
        }
        catch (Exception ex) when (ex is not OutOfMemoryException)
        {
            // The log must never end the app. A batch that cannot be written is lost.
        }
    }

    private static void Append(byte[] bytes)
    {
        // Another copy of the app, such as the one a double-click starts, may be writing at the same moment. The file is
        // opened for one writer at a time, so a short wait and a new try settle it.
        for (int attempt = 0; attempt < 10; attempt++)
        {
            try
            {
                _ = Directory.CreateDirectory(Folder);
                var file = new FileInfo(FilePath);
                if (file.Exists && file.Length + bytes.Length > MaxBytes)
                {
                    File.Move(FilePath, OldFilePath, overwrite: true);
                }

                using var stream = new FileStream(FilePath, FileMode.Append, FileAccess.Write, FileShare.Read | FileShare.Delete);
                stream.Write(bytes);
                return;
            }
            catch (Exception ex) when (ex is IOException or UnauthorizedAccessException)
            {
                Thread.Sleep(20);
            }
        }
    }
}
