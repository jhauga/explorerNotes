using System.IO.Pipes;
using System.Security.Principal;
using System.Text;
using Microsoft.UI.Dispatching;

namespace ExplorerNote.App;

/// <summary>
/// Keeps one copy of the app per user. The first copy holds a named mutex and listens on a named pipe that only the
/// same user can open. A later copy, such as the one Windows starts when a note is double-clicked, passes its command
/// through the pipe and ends. Commands are one line: "open", a tab and a path; "new-note"; or "quit". The answer is one
/// line too: "ok", or, for "open", "ok" and the note window's handle in hexadecimal, sent once the window is showing.
/// The later copy then brings that window to the front itself: Windows lets it, as the process File Explorer just
/// started, while by Microsoft's page the right it hands on with AllowSetForegroundWindow ends at the owner's next
/// input. The running copy asks for the front too, as the note opens (PLAN.md 5.8).
/// </summary>
internal sealed class SingleInstance : IDisposable
{
    private static readonly string Name = "ExplorerNote." + WindowsIdentity.GetCurrent().User?.Value;

    private readonly Mutex _mutex;
    private readonly CancellationTokenSource _stop = new();

    private SingleInstance(Mutex mutex) => _mutex = mutex;

    /// <summary>
    /// Becomes the one copy, or hands <paramref name="command"/> to the copy already running. Null when it was handed
    /// on, or when nothing was running and the command needs nothing started.
    /// </summary>
    public static SingleInstance? Claim(string command)
    {
        var mutex = new Mutex(initiallyOwned: true, @"Local\" + Name, out bool createdNew);
        if (createdNew)
        {
            return new SingleInstance(mutex);
        }

        mutex.Dispose();
        Send(command);
        return null;
    }

    /// <summary>Asks the running copy, if there is one, to quit, and waits up to eight seconds for it to end.</summary>
    public static void QuitRunning()
    {
        if (!IsRunning())
        {
            return;
        }

        Send("quit");
        for (int i = 0; i < 80 && IsRunning(); i++)
        {
            Thread.Sleep(100);
        }
    }

    /// <summary>What the last command passed on came to, for the log: how the note window was brought forward.</summary>
    public static string HandedOn { get; private set; } = string.Empty;

    /// <summary>
    /// Starts listening; each command is passed to <paramref name="handle"/> on the UI thread, and what it returns, a
    /// window handle or nothing, goes back with the answer.
    /// </summary>
    public void Listen(DispatcherQueue queue, Func<string, string> handle) =>
        _ = Task.Run(() => ListenAsync(queue, handle)).ContinueWith(
            listening => AppLog.Write(LogLevel.Error, "the pipe stopped listening: " + listening.Exception),
            CancellationToken.None,
            TaskContinuationOptions.OnlyOnFaulted,
            TaskScheduler.Default);

    public void Dispose()
    {
        _stop.Cancel();
        _mutex.ReleaseMutex();
        _mutex.Dispose();
        _stop.Dispose();
    }

    private static bool IsRunning()
    {
        if (!Mutex.TryOpenExisting(@"Local\" + Name, out Mutex? running))
        {
            return false;
        }

        running.Dispose();
        return true;
    }

    private static void Send(string command)
    {
        // The first copy may still be starting, so try for a few seconds.
        for (int attempt = 0; attempt < 25; attempt++)
        {
            var pipe = new NamedPipeClientStream(".", Name, PipeDirection.InOut, PipeOptions.CurrentUserOnly);
            try
            {
                pipe.Connect(200);

                // Let the running copy bring a note to the front as well, which Windows allows only with this
                // process's permission, since this process is the one the user just started.
                if (NativeMethods.GetNamedPipeServerProcessId(pipe.SafePipeHandle.DangerousGetHandle(), out uint server))
                {
                    _ = NativeMethods.AllowSetForegroundWindow(server);
                }

                using var writer = new StreamWriter(pipe, new UTF8Encoding(false), leaveOpen: true) { AutoFlush = true };
                writer.WriteLine(command);
            }
            catch (Exception ex) when (ex is TimeoutException or IOException)
            {
                pipe.Dispose();
                Thread.Sleep(100);
                continue;
            }

            // The command is delivered; from here it is never sent again. The running copy may end as it answers, as
            // after "quit", which closes the pipe with no answer.
            string? answer = null;
            try
            {
                using var reader = new StreamReader(pipe, new UTF8Encoding(false), leaveOpen: true);
                answer = reader.ReadLine();
            }
            catch (IOException)
            {
            }
            finally
            {
                pipe.Dispose();
            }

            BringForward(answer);
            return;
        }
    }

    // Brings the note window named in the answer to the front, from this process, which File Explorer started.
    private static void BringForward(string? answer)
    {
        if (answer is null || !answer.StartsWith("ok ", StringComparison.Ordinal)
            || !long.TryParse(answer.AsSpan(3), System.Globalization.NumberStyles.HexNumber, System.Globalization.CultureInfo.InvariantCulture, out long value))
        {
            HandedOn = "no window to bring forward";
            return;
        }

        var window = (nint)value;
        bool taken = NativeMethods.SetForegroundWindow(window);
        HandedOn = $"brought the note 0x{window:X} to the front from this copy: {taken}; in front: {NativeMethods.GetForegroundWindow() == window}";
    }

    private async Task ListenAsync(DispatcherQueue queue, Func<string, string> handle)
    {
        while (!_stop.IsCancellationRequested)
        {
            try
            {
                using var pipe = new NamedPipeServerStream(Name, PipeDirection.InOut, 1, PipeTransmissionMode.Byte, PipeOptions.CurrentUserOnly | PipeOptions.Asynchronous);
                await pipe.WaitForConnectionAsync(_stop.Token);
                using var reader = new StreamReader(pipe, new UTF8Encoding(false), leaveOpen: true);
                using var writer = new StreamWriter(pipe, new UTF8Encoding(false), leaveOpen: true) { AutoFlush = true };
                string? command = await reader.ReadLineAsync(_stop.Token);
                string answer = "ok";
                if (command is not null)
                {
                    // The command runs on the window thread; its answer, a note window's handle, goes back once it is
                    // known, or plain "ok" after five seconds at most.
                    var handled = new TaskCompletionSource<string>(TaskCreationOptions.RunContinuationsAsynchronously);
                    bool queued = Guard.Enqueue(queue, "a pipe command", () =>
                    {
                        string result = string.Empty;
                        try
                        {
                            result = handle(command);
                        }
                        finally
                        {
                            handled.TrySetResult(result);
                        }
                    });
                    if (!queued)
                    {
                        handled.TrySetResult(string.Empty);
                    }

                    try
                    {
                        string window = await handled.Task.WaitAsync(TimeSpan.FromSeconds(5), _stop.Token);
                        if (window.Length > 0)
                        {
                            answer = "ok " + window;
                        }
                    }
                    catch (TimeoutException)
                    {
                    }
                }

                await writer.WriteLineAsync(answer);
            }
            catch (OperationCanceledException)
            {
                return;
            }
            catch (Exception ex) when (ex is not OutOfMemoryException)
            {
                // A broken connection or any other error ends only that command; the pipe listens again, so a later
                // double-click still reaches the app.
                Guard.Report("the pipe", ex);
                await Task.Delay(200, CancellationToken.None);
            }
        }
    }
}

internal static partial class NativeMethods
{
    [System.Runtime.InteropServices.LibraryImport("kernel32.dll")]
    [return: System.Runtime.InteropServices.MarshalAs(System.Runtime.InteropServices.UnmanagedType.Bool)]
    public static partial bool GetNamedPipeServerProcessId(nint pipe, out uint processId);
}
