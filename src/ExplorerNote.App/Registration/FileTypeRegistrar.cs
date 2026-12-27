using ExplorerNote.Core;
using Microsoft.Win32;

namespace ExplorerNote.App;

/// <summary>Registers the note file type for the current user. PowerToys replaces this with its installer.</summary>
internal interface IFileTypeRegistrar
{
    void Register(string exePath, string iconPath);

    void Unregister(string exePath);
}

/// <summary>
/// Writes and removes the file type's registry entries under HKEY_CURRENT_USER only, exactly those listed in PLAN.md
/// section 6, then tells Windows the associations changed so icons and the Type column refresh without restarting
/// File Explorer.
/// </summary>
internal sealed class FileTypeRegistrar : IFileTypeRegistrar
{
    public const string ProgId = "ExplorerNote.Note";

    private const string Classes = @"Software\Classes\";
    private const string ExplorerKey = @"Software\Microsoft\Windows\CurrentVersion\Explorer\";
    private const string MuiCache = @"Software\Classes\Local Settings\Software\Microsoft\Windows\Shell\MuiCache";
    private const string Toasts = @"Software\Microsoft\Windows\CurrentVersion\ApplicationAssociationToasts";
    private const string NotifyIcons = @"Control Panel\NotifyIconSettings";

    public void Register(string exePath, string iconPath)
    {
        using (RegistryKey extension = Registry.CurrentUser.CreateSubKey(Classes + NoteName.Extension))
        {
            extension.SetValue(string.Empty, ProgId);
            extension.SetValue("PerceivedType", "text");
            extension.SetValue("Content Type", "text/plain");
            using RegistryKey shellNew = extension.CreateSubKey("ShellNew");
            shellNew.SetValue("NullFile", string.Empty);
        }

        using (RegistryKey type = Registry.CurrentUser.CreateSubKey(Classes + ProgId))
        {
            type.SetValue(string.Empty, AppStrings.FileTypeName);
            type.SetValue("FriendlyTypeName", AppStrings.FileTypeName);
            type.SetValue("NeverShowExt", string.Empty);
            using RegistryKey icon = type.CreateSubKey("DefaultIcon");
            icon.SetValue(string.Empty, iconPath);
            using RegistryKey command = type.CreateSubKey(@"shell\open\command");
            command.SetValue(string.Empty, $"\"{exePath}\" \"%1\"");
        }

        NotifyAssociationsChanged();
    }

    public void Unregister(string exePath)
    {
        Registry.CurrentUser.DeleteSubKeyTree(Classes + NoteName.Extension, throwOnMissingSubKey: false);
        Registry.CurrentUser.DeleteSubKeyTree(Classes + ProgId, throwOnMissingSubKey: false);

        // Entries Windows adds by itself once the type is used.
        Registry.CurrentUser.DeleteSubKeyTree(ExplorerKey + @"FileExts\" + NoteName.Extension, throwOnMissingSubKey: false);
        Registry.CurrentUser.DeleteSubKeyTree(ExplorerKey + @"RecentDocs\" + NoteName.Extension, throwOnMissingSubKey: false);
        using (RegistryKey? toasts = Registry.CurrentUser.OpenSubKey(Toasts, writable: true))
        {
            toasts?.DeleteValue(ProgId + "_" + NoteName.Extension, throwOnMissingValue: false);
        }

        using (RegistryKey? cache = Registry.CurrentUser.OpenSubKey(MuiCache, writable: true))
        {
            foreach (string name in cache?.GetValueNames() ?? [])
            {
                if (name.StartsWith(exePath + ".", StringComparison.OrdinalIgnoreCase))
                {
                    cache!.DeleteValue(name, throwOnMissingValue: false);
                }
            }
        }

        using (RegistryKey? icons = Registry.CurrentUser.OpenSubKey(NotifyIcons, writable: true))
        {
            foreach (string name in icons?.GetSubKeyNames() ?? [])
            {
                using RegistryKey? icon = icons!.OpenSubKey(name);
                if (string.Equals(icon?.GetValue("ExecutablePath") as string, exePath, StringComparison.OrdinalIgnoreCase))
                {
                    icons.DeleteSubKeyTree(name, throwOnMissingSubKey: false);
                }
            }
        }

        NotifyAssociationsChanged();
    }

    private static void NotifyAssociationsChanged() => NativeMethods.SHChangeNotify(NativeMethods.ShcneAssocChanged, 0, 0, 0);
}
