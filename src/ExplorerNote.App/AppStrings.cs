using System.Globalization;
using Microsoft.Windows.ApplicationModel.Resources;

namespace ExplorerNote.App;

/// <summary>Text the user sees, read from Strings/en-us/Resources.resw.</summary>
internal static class AppStrings
{
    private static readonly ResourceLoader Loader = new();

    public static string CannotSave(string reason) => Format("CannotSave", reason);

    public static string CannotRename(string reason) => Format("CannotRename", reason);

    private static string Format(string name, string argument) =>
        string.Format(CultureInfo.CurrentCulture, Loader.GetString(name), argument);
}
