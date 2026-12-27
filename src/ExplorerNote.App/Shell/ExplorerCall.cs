using System.Collections.Concurrent;

namespace ExplorerNote.App;

/// <summary>What became of a call into File Explorer made with a time limit.</summary>
/// <param name="Answered">False when the call did not finish in time.</param>
/// <param name="Value">The call's result, when it finished without an error.</param>
/// <param name="Error">The error the call ended in, if any.</param>
internal readonly record struct ExplorerAnswer<T>(bool Answered, T? Value, Exception? Error);

/// <summary>
/// Makes the app's calls into File Explorer on a thread of their own, with a time limit, so the thread that runs the
/// windows never waits on File Explorer. The thread is in a single-threaded apartment, as File Explorer's objects
/// expect: called from COM's multithreaded apartment instead, a view answered no window for its tab (PLAN.md section
/// 5.7). Calls run one at a time, in order, and an object one call finds can be used by the next. A call that does not
/// finish in time is left to finish on that thread, which is then used no more; later calls go to a new one.
/// </summary>
internal static class ExplorerCall
{
    /// <summary>How long one call into File Explorer may take.</summary>
    public static readonly TimeSpan TimeLimit = TimeSpan.FromSeconds(3);

    private static readonly Lock s_lock = new();
    private static ExplorerThread s_thread = new();

    public static async Task<ExplorerAnswer<T>> RunAsync<T>(Func<T> call, TimeSpan limit)
    {
        ExplorerThread thread;
        lock (s_lock)
        {
            thread = s_thread;
        }

        Task<T> work = thread.Run(call);
        try
        {
            T value = await work.WaitAsync(limit).ConfigureAwait(true);
            return new ExplorerAnswer<T>(true, value, null);
        }
        catch (TimeoutException)
        {
            // The thread is held up in File Explorer. Later calls go to a new one; this one ends when, if ever, the
            // call returns. Should the call end in an error, the error is looked at here, so it is not reported later
            // as one nobody saw.
            lock (s_lock)
            {
                if (s_thread == thread)
                {
                    s_thread = new ExplorerThread();
                }
            }

            thread.Retire();
            _ = work.ContinueWith(t => _ = t.Exception, CancellationToken.None, TaskContinuationOptions.OnlyOnFaulted, TaskScheduler.Default);
            return new ExplorerAnswer<T>(false, default, null);
        }
        catch (Exception ex) when (ex is not OutOfMemoryException)
        {
            return new ExplorerAnswer<T>(true, default, ex);
        }
    }
}

/// <summary>A thread in a single-threaded apartment that runs the calls given to it one at a time.</summary>
[System.Diagnostics.CodeAnalysis.SuppressMessage(
    "Design",
    "CA1001:Types that own disposable fields should be disposable",
    Justification = "The queue lives as long as its thread, which may be held up in File Explorer past any point it could be disposed at.")]
internal sealed class ExplorerThread
{
    private readonly BlockingCollection<Action> _work = [];

    public ExplorerThread()
    {
        var thread = new Thread(() =>
        {
            // Waiting for work on a thread in a single-threaded apartment lets COM's messages through, as it must.
            foreach (Action call in _work.GetConsumingEnumerable())
            {
                call();
            }
        })
        {
            IsBackground = true,
            Name = "File Explorer calls",
        };
        thread.SetApartmentState(ApartmentState.STA);
        thread.Start();
    }

    public Task<T> Run<T>(Func<T> call)
    {
        var done = new TaskCompletionSource<T>(TaskCreationOptions.RunContinuationsAsynchronously);
        try
        {
            _work.Add(() =>
            {
                try
                {
                    done.SetResult(call());
                }
                catch (Exception ex) when (ex is not OutOfMemoryException)
                {
                    done.SetException(ex);
                }
            });
        }
        catch (InvalidOperationException ex)
        {
            // The thread was retired between being picked and being given the call.
            done.SetException(ex);
        }

        return done.Task;
    }

    /// <summary>Takes no more calls; the thread ends once the one it is in returns.</summary>
    public void Retire() => _work.CompleteAdding();
}
