#if DEBUG
using System.Diagnostics;
using Microsoft.UI.Dispatching;

namespace ExplorerNote.App;

/// <summary>
/// Debug builds only: ExplorerNote.exe --fault timer, --fault pipe, --fault watcher or --fault message, sent to the
/// running copy, forces an error in a timer, in the handling of a pipe command, in a file watcher's callback, or in
/// the handling of a window message, so a check can confirm that each one reaches the log and the app carries on.
/// </summary>
internal static class FaultCheck
{
    public const string WatchedFileName = "fault-check.tmp";
    private const uint FaultMessage = NativeMethods.WmApp + 0x4E;

    // Kept here so they live until they fire.
    private static DispatcherQueueTimer? s_timer;
    private static FileSystemWatcher? s_watcher;
    private static bool s_running;

    public static void Run(string place, DispatcherQueue queue, HostWindow window)
    {
        AppLog.Write(LogLevel.Info, "fault check: forcing an error in a " + place);
        s_running = true;
        switch (place)
        {
            case "timer":
                s_timer = queue.CreateTimer();
                s_timer.Interval = TimeSpan.FromMilliseconds(50);
                s_timer.IsRepeating = false;
                s_timer.Tick += Guard.Tick("the fault check timer", () => throw new InvalidOperationException("Forced error in a timer."));
                s_timer.Start();
                break;
            case "pipe":
                throw new InvalidOperationException("Forced error in a pipe command.");
            case "watcher":
                string file = Path.Combine(AppLog.Folder, WatchedFileName);
                File.Delete(file);
                s_watcher = new FileSystemWatcher(AppLog.Folder, WatchedFileName) { NotifyFilter = NotifyFilters.FileName };
                s_watcher.Created += Guard.Watcher("the fault check watcher", _ => throw new InvalidOperationException("Forced error in a file watcher."));
                s_watcher.EnableRaisingEvents = true;
                File.WriteAllText(file, string.Empty);
                break;
            case "message":
                window.Message += (message, _, _) => message == FaultMessage ? throw new InvalidOperationException("Forced error in a window message.") : false;
                _ = NativeMethods.PostMessageW(window.Handle, FaultMessage, 0, 0);
                break;
            default:
                s_running = false;
                AppLog.Write(LogLevel.Info, "fault check: unknown place " + place);
                break;
        }
    }

    /// <summary>
    /// Called after an error nothing caught is logged, just before Windows ends the app: during a fault check, ends it
    /// at once, so Windows makes no crash report of it.
    /// </summary>
    public static void EndIfRunning()
    {
        if (s_running)
        {
            using var self = Process.GetCurrentProcess();
            self.Kill();
        }
    }
}
#endif
