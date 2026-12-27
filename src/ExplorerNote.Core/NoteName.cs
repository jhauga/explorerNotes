using System.Buffers;
using System.Collections.Frozen;
using System.Globalization;
using System.Text;

namespace ExplorerNote.Core;

/// <summary>
/// Turns a note's title into a file name and back. A note's file name is the prefix, the title and the extension.
/// The extension is what makes a file a note; the prefix only sorts notes near the top of a folder.
/// </summary>
public static class NoteName
{
    public const string Extension = ".xnote";

    public const string DefaultPrefix = "#";

    public const string DefaultTitle = "New Note";

    public const int MaxPrefixLength = 16;

    /// <summary>The longest full path Windows accepts without long path support: MAX_PATH less its terminating null.</summary>
    public const int MaxPathLength = 259;

    /// <summary>The longest single name a volume commonly accepts.</summary>
    public const int MaxComponentLength = 255;

    /// <summary>The temporary file used while saving is the note's name with these added, and must fit too.</summary>
    internal const string TempStart = "~";

    internal const string TempEnd = ".tmp";

    private static readonly SearchValues<char> Forbidden = SearchValues.Create("\\/:*?\"<>|");

    // Device names Windows reserves in every folder, from Microsoft's "Naming Files, Paths, and Namespaces".
    private static readonly FrozenSet<string> ReservedNames = new[]
    {
        "CON", "PRN", "AUX", "NUL",
        "COM1", "COM2", "COM3", "COM4", "COM5", "COM6", "COM7", "COM8", "COM9", "COM¹", "COM²", "COM³",
        "LPT1", "LPT2", "LPT3", "LPT4", "LPT5", "LPT6", "LPT7", "LPT8", "LPT9", "LPT¹", "LPT²", "LPT³",
    }.ToFrozenSet(StringComparer.OrdinalIgnoreCase);

    /// <summary>Whether a path or file name has the note extension, in any case.</summary>
    public static bool IsNoteFile(string path) =>
        Path.GetExtension(path).Equals(Extension, StringComparison.OrdinalIgnoreCase);

    /// <summary>Whether a prefix may be used: short, and only characters Windows allows in names. Empty is allowed.</summary>
    public static bool IsValidPrefix(string prefix)
    {
        ArgumentNullException.ThrowIfNull(prefix);
        return prefix.Length <= MaxPrefixLength
            && !prefix.AsSpan().ContainsAny(Forbidden)
            && !prefix.Any(char.IsControl);
    }

    /// <summary>
    /// Cleans a typed title so Windows accepts it as a name. A colon at the end is dropped, since the note window shows
    /// one anyway. Other colons become " - ", so "NOTE: text" becomes "NOTE - text". Slashes and the bar become "-",
    /// a double quote becomes a single one, angle brackets become parentheses, and "*" and "?" are removed. Runs of
    /// spaces become one, and spaces and dots are trimmed from both ends. An empty result becomes "New Note".
    /// </summary>
    public static string CleanTitle(string title)
    {
        ArgumentNullException.ThrowIfNull(title);
        string text = title.TrimEnd();
        while (text.EndsWith(':'))
        {
            text = text[..^1].TrimEnd();
        }

        var builder = new StringBuilder(text.Length + 8);
        foreach (char c in text)
        {
            switch (c)
            {
                case ':':
                    builder.Append(" - ");
                    break;
                case '/' or '\\' or '|':
                    builder.Append('-');
                    break;
                case '"':
                    builder.Append('\'');
                    break;
                case '<':
                    builder.Append('(');
                    break;
                case '>':
                    builder.Append(')');
                    break;
                case '*' or '?':
                    break;
                default:
                    builder.Append(char.IsControl(c) ? ' ' : c);
                    break;
            }
        }

        string cleaned = CollapseSpaces(builder.ToString()).Trim(' ', '.');
        return cleaned.Length == 0 ? DefaultTitle : cleaned;
    }

    /// <summary>Whether a name already starts with the prefix, or with the prefix less its trailing spaces.</summary>
    public static bool HasPrefix(string name, string prefix) => MatchPrefix(name, prefix) > 0;

