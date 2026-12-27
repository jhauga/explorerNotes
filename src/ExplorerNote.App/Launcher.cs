namespace ExplorerNote.App;

/// <summary>Opens files in other programs.</summary>
internal static class Launcher
{
    /// <summary>Opens a file with whatever program opens .txt files, whatever the file's own type is.</summary>
    public static unsafe void OpenAsText(string path, nint owner)
    {
        fixed (char* verb = "open", file = path, textClass = ".txt")
        {
            var info = new NativeMethods.ShellExecuteInfo
            {
                Size = sizeof(NativeMethods.ShellExecuteInfo),
                Mask = NativeMethods.SeeMaskClassName,
                Hwnd = owner,
                Verb = verb,
                File = file,
                Class = textClass,
                Show = NativeMethods.SwShowNormal,
            };
            _ = NativeMethods.ShellExecuteExW(ref info);
        }
    }
}
