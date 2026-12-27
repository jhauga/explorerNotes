using System.Text;

namespace ExplorerNote.Core;

/// <summary>What to do when a rename's new name is already taken.</summary>
public enum NameConflict
{
    /// <summary>Refuse the rename and say why. Used when a person types a title in the note window.</summary>
    Refuse,

    /// <summary>Add " (2)", " (3)" and so on until the name is free. Used when the app adds the prefix back.</summary>
    Number,
}

/// <summary>Anything that stops a note from being edited.</summary>
public enum NoteContentIssue
{
    None,

    /// <summary>The file is not valid UTF-8. The text shows replacement characters and saves only after an edit.</summary>
    NotUtf8,

    /// <summary>The file is larger than <see cref="NoteFile.MaxBytes"/>. Nothing was read.</summary>
    TooLarge,
}

/// <summary>A note's text as read from its file.</summary>
public sealed record NoteContent(string Text, NoteContentIssue Issue, string Warning);

/// <summary>
/// Creates, reads, saves and renames note files. Nothing here overwrites or deletes a file other than the note it was
/// given, and the only file it creates besides notes is the note's own temporary file while saving.
/// </summary>
public static class NoteFile
{
    /// <summary>The largest file opened for editing. Larger files open read-only.</summary>
    public const long MaxBytes = 1024 * 1024;

    private const int MaxNumber = 9999;

    // Windows error codes carried in an IOException's HResult.
    private const int ErrorFileNotFound = 2;
    private const int ErrorPathNotFound = 3;
    private const int ErrorAccessDenied = 5;
    private const int ErrorWriteProtect = 19;
    private const int ErrorSharingViolation = 32;
    private const int ErrorLockViolation = 33;
    private const int ErrorHandleDiskFull = 39;
    private const int ErrorFileExists = 80;
    private const int ErrorDiskFull = 112;
    private const int ErrorAlreadyExists = 183;
    private const int ErrorFilenameExcedRange = 206;

    private static readonly UTF8Encoding Utf8 = new(encoderShouldEmitUTF8Identifier: false);
    private static readonly UTF8Encoding StrictUtf8 = new(encoderShouldEmitUTF8Identifier: false, throwOnInvalidBytes: true);

    private static ReadOnlySpan<byte> ByteOrderMark => [0xEF, 0xBB, 0xBF];

    /// <summary>The temporary file a save writes before it replaces the note: "~", the note's name, then ".tmp".</summary>
    public static string TempPathFor(string notePath)
    {
        ArgumentNullException.ThrowIfNull(notePath);
        string folder = Path.GetDirectoryName(notePath) ?? string.Empty;
        return Path.Join(folder, NoteName.TempStart + Path.GetFileName(notePath) + NoteName.TempEnd);
    }

    /// <summary>The bytes a note's text is saved as: UTF-8 with no byte order mark, every line ending as CRLF.</summary>
    public static byte[] Encode(string text)
    {
        ArgumentNullException.ThrowIfNull(text);
        var builder = new StringBuilder(text.Length + 16);
        for (int i = 0; i < text.Length; i++)
        {
            char c = text[i];
            if (c == '\r')
            {
                builder.Append("\r\n");
                if (i + 1 < text.Length && text[i + 1] == '\n')
                {
                    i++;
                }
            }
            else if (c == '\n')
            {
                builder.Append("\r\n");
            }
            else
            {
                builder.Append(c);
            }
        }

        return Utf8.GetBytes(builder.ToString());
    }

