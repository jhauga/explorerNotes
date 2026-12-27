using System.Globalization;
using Microsoft.Windows.ApplicationModel.Resources;

namespace ExplorerNote.App;

/// <summary>Text the user sees, read from Strings/en-us/Resources.resw.</summary>
internal static class AppStrings
{
    private static readonly ResourceLoader Loader = new();

    public static string AppName => Loader.GetString(nameof(AppName));

    public static string FileTypeName => Loader.GetString(nameof(FileTypeName));

    public static string MenuNewNote => Loader.GetString(nameof(MenuNewNote));

    public static string MenuOpenSettings => Loader.GetString(nameof(MenuOpenSettings));

    public static string MenuAbout => Loader.GetString(nameof(MenuAbout));

    public static string MenuQuit => Loader.GetString(nameof(MenuQuit));

    public static string NoticeOpenFolderFirst => Loader.GetString(nameof(NoticeOpenFolderFirst));

    public static string NoticeZipFolder => Loader.GetString(nameof(NoticeZipFolder));

    public static string NoticeRenameNotStarted => Loader.GetString(nameof(NoticeRenameNotStarted));

    public static string NoticeExplorerNotAnswering => Loader.GetString(nameof(NoticeExplorerNotAnswering));

    public static string SettingPrefixInvalid => Loader.GetString(nameof(SettingPrefixInvalid));

    public static string SettingHotkeyInvalid => Loader.GetString(nameof(SettingHotkeyInvalid));

    public static string NoteFileGone => Loader.GetString(nameof(NoteFileGone));

    public static string ConflictSuffix => Loader.GetString(nameof(ConflictSuffix));

    public static string NoteConflictNotKept => Loader.GetString(nameof(NoteConflictNotKept));

    public static string KeepSettingsQuestion => Loader.GetString(nameof(KeepSettingsQuestion));

    public static string Installed(string hotkey) => Format(nameof(Installed), hotkey);

    public static string Uninstalled(string folder) => Format(nameof(Uninstalled), folder);

    public static string InstallFailed(string detail) => Format(nameof(InstallFailed), detail);

    public static string CannotSave(string reason) => Format(nameof(CannotSave), reason);

    public static string CannotRename(string reason) => Format(nameof(CannotRename), reason);

    public static string NoticeNotCreated(string reason) => Format(nameof(NoticeNotCreated), reason);

    public static string NoticeHotkeyTaken(string hotkey) => Format(nameof(NoticeHotkeyTaken), hotkey);

    public static string SettingsUnreadable(string detail) => Format(nameof(SettingsUnreadable), detail);

    public static string NoteConflict(string otherTitle) => Format(nameof(NoteConflict), otherTitle);

    public static string AboutText(string version, string hotkey) =>
        string.Format(CultureInfo.CurrentCulture, Loader.GetString(nameof(AboutText)), version, hotkey);

    private static string Format(string name, string argument) =>
        string.Format(CultureInfo.CurrentCulture, Loader.GetString(name), argument);
}