    /// <summary>
    /// The title shown for a note's file name: the name without the extension and without the prefix. When removing
    /// the prefix would leave nothing, as in "#.xnote", the whole name is the title.
    /// </summary>
    public static string TitleFromFileName(string fileName, string prefix)
    {
        ArgumentNullException.ThrowIfNull(fileName);
        string name = Path.GetFileName(fileName);
        if (IsNoteFile(name))
        {
            name = name[..^Extension.Length];
        }

        int matched = MatchPrefix(name, prefix);
        if (matched > 0)
        {
            string rest = name[matched..].TrimStart(' ');
            if (rest.Length > 0)
            {
                return rest;
            }
        }

        return name;
    }

    /// <summary>
    /// The file name, with extension, for a title in a folder: the title cleaned, the prefix added unless the title
    /// already starts with it, shortened from the end until the full path fits, made safe from device names, and with
    /// " (2)", " (3)" and so on added when <paramref name="number"/> is above 1. Null when the folder's path is too long
    /// for any name.
    /// </summary>
    public static string? FileNameFor(string folder, string title, string prefix, int number = 1)
    {
        ArgumentNullException.ThrowIfNull(folder);
        ArgumentNullException.ThrowIfNull(prefix);
        ArgumentOutOfRangeException.ThrowIfLessThan(number, 1);

        string suffix = number > 1 ? string.Create(CultureInfo.InvariantCulture, $" ({number})") : string.Empty;
        int folderLength = Path.Join(folder, "x").Length - 1;
        int nameBudget = Math.Min(MaxPathLength - folderLength, MaxComponentLength) - TempStart.Length - TempEnd.Length;
        int budget = nameBudget - suffix.Length - Extension.Length;

        string cleaned = CleanTitle(title);
        string head = HasPrefix(cleaned, prefix) ? string.Empty : prefix;
        if (budget < head.Length + 1)
        {
            return null;
        }

        string body = TrimEndSpacesAndDots(ShortenTo(cleaned, budget - head.Length));
        if (body.Length == 0)
        {
            return null;
        }

        string name = MakeDeviceSafe(head + body, budget);
        return name.Length == 0 ? null : name + suffix + Extension;
    }

    /// <summary>The name shown to people for a note file: its name without the extension.</summary>
    public static string DisplayName(string fileName)
    {
        string name = Path.GetFileName(fileName);
        return IsNoteFile(name) ? name[..^Extension.Length] : name;
    }

    private static int MatchPrefix(string name, string prefix)
    {
        ArgumentNullException.ThrowIfNull(name);
        ArgumentNullException.ThrowIfNull(prefix);
        if (prefix.Length == 0)
        {
            return 0;
        }

        if (name.StartsWith(prefix, StringComparison.Ordinal))
        {
            return prefix.Length;
        }

        string trimmed = prefix.TrimEnd(' ');
        return trimmed.Length > 0 && name.StartsWith(trimmed, StringComparison.Ordinal) ? trimmed.Length : 0;
    }

    private static string MakeDeviceSafe(string name, int budget)
    {
        // "CON", and "CON" followed by an extension such as "CON.notes", name a device. "CON_" and "CON_.notes" do not.
        int dot = name.IndexOf('.', StringComparison.Ordinal);
        string segment = (dot < 0 ? name : name[..dot]).TrimEnd(' ');
        if (!ReservedNames.Contains(segment))
        {
            return name;
        }

        if (name.Length + 1 > budget)
        {
            name = TrimEndSpacesAndDots(ShortenTo(name, budget - 1));
            if (name.Length < segment.Length)
            {
                return string.Empty;
            }
        }

        return name.Insert(segment.Length, "_");
    }

    private static string ShortenTo(string text, int maxLength)
    {
        if (text.Length <= maxLength)
        {
            return text;
        }

        // Cut between whole characters, so an emoji or an accented letter is never split in half.
        int end = 0;
        while (end < text.Length)
        {
            int next = end + StringInfo.GetNextTextElementLength(text, end);
            if (next > maxLength)
            {
                break;
            }

            end = next;
        }

        return text[..end];
    }

    private static string TrimEndSpacesAndDots(string text) => text.TrimEnd(' ', '.');

    private static string CollapseSpaces(string text)
    {
        var builder = new StringBuilder(text.Length);
        foreach (char c in text)
        {
            if (c != ' ' || builder.Length == 0 || builder[^1] != ' ')
            {
                builder.Append(c);
            }
        }

        return builder.ToString();
    }
}
