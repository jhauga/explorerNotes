namespace ExplorerNote.Core;

/// <summary>Why a note operation failed.</summary>
public enum NoteError
{
    None,
    FolderNotFound,
    NoteNotFound,
    NameTaken,
    AccessDenied,
    NoteReadOnly,
    InUse,
    DiskFull,
    PathTooLong,
    InTheWay,
    TooManyCopies,
    Unexpected,
}

/// <summary>The outcome of a note operation: success, or a failure with a reason a person can read.</summary>
public readonly record struct NoteResult(NoteError Error, string Reason)
{
    public static NoteResult Success { get; } = new(NoteError.None, string.Empty);

    public bool Succeeded => Error == NoteError.None;

    public static NoteResult Fail(NoteError error, string reason) => new(error, reason);

    public static NoteResult<T> Ok<T>(T value) => new(value, NoteError.None, string.Empty);

    public static NoteResult<T> Fail<T>(NoteError error, string reason) => new(default, error, reason);

    /// <summary>The same failure, as the result of an operation that would have produced a value.</summary>
    public NoteResult<T> As<T>() => new(default, Error, Reason);
}

/// <summary>The outcome of a note operation that produces a value on success.</summary>
public readonly record struct NoteResult<T>(T? Value, NoteError Error, string Reason)
{
    public bool Succeeded => Error == NoteError.None;
}
