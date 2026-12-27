using Microsoft.UI.Dispatching;
using Windows.Foundation;

namespace ExplorerNote.App;

/// <summary>
/// Wraps the app's code where Windows calls into it: queued work, timers, file watchers and hooks. An error in queued
/// work or a timer reaches no handler of the app's own: left alone, the queue ends the process at once and Windows
/// records a crash. So the error is caught here, written to the log with its stack, and the app carries on.
/// </summary>
internal static class Guard
{
    /// <summary>Runs <paramref name="action"/>; an error is logged as coming from <paramref name="where"/>.</summary>
    public static void Run(string where, Action action)
    {
        try
        {
            action();
        }
        catch (Exception ex) when (ex is not OutOfMemoryException)
        {
            Report(where, ex);
        }
    }

    /// <summary>Queues work on the window thread, guarded.</summary>
    public static bool Enqueue(DispatcherQueue queue, string where, Action action) =>
        queue.TryEnqueue(() => Run(where, action));

    /// <summary>Queues work on the window thread at a priority, guarded.</summary>
    public static bool Enqueue(DispatcherQueue queue, DispatcherQueuePriority priority, string where, Action action) =>
        queue.TryEnqueue(priority, () => Run(where, action));

    /// <summary>A timer's tick handler, guarded.</summary>
    public static TypedEventHandler<DispatcherQueueTimer, object> Tick(string where, Action action) =>
        (_, _) => Run(where, action);

    /// <summary>A file watcher's handler, guarded: it runs on a background thread, where an error would end the app.</summary>
    public static FileSystemEventHandler Watcher(string where, Action<FileSystemEventArgs> action) =>
        (_, e) => Run(where, () => action(e));

    /// <summary>Lets work run on without waiting for it; an error it ends in is logged.</summary>
    public static void Forget(Task work, string where) =>
        _ = work.ContinueWith(t => Report(where, t.Exception), CancellationToken.None, TaskContinuationOptions.OnlyOnFaulted, TaskScheduler.Default);

    /// <summary>Writes an error that was caught to the log; the app carries on.</summary>
    public static void Report(string where, Exception? ex) =>
        AppLog.Write(LogLevel.Error, $"error in {where}, the app carries on: {ex}");

    /// <summary>
    /// Logs an error nothing caught, at once, since the app ends right after it: Windows ends a process whose
    /// background thread lets an error through. Returns false, so that, used in an exception filter, it lets the error
    /// go on with its stack whole.
    /// </summary>
    public static bool Unhandled(string where, Exception? ex)
    {
        AppLog.Write(LogLevel.Error, $"unhandled error in {where}, the app ends: {ex}");
        AppLog.Flush();
#if DEBUG
        FaultCheck.EndIfRunning();
#endif
        return false;
    }
}
