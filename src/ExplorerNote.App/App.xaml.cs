using ExplorerNote.Core;
using Microsoft.UI.Xaml;

namespace ExplorerNote.App;

/// <summary>Opens the note named on the command line and ends when its window closes.</summary>
public partial class App : Application
{
    private NoteWindow? _window;

    public App()
    {
        InitializeComponent();
        UnhandledException += (_, e) => LogCrash(e.Exception);
    }

    protected override void OnLaunched(LaunchActivatedEventArgs args)
    {
        string[] commandLine = Environment.GetCommandLineArgs();
        if (commandLine.Length < 2)
        {
            Exit();
            return;
        }

        try
        {
            _window = new NoteWindow(commandLine[1], NoteName.DefaultPrefix);
            _window.Closed += (_, _) => Exit();
            _window.Open();
        }
        catch (Exception ex) when (LogCrash(ex))
        {
            // Never reached: LogCrash returns false, so the error still ends the program.
        }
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
