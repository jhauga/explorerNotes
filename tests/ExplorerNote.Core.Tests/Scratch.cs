using System.Text;

namespace ExplorerNote.Core.Tests;

/// <summary>
/// A scratch folder of its own for one test, inside the test's build output so nothing lands outside the repository.
/// Removed with everything in it when the test ends.
/// </summary>
internal sealed class Scratch : IDisposable
{
    public Scratch()
    {
        Folder = Path.Combine(AppContext.BaseDirectory, "scratch", Guid.NewGuid().ToString("N")[..12]);
        Directory.CreateDirectory(Folder);
    }

    public string Folder { get; }

    public string PathOf(string name) => System.IO.Path.Join(Folder, name);

    public string Write(string name, string text) => Write(name, new UTF8Encoding(false).GetBytes(text));

    public string Write(string name, byte[] bytes)
    {
        string path = PathOf(name);
        File.WriteAllBytes(path, bytes);
        return path;
    }

    /// <summary>Every name in the folder, hidden ones included, in ordinal order and separated by " | ".</summary>
    public string Listing() =>
        string.Join(" | ", Directory.GetFileSystemEntries(Folder).Select(System.IO.Path.GetFileName).Order(StringComparer.Ordinal));

    public void Dispose()
    {
        if (!Directory.Exists(Folder))
        {
            return;
        }

        foreach (string file in Directory.GetFiles(Folder, "*", SearchOption.AllDirectories))
        {
            File.SetAttributes(file, FileAttributes.Normal);
        }

        Directory.Delete(Folder, recursive: true);
    }
}
