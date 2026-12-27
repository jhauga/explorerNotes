using ExplorerNote.Core;
using Microsoft.UI.Xaml;

namespace ExplorerNote.App;

/// <summary>
/// Starts the app. With a note's path, opens that note. With no arguments or --background, runs in the background
/// with its hotkey and tray icon. --new-note acts like the hotkey in the File Explorer window used last. --quit ends
/// the copy that is running. --register and --unregister add and remove the note file type for the current user.
/// --install and --uninstall install the app for the current user and remove it; --quiet skips their messages, and
/// --keep-settings or --remove-settings answers uninstall's question ahead.
/// Only one copy runs per user: a second one passes its command to the first and ends.
/// </summary>
[System.Diagnostics.CodeAnalysis.SuppressMessage(
    "Design",
    "CA1001:Types that own disposable fields should be disposable",
    Justification = "The app's life is the process's, and Stop releases the host and the single-copy lock before it ends.")]
public partial class App : Application
{
    private SingleInstance? _instance;
    private NoteHost? _host;

    public App()
    {
        InitializeComponent();
        DispatcherShutdownMode = DispatcherShutdownMode.OnExplicitShutdown;
        UnhandledException += (_, e) => LogCrash(e.Exception);
    }

    protected override void OnLaunched(LaunchActivatedEventArgs args)
    {
        string[] commandLine = Environment.GetCommandLineArgs()[1..];
        string exe = Environment.ProcessPath ?? Path.Combine(AppContext.BaseDirectory, "ExplorerNote.exe");
        try
        {
#if DEBUG
            // Debug builds only: ExplorerNote.exe --motion-check <output folder> <note>, used by
            // tests/WindowChecks/Run-MotionChecks.ps1. It runs on its own, outside the one-copy rule.
            if (commandLine.Length == 3 && commandLine[0] == "--motion-check")
            {
                var window = new NoteWindow(commandLine[2], NoteName.DefaultPrefix);
                window.Closed += (_, _) => Exit();
                window.Open();
                _ = new MotionCheck(window, commandLine[1]).RunAsync();
                return;
            }
#endif
            if (commandLine.Length > 0 && commandLine[0] is "--install" or "--uninstall")
            {
                InstallOrUninstall(commandLine);
                return;
            }

            string? command = commandLine switch
            {
                ["--register"] => Register(exe),
                ["--unregister"] => Unregister(exe),
                [] or ["--background"] => string.Empty,
                ["--new-note"] => "new-note",
                ["--quit"] => "quit",
                [string path] when !path.StartsWith("--", StringComparison.Ordinal) => "open\t" + Path.GetFullPath(path),
                _ => null,
            };

            _instance = command is null ? null : SingleInstance.Claim(command);
            if (_instance is null || command == "quit")
            {
                // Handed to the copy already running, nothing to start, or nothing running to quit.
                Stop();
                return;
            }

            var queue = Microsoft.UI.Dispatching.DispatcherQueue.GetForCurrentThread();
            _host = new NoteHost(queue, new JsonSettingsStore(queue), Stop);
            _instance.Listen(queue, _host.Handle);
            _host.Handle(command!);
        }
        catch (Exception ex) when (LogCrash(ex))
        {
            // Never reached: LogCrash returns false, so the error still ends the program.
        }
    }

    private void InstallOrUninstall(string[] commandLine)
    {
        bool quiet = commandLine.Contains("--quiet");
        var installer = new Installer(new FileTypeRegistrar(), new RunKeyStartup());
        try
        {
            if (commandLine[0] == "--install")
            {
                installer.Install();
                Tell(quiet, AppStrings.Installed(JsonSettingsStore.ReadOnce().Hotkey), NativeMethods.MbIconInformation);
            }
            else
            {
                bool keep = commandLine.Contains("--keep-settings")
                    || (!commandLine.Contains("--remove-settings")
                        && NativeMethods.MessageBoxW(0, AppStrings.KeepSettingsQuestion, AppStrings.AppName, NativeMethods.MbYesNo | NativeMethods.MbIconQuestion) == NativeMethods.IdYes);
                installer.Uninstall(keep);
                Tell(quiet, AppStrings.Uninstalled(Installer.InstallFolder), NativeMethods.MbIconInformation);
            }

            Stop();
        }
        catch (Exception ex) when (ex is IOException or UnauthorizedAccessException or System.Security.SecurityException)
        {
            Tell(quiet, AppStrings.InstallFailed(ex.Message), NativeMethods.MbIconWarning);
            Environment.Exit(1);
        }
    }

    private static void Tell(bool quiet, string message, uint icon)
    {
        if (!quiet)
        {
            _ = NativeMethods.MessageBoxW(0, message, AppStrings.AppName, icon);
        }
    }

    private static string? Register(string exe)
    {
        new FileTypeRegistrar().Register(exe, Path.Combine(AppContext.BaseDirectory, "note.ico"));
        return null;
    }

    private static string? Unregister(string exe)
    {
        new FileTypeRegistrar().Unregister(exe);
        return null;
    }

    private void Stop()
    {
        _host?.Dispose();
        _host = null;
        _instance?.Dispose();
        _instance = null;
        Exit();
    }

    // In debug builds, writes the full error to crash.log beside the program, in the build output folder.
    private static bool LogCrash(Exception ex)
    {
#if DEBUG
        File.AppendAllText(Path.Combine(AppContext.BaseDirectory, "crash.log"), $"{DateTime.Now:O}{Environment.NewLine}{ex}{Environment.NewLine}");
#endif
        _ = ex;
        return false;
    }
}