    /// <summary>
    /// Creates an empty note for a title in a folder and returns its path. A taken name gets " (2)", " (3)" and so
    /// on. An existing file is never opened for writing.
    /// </summary>
    public static NoteResult<string> Create(string folder, string title, string prefix)
    {
        ArgumentNullException.ThrowIfNull(folder);
        if (!Directory.Exists(folder))
        {
            return NoteResult.Fail<string>(NoteError.FolderNotFound, Strings.FolderNotFound);
        }

        for (int number = 1; number <= MaxNumber; number++)
        {
            string? name = NoteName.FileNameFor(folder, title, prefix, number);
            if (name is null)
            {
                return NoteResult.Fail<string>(NoteError.PathTooLong, Strings.PathTooLong);
            }

            string path = Path.Join(folder, name);
            if (File.Exists(path) || Directory.Exists(path))
            {
                continue;
            }

            try
            {
                using var stream = new FileStream(path, FileMode.CreateNew, FileAccess.Write, FileShare.ReadWrite | FileShare.Delete);
                return NoteResult.Ok(path);
            }
            catch (IOException ex) when (ErrorCode(ex) is ErrorFileExists or ErrorAlreadyExists)
            {
                // Another program took the name a moment ago. Try the next number.
            }
            catch (Exception ex) when (IsFileSystemError(ex))
            {
                return Describe(ex, path).As<string>();
            }
        }

        return NoteResult.Fail<string>(NoteError.TooManyCopies, Strings.TooManyCopies);
    }

