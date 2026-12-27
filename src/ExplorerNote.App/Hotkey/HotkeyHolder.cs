namespace ExplorerNote.App;

/// <summary>What to do with the hotkey after a look at the window in front.</summary>
internal enum HotkeyStep
{
    /// <summary>Leave things as they are.</summary>
    None,

    /// <summary>Register the hotkey: File Explorer is in front and the keys are not held.</summary>
    Register,

    /// <summary>Release the hotkey: something else is in front and the keys are held.</summary>
    Release,
}

/// <summary>
/// Decides whether the note hotkey should be held, from the window really in front at each look, never from which
/// window an event named. It keeps only what it must between looks: whether the keys are held, and when an attempt
/// last failed because another program holds the combination. It calls nothing in Windows, so its rules are tested on
/// their own; ExplorerHotkey reads the window in front and does what it says.
/// </summary>
internal sealed class HotkeyHolder
{
    /// <summary>How long a combination another program holds is left alone before it is tried again in the same window.</summary>
    public static readonly TimeSpan RetryWhenTaken = TimeSpan.FromSeconds(5);

    private nint _failedWindow;
    private DateTime _failedAt;
    private bool _takenTold;

    /// <summary>Whether the keys are held now.</summary>
    public bool Held { get; private set; }

    /// <summary>Whether the last attempt to hold the keys failed because another program holds the combination.</summary>
    public bool Taken { get; private set; }

    /// <summary>
    /// Whether a window counts as File Explorer for the hotkey: a folder window or the desktop, of explorer.exe. A
    /// dialog File Explorer owns does not count, so the keys reach it.
    /// </summary>
    public static bool IsExplorer(string windowClass, string processName) =>
        windowClass is "CabinetWClass" or "Progman" or "WorkerW"
        && processName.Equals("explorer", StringComparison.OrdinalIgnoreCase);

    /// <summary>
    /// The step to take, given the window in front now (0 when Windows names none, as it does while a window is losing
    /// activation) and whether it counts as File Explorer.
    /// </summary>
    public HotkeyStep Decide(nint front, bool explorer, DateTime now)
    {
        if (front == 0)
        {
            return HotkeyStep.None;
        }

        if (!explorer)
        {
            return Held ? HotkeyStep.Release : HotkeyStep.None;
        }

        if (Held)
        {
            return HotkeyStep.None;
        }

        // A combination another program holds is tried again in another window at once, in the same one after a while,
        // not at every look.
        if (Taken && front == _failedWindow && now - _failedAt < RetryWhenTaken)
        {
            return HotkeyStep.None;
        }

        return HotkeyStep.Register;
    }

    /// <summary>
    /// Records the result of an attempt to hold the keys. Returns true when the owner should be told the combination
    /// is taken: the first time it is found taken since the combination was set.
    /// </summary>
    public bool Registered(bool succeeded, nint front, DateTime now)
    {
        Held = succeeded;
        Taken = !succeeded;
        if (succeeded)
        {
            _failedWindow = 0;
            return false;
        }

        _failedWindow = front;
        _failedAt = now;
        if (_takenTold)
        {
            return false;
        }

        _takenTold = true;
        return true;
    }

    /// <summary>Records that the keys were let go.</summary>
    public void Released() => Held = false;

    /// <summary>A new key combination: nothing is held, and if it is taken, the owner is told again.</summary>
    public void Reset()
    {
        Held = false;
        Taken = false;
        _takenTold = false;
        _failedWindow = 0;
    }
}
