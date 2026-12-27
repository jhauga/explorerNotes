using System.Diagnostics;

namespace ExplorerNote.App;

/// <summary>
/// Debug builds only: a running log of why a note closed, in debug.log beside the program, in the build output folder.
/// Calls to it are removed from release builds.
/// </summary>
internal static class DebugLog
{
    [Conditional("DEBUG")]
    public static void Write(string message) =>
        File.AppendAllText(
            Path.Combine(AppContext.BaseDirectory, "debug.log"),
            $"{DateTime.Now:HH:mm:ss.fff} [{Environment.ProcessId}] {message}{Environment.NewLine}");
}
