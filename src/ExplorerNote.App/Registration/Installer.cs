using System.Diagnostics;
using System.Reflection;
using Microsoft.Win32;

namespace ExplorerNote.App;

/// <summary>
/// Installs the app for the current user, with no administrator rights, and removes it again. Everything it writes is
/// listed in PLAN.md section 6. Uninstalling never touches a note.
/// </summary>
internal sealed class Installer(IFileTypeRegistrar fileType, IStartupRegistrar startup)
{
    private const string UninstallKey = @"Software\Microsoft\Windows\CurrentVersion\Uninstall\ExplorerNote";
    private const string ExeName = "ExplorerNote.exe";

    /// <summary>Where the app is installed: %LOCALAPPDATA%\Programs\ExplorerNote.</summary>
    public static string InstallFolder { get; } =
        Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Programs", "ExplorerNote");

    /// <summary>
    /// Copies the app's folder to the install folder, unless it runs from there already, registers the note file type
    /// and the uninstall entry, starts the app with Windows if the settings say so, and starts it now.
    /// </summary>
    public void Install()
    {
        SingleInstance.QuitRunning();
        string source = Path.TrimEndingDirectorySeparator(AppContext.BaseDirectory);
        string target = InstallFolder;
        if (!string.Equals(source, target, StringComparison.OrdinalIgnoreCase))
        {
            CopyFolder(source, target);
        }

        string exe = Path.Combine(target, ExeName);
        fileType.Register(exe, Path.Combine(target, "note.ico"));
        if (JsonSettingsStore.ReadOnce().StartWithWindows)
        {
            startup.Enable(exe);
        }
        else
        {
            startup.Disable();
        }

        using (RegistryKey entry = Registry.CurrentUser.CreateSubKey(UninstallKey))
        {
            entry.SetValue("DisplayName", AppStrings.AppName);
            entry.SetValue("DisplayVersion", Version);
            entry.SetValue("DisplayIcon", Path.Combine(target, "note.ico"));
            entry.SetValue("InstallLocation", target);
            entry.SetValue("UninstallString", $"\"{exe}\" --uninstall");
            entry.SetValue("NoModify", 1, RegistryValueKind.DWord);
            entry.SetValue("NoRepair", 1, RegistryValueKind.DWord);
        }

        using Process? started = Process.Start(new ProcessStartInfo(exe, "--background") { UseShellExecute = false });
    }

    /// <summary>
    /// Ends the running app and removes every registry entry of PLAN.md section 6, including those Windows added for
    /// the file type. The settings are kept or removed as <paramref name="keepSettings"/> says. The program's own
    /// folder stays, since this program runs from it; the caller says so to the user.
    /// </summary>
    public void Uninstall(bool keepSettings)
    {
        SingleInstance.QuitRunning();
        string installed = Path.Combine(InstallFolder, ExeName);
        fileType.Unregister(installed);
        string running = Environment.ProcessPath ?? installed;
        if (!string.Equals(running, installed, StringComparison.OrdinalIgnoreCase))
        {
            fileType.Unregister(running);
        }

        startup.Disable();
        Registry.CurrentUser.DeleteSubKeyTree(UninstallKey, throwOnMissingSubKey: false);
        if (!keepSettings)
        {
            JsonSettingsStore.Delete();
        }
    }

    private static string Version =>
        Assembly.GetExecutingAssembly().GetName().Version?.ToString(3) ?? "0.0.0";

    private static void CopyFolder(string source, string target)
    {
        foreach (string file in Directory.EnumerateFiles(source, "*", SearchOption.AllDirectories))
        {
            string name = Path.GetFileName(file);
            if (name is "debug.log" or "crash.log")
            {
                continue;
            }

            string destination = Path.Combine(target, Path.GetRelativePath(source, file));
            Directory.CreateDirectory(Path.GetDirectoryName(destination)!);
            File.Copy(file, destination, overwrite: true);
        }
    }
}
