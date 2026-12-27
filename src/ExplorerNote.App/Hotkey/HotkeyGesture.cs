namespace ExplorerNote.App;

/// <summary>A key combination such as Ctrl+Shift+Alt+N, as Windows' RegisterHotKey takes it.</summary>
internal readonly record struct HotkeyGesture(uint Modifiers, uint Key, string Text)
{
    public const uint ModAlt = 0x0001;
    public const uint ModControl = 0x0002;
    public const uint ModShift = 0x0004;
    public const uint ModWin = 0x0008;
    public const uint ModNoRepeat = 0x4000;

    /// <summary>
    /// Reads "Ctrl+Shift+Alt+N" and the like: any of Ctrl, Shift, Alt and Win, joined by "+", then one letter, digit or
    /// function key F1 to F24. At least one of Ctrl, Alt or Win is needed, so the key is never taken from plain typing.
    /// </summary>
    public static bool TryParse(string text, out HotkeyGesture gesture)
    {
        gesture = default;
        string[] parts = text.Split('+', StringSplitOptions.TrimEntries | StringSplitOptions.RemoveEmptyEntries);
        if (parts.Length < 2)
        {
            return false;
        }

        uint modifiers = 0;
        foreach (string part in parts[..^1])
        {
            uint modifier = part.ToUpperInvariant() switch
            {
                "CTRL" or "CONTROL" => ModControl,
                "SHIFT" => ModShift,
                "ALT" => ModAlt,
                "WIN" or "WINDOWS" => ModWin,
                _ => 0,
            };
            if (modifier == 0 || (modifiers & modifier) != 0)
            {
                return false;
            }

            modifiers |= modifier;
        }

        if ((modifiers & (ModControl | ModAlt | ModWin)) == 0)
        {
            return false;
        }

        string key = parts[^1].ToUpperInvariant();
        uint virtualKey;
        if (key.Length == 1 && (char.IsAsciiLetterUpper(key[0]) || char.IsAsciiDigit(key[0])))
        {
            virtualKey = key[0];
        }
        else if (key.Length is 2 or 3 && key[0] == 'F' && int.TryParse(key[1..], out int number) && number is >= 1 and <= 24)
        {
            virtualKey = (uint)(0x70 + number - 1);
        }
        else
        {
            return false;
        }

        gesture = new HotkeyGesture(modifiers, virtualKey, text.Trim());
        return true;
    }
}
