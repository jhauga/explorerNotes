using System.Runtime.InteropServices;

namespace ExplorerNote.Core;

/// <summary>
/// The order File Explorer uses for names sorted by name, ascending: Windows' StrCmpLogicalW, which treats digits as
/// numbers. Experiment C in PLAN.md showed it matches a real Explorer window exactly.
/// </summary>
public static partial class NoteSort
{
    public static IComparer<string> Comparer { get; } = Comparer<string>.Create(Compare);

    public static int Compare(string? x, string? y)
    {
        if (x is null || y is null)
        {
            return x is null ? (y is null ? 0 : -1) : 1;
        }

        return StrCmpLogicalW(x, y);
    }

    [LibraryImport("shlwapi.dll", StringMarshalling = StringMarshalling.Utf16)]
    private static partial int StrCmpLogicalW(string psz1, string psz2);
}