    /// <summary>
    /// Reads a note. The file is opened, read and closed at once, and other programs may read, write or delete it
    /// meanwhile. A leftover temporary file from an interrupted save of this note is removed.
    /// </summary>
    public static NoteResult<NoteContent> Read(string path)
    {
        ArgumentNullException.ThrowIfNull(path);
        if (!File.Exists(path))
        {
            return NoteResult.Fail<NoteContent>(NoteError.NoteNotFound, Strings.NoteNotFound);
        }

        RemoveLeftoverTemp(path);
        try
        {
            byte[] bytes;
            using (var stream = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete))
            {
                if (stream.Length > MaxBytes)
                {
                    return NoteResult.Ok(new NoteContent(string.Empty, NoteContentIssue.TooLarge, Strings.TooLarge));
                }

                bytes = new byte[stream.Length];
                stream.ReadExactly(bytes);
            }

            int start = bytes.AsSpan().StartsWith(ByteOrderMark) ? ByteOrderMark.Length : 0;
            try
            {
                return NoteResult.Ok(new NoteContent(StrictUtf8.GetString(bytes, start, bytes.Length - start), NoteContentIssue.None, string.Empty));
            }
            catch (DecoderFallbackException)
            {
                string text = Utf8.GetString(bytes, start, bytes.Length - start);
                return NoteResult.Ok(new NoteContent(text, NoteContentIssue.NotUtf8, Strings.NotUtf8));
            }
        }
        catch (Exception ex) when (IsFileSystemError(ex))
        {
            return Describe(ex, path).As<NoteContent>();
        }
    }

    /// <summary>
    /// Saves a note's text. An existing note is replaced in one step by a temporary file written beside it, so an
    /// interruption leaves either the old text or the new, never a mix. A note that no longer exists is written anew.
    /// On failure the note on disk is as it was and the reason says why.
    /// </summary>
    public static NoteResult Save(string path, string text) => Save(path, text, wrapWriter: null);

    /// <summary>The save, with a hook that wraps the stream writing the new text. Tests use it to stop a save partway.</summary>
    internal static NoteResult Save(string path, string text, Func<Stream, Stream>? wrapWriter)
    {
        ArgumentNullException.ThrowIfNull(path);
        byte[] bytes = Encode(text);

        if (!File.Exists(path))
        {
            NoteResult created = WriteNew(path, bytes, wrapWriter);
            if (created.Error != NoteError.NameTaken)
            {
                return created;
            }
        }

        FileAttributes noteAttributes;
        try
        {
            noteAttributes = File.GetAttributes(path);
        }
        catch (Exception ex) when (IsFileSystemError(ex))
        {
            return Describe(ex, path);
        }

        if (noteAttributes.HasFlag(FileAttributes.ReadOnly))
        {
            return NoteResult.Fail(NoteError.NoteReadOnly, Strings.NoteReadOnly);
        }

        string temp = TempPathFor(path);
        if (File.Exists(temp) || Directory.Exists(temp))
        {
            if (!IsOwnTemp(temp))
            {
                return NoteResult.Fail(NoteError.InTheWay, Strings.InTheWay(Path.GetFileName(temp)));
            }

            try
            {
                File.Delete(temp);
            }
            catch (Exception ex) when (IsFileSystemError(ex))
            {
                return Describe(ex, temp);
            }
        }

        bool tempWritten = false;
        try
        {
            using (var stream = new FileStream(temp, FileMode.CreateNew, FileAccess.Write, FileShare.None))
            {
                File.SetAttributes(stream.SafeFileHandle, FileAttributes.Hidden);
                Stream writer = wrapWriter?.Invoke(stream) ?? stream;
                writer.Write(bytes);
                writer.Flush();
                stream.Flush(flushToDisk: true);
            }

            tempWritten = true;
            File.Replace(temp, path, destinationBackupFileName: null, ignoreMetadataErrors: true);
            Unhide(path, noteAttributes);
            return NoteResult.Success;
        }
        catch (Exception ex) when (IsFileSystemError(ex))
        {
            return RecoverAfterFailedReplace(path, temp, tempWritten) ? NoteResult.Success : Describe(ex, path);
        }
    }

    /// <summary>
    /// Renames a note for a new title in the same folder, keeping the prefix and the extension, and returns the new
    /// path. Never replaces another file. A change of upper and lower case only is allowed. A name that comes out the
    /// same as the current one changes nothing.
    /// </summary>
    public static NoteResult<string> Rename(string path, string title, string prefix, NameConflict conflict = NameConflict.Refuse)
    {
        ArgumentNullException.ThrowIfNull(path);
        if (!File.Exists(path))
        {
            return NoteResult.Fail<string>(NoteError.NoteNotFound, Strings.NoteNotFound);
        }

        string folder = Path.GetDirectoryName(path) ?? string.Empty;
        string current = Path.GetFileName(path);
        for (int number = 1; number <= MaxNumber; number++)
        {
            string? name = NoteName.FileNameFor(folder, title, prefix, number);
            if (name is null)
            {
                return NoteResult.Fail<string>(NoteError.PathTooLong, Strings.PathTooLong);
            }

            if (name.Equals(current, StringComparison.Ordinal))
            {
                return NoteResult.Ok(path);
            }

            string target = Path.Join(folder, name);
            try
            {
                File.Move(path, target, overwrite: false);
                return NoteResult.Ok(target);
            }
            catch (IOException ex) when (ErrorCode(ex) is ErrorFileExists or ErrorAlreadyExists)
            {
                if (conflict == NameConflict.Refuse)
                {
                    return NoteResult.Fail<string>(NoteError.NameTaken, Strings.NameTaken(NoteName.DisplayName(name)));
                }
            }
            catch (Exception ex) when (IsFileSystemError(ex))
            {
                return Describe(ex, path).As<string>();
            }
        }

        return NoteResult.Fail<string>(NoteError.TooManyCopies, Strings.TooManyCopies);
    }

    /// <summary>
    /// Adds the prefix to a note whose name lacks it, as after a rename in File Explorer, which selects and replaces
    /// the whole name. A taken name gets " (2)" and so on. A name that already has the prefix is left alone.
    /// </summary>
    public static NoteResult<string> AddPrefix(string path, string prefix)
    {
        ArgumentNullException.ThrowIfNull(path);
        string name = NoteName.DisplayName(path);
        return prefix.Length == 0 || NoteName.HasPrefix(name, prefix)
            ? NoteResult.Ok(path)
            : Rename(path, name, prefix, NameConflict.Number);
    }

    private static NoteResult WriteNew(string path, byte[] bytes, Func<Stream, Stream>? wrapWriter)
    {
        try
        {
            using var stream = new FileStream(path, FileMode.CreateNew, FileAccess.Write, FileShare.None);
            Stream writer = wrapWriter?.Invoke(stream) ?? stream;
            writer.Write(bytes);
            writer.Flush();
            stream.Flush(flushToDisk: true);
            return NoteResult.Success;
        }
        catch (IOException ex) when (ErrorCode(ex) is ErrorFileExists or ErrorAlreadyExists)
        {
            return NoteResult.Fail(NoteError.NameTaken, Strings.NameTaken(NoteName.DisplayName(path)));
        }
        catch (Exception ex) when (IsFileSystemError(ex))
        {
            return Describe(ex, path);
        }
    }

    /// <summary>Cleans up after a failed save. True when the new text still reached the note's name.</summary>
    private static bool RecoverAfterFailedReplace(string path, string temp, bool tempWritten)
    {
        try
        {
            // If the replace removed the note but could not rename the new text into place, or the note was deleted
            // just before the replace, the temporary file holds the only copy. Put it where the note was.
            if (tempWritten && !File.Exists(path) && File.Exists(temp))
            {
                File.Move(temp, path);
                Unhide(path, FileAttributes.Normal);
                return true;
            }

            if (File.Exists(temp))
            {
                File.Delete(temp);
            }
        }
        catch (Exception ex) when (IsFileSystemError(ex))
        {
            // The original failure is what the caller reports. A temporary file left here is removed on the next read.
        }

        return false;
    }

    private static void RemoveLeftoverTemp(string path)
    {
        string temp = TempPathFor(path);
        try
        {
            if (File.Exists(temp) && IsOwnTemp(temp))
            {
                File.Delete(temp);
            }
        }
        catch (Exception ex) when (IsFileSystemError(ex))
        {
            // Still in use or not removable. The next save replaces it.
        }
    }

    // A file at the temporary path counts as ours only while it is hidden, as a save leaves it. Anything else at that
    // path belongs to someone and is never touched.
    private static bool IsOwnTemp(string temp) =>
        File.Exists(temp) && File.GetAttributes(temp).HasFlag(FileAttributes.Hidden);

    private static void Unhide(string path, FileAttributes original)
    {
        FileAttributes now = File.GetAttributes(path);
        if (now.HasFlag(FileAttributes.Hidden) && !original.HasFlag(FileAttributes.Hidden))
        {
            File.SetAttributes(path, now & ~FileAttributes.Hidden);
        }
    }

    private static bool IsFileSystemError(Exception ex) =>
        ex is IOException or UnauthorizedAccessException or NotSupportedException or ArgumentException;

    private static int ErrorCode(Exception ex) => ex.HResult & 0xFFFF;

    private static NoteResult Describe(Exception ex, string path)
    {
        switch (ex)
        {
            case PathTooLongException:
                return NoteResult.Fail(NoteError.PathTooLong, Strings.PathTooLong);
            case DirectoryNotFoundException:
                return NoteResult.Fail(NoteError.FolderNotFound, Strings.FolderNotFound);
            case FileNotFoundException:
                return NoteResult.Fail(NoteError.NoteNotFound, Strings.NoteNotFound);
            case UnauthorizedAccessException:
                return File.Exists(path) && File.GetAttributes(path).HasFlag(FileAttributes.ReadOnly)
                    ? NoteResult.Fail(NoteError.NoteReadOnly, Strings.NoteReadOnly)
                    : NoteResult.Fail(NoteError.AccessDenied, Strings.AccessDenied);
        }

        return ErrorCode(ex) switch
        {
            ErrorFileNotFound => NoteResult.Fail(NoteError.NoteNotFound, Strings.NoteNotFound),
            ErrorPathNotFound => NoteResult.Fail(NoteError.FolderNotFound, Strings.FolderNotFound),
            ErrorAccessDenied or ErrorWriteProtect => NoteResult.Fail(NoteError.AccessDenied, Strings.AccessDenied),
            ErrorSharingViolation or ErrorLockViolation => NoteResult.Fail(NoteError.InUse, Strings.InUse),
            ErrorHandleDiskFull or ErrorDiskFull => NoteResult.Fail(NoteError.DiskFull, Strings.DiskFull),
            ErrorFileExists or ErrorAlreadyExists => NoteResult.Fail(NoteError.NameTaken, Strings.NameTaken(NoteName.DisplayName(path))),
            ErrorFilenameExcedRange => NoteResult.Fail(NoteError.PathTooLong, Strings.PathTooLong),
            _ => NoteResult.Fail(NoteError.Unexpected, Strings.Unexpected(ex.Message)),
        };
    }
}
