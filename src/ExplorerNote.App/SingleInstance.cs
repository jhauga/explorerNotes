using System.IO.Pipes;
using System.Security.Principal;
using System.Text;
using Microsoft.UI.Dispatching;

namespace ExplorerNote.App;

/// <summary>
/// Keeps one copy of the app per user. The first copy holds a named mutex and listens on a named pipe that only the
/// same user can open. A later copy, such as the one Windows starts when a note is double-clicked, passes its command
/// through the pipe and ends. Commands are one line: "open", a tab and a path; "new-note"; or "quit".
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

    /// <summary>Starts listening; each command is passed to <paramref name="handle"/> on the UI thread.</summary>
    public void Listen(DispatcherQueue queue, Action<string> handle) => _ = Task.Run(() => ListenAsync(queue, handle));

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
            try
            {
                using var pipe = new NamedPipeClientStream(".", Name, PipeDirection.InOut, PipeOptions.CurrentUserOnly);
                pipe.Connect(200);

                // Let the running copy bring a note to the front, which Windows allows only with this process's
                // permission, since this process is the one the user just started.
                if (NativeMethods.GetNamedPipeServerProcessId(pipe.SafePipeHandle.DangerousGetHandle(), out uint server))
                {
                    _ = NativeMethods.AllowSetForegroundWindow(server);
                }

                using var writer = new StreamWriter(pipe, new UTF8Encoding(false), leaveOpen: true) { AutoFlush = true };
                using var reader = new StreamReader(pipe, new UTF8Encoding(false), leaveOpen: true);
                writer.WriteLine(command);
                _ = reader.ReadLine();
                return;
            }
            catch (Exception ex) when (ex is TimeoutException or IOException)
            {
                Thread.Sleep(100);
            }
        }
    }

    private async Task ListenAsync(DispatcherQueue queue, Action<string> handle)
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
                if (command is not null)
                {
                    queue.TryEnqueue(() => handle(command));
                }

                await writer.WriteLineAsync("ok");
            }
            catch (OperationCanceledException)
            {
                return;
            }
            catch (IOException ex)
            {
                DebugLog.Write("pipe: " + ex.Message);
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
