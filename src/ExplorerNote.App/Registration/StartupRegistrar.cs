using Microsoft.Win32;

namespace ExplorerNote.App;

/// <summary>Starts the app with Windows. PowerToys replaces this with its own startup.</summary>
internal interface IStartupRegistrar
{
    void Enable(string exePath);

    void Disable();
}

/// <summary>One value under HKEY_CURRENT_USER's Run key, which Windows reads at sign-in.</summary>
internal sealed class RunKeyStartup : IStartupRegistrar
{
    private const string RunKey = @"Software\Microsoft\Windows\CurrentVersion\Run";
    private const string ValueName = "ExplorerNote";

    public void Enable(string exePath)
    {
        using RegistryKey run = Registry.CurrentUser.CreateSubKey(RunKey);
        run.SetValue(ValueName, $"\"{exePath}\" --background");
    }

    public void Disable()
    {
        using RegistryKey? run = Registry.CurrentUser.OpenSubKey(RunKey, writable: true);
        run?.DeleteValue(ValueName, throwOnMissingValue: false);
    }
}
