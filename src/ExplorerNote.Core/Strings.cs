using System.Globalization;
using System.Resources;

namespace ExplorerNote.Core;

/// <summary>Text the user sees, read from Strings.resx.</summary>
internal static class Strings
{
    private static readonly ResourceManager Resources = new("ExplorerNote.Core.Strings", typeof(Strings).Assembly);

    public static string FolderNotFound => Get(nameof(FolderNotFound));

    public static string NoteNotFound => Get(nameof(NoteNotFound));

    public static string AccessDenied => Get(nameof(AccessDenied));

    public static string NoteReadOnly => Get(nameof(NoteReadOnly));

    public static string InUse => Get(nameof(InUse));

    public static string DiskFull => Get(nameof(DiskFull));

    public static string PathTooLong => Get(nameof(PathTooLong));

    public static string TooManyCopies => Get(nameof(TooManyCopies));

    public static string TooLarge => Get(nameof(TooLarge));

    public static string NotUtf8 => Get(nameof(NotUtf8));

    public static string NameTaken(string name) => Format(nameof(NameTaken), name);

    public static string InTheWay(string name) => Format(nameof(InTheWay), name);

    public static string Unexpected(string detail) => Format(nameof(Unexpected), detail);

    private static string Get(string name) => Resources.GetString(name, CultureInfo.CurrentUICulture) ?? name;

    private static string Format(string name, string argument) =>
        string.Format(CultureInfo.CurrentCulture, Get(name), argument);
}
