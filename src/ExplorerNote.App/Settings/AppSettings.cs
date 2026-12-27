using System.Text.Json;
using System.Text.Json.Serialization;
using ExplorerNote.Core;
using Microsoft.UI.Dispatching;

namespace ExplorerNote.App;

/// <summary>The app's settings, as kept in settings.json.</summary>
internal sealed record AppSettings
{
    public const string DefaultHotkey = "Ctrl+Shift+Alt+N";

    /// <summary>Added to the start of every new note's name so notes sort near the top of a folder.</summary>
    public string Prefix { get; init; } = NoteName.DefaultPrefix;

    /// <summary>The key combination that creates a note while File Explorer is the active window.</summary>
    public string Hotkey { get; init; } = DefaultHotkey;

    /// <summary>Whether the app starts when Windows does, so the hotkey works from the start. Used by --install.</summary>
    public bool StartWithWindows { get; init; } = true;

    /// <summary>
    /// Whether the log also records each step: changes of the active window, commands, each step of making a note, and
    /// clicks outside a note. Errors, start and stop, and what each hotkey press did are logged either way.
    /// </summary>
    public bool DetailedLog { get; init; }
}

/// <summary>Where the settings come from. PowerToys replaces this with its own settings storage.</summary>
internal interface ISettingsStore : IDisposable
{
    AppSettings Current { get; }

    string FilePath { get; }

    /// <summary>Why the file could not be used as written, or empty when it could.</summary>
    string Problem { get; }

    /// <summary>Raised on the UI thread after the file changed and was read again.</summary>
    event EventHandler? Changed;
}

/// <summary>
/// Settings in a JSON file per user, %LOCALAPPDATA%\ExplorerNote\settings.json, the way PowerToys keeps module
/// settings. Created with the defaults the first time. Edited by hand; read again whenever it changes.
/// </summary>
internal sealed class JsonSettingsStore : ISettingsStore
{
    private static readonly JsonSerializerOptions Options = new()
    {
        PropertyNamingPolicy = JsonNamingPolicy.CamelCase,
        WriteIndented = true,
        ReadCommentHandling = JsonCommentHandling.Skip,
        AllowTrailingCommas = true,
        DefaultIgnoreCondition = JsonIgnoreCondition.Never,

        // The file is read and edited by people, so "+" stays "+" rather than becoming "\u002B". It is never put in a
        // web page, which is what the default escaping guards against.
        Encoder = System.Text.Encodings.Web.JavaScriptEncoder.UnsafeRelaxedJsonEscaping,
    };

    private readonly DispatcherQueue _queue;
    private readonly DispatcherQueueTimer _reload;
    private readonly FileSystemWatcher _watcher;

    public JsonSettingsStore(DispatcherQueue queue)
    {
        _queue = queue;
        string folder = Folder;
        Directory.CreateDirectory(folder);
        FilePath = Path.Combine(folder, "settings.json");
        if (!File.Exists(FilePath))
        {
            File.WriteAllText(FilePath, JsonSerializer.Serialize(new AppSettings(), Options));
        }

        Read();
        _reload = queue.CreateTimer();
        _reload.Interval = TimeSpan.FromMilliseconds(300);
        _reload.IsRepeating = false;
        _reload.Tick += Guard.Tick("the settings reload", () =>
        {
            Read();
            Changed?.Invoke(this, EventArgs.Empty);
        });
        _watcher = new FileSystemWatcher(folder, "settings.json")
        {
            NotifyFilter = NotifyFilters.LastWrite | NotifyFilters.FileName | NotifyFilters.Size,
            EnableRaisingEvents = true,
        };
        _watcher.Changed += (_, _) => Guard.Enqueue(_queue, "the settings watcher", Restart);
        _watcher.Created += (_, _) => Guard.Enqueue(_queue, "the settings watcher", Restart);
        _watcher.Renamed += (_, _) => Guard.Enqueue(_queue, "the settings watcher", Restart);
    }

    public event EventHandler? Changed;

    private static string Folder { get; } =
        Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "ExplorerNote");

    public AppSettings Current { get; private set; } = new();

    public string FilePath { get; }

    public string Problem { get; private set; } = string.Empty;

    /// <summary>The settings as the file has them now, or the defaults when there is no usable file. Creates nothing.</summary>
    public static AppSettings ReadOnce()
    {
        try
        {
            return JsonSerializer.Deserialize<AppSettings>(File.ReadAllText(Path.Combine(Folder, "settings.json")), Options) ?? new AppSettings();
        }
        catch (Exception ex) when (ex is IOException or UnauthorizedAccessException or JsonException)
        {
            return new AppSettings();
        }
    }

    /// <summary>Deletes the settings file, then its folder if nothing else is in it.</summary>
    public static void Delete()
    {
        File.Delete(Path.Combine(Folder, "settings.json"));
        if (Directory.Exists(Folder) && !Directory.EnumerateFileSystemEntries(Folder).Any())
        {
            Directory.Delete(Folder);
        }
    }

    public void Dispose()
    {
        _watcher.Dispose();
        _reload.Stop();
    }

    private void Restart()
    {
        _reload.Stop();
        _reload.Start();
    }

    private void Read()
    {
        try
        {
            AppSettings read = JsonSerializer.Deserialize<AppSettings>(File.ReadAllText(FilePath), Options) ?? new AppSettings();
            var problems = new List<string>();
            if (read.Prefix is null || !NoteName.IsValidPrefix(read.Prefix))
            {
                problems.Add(AppStrings.SettingPrefixInvalid);
                read = read with { Prefix = NoteName.DefaultPrefix };
            }

            if (read.Hotkey is null || !HotkeyGesture.TryParse(read.Hotkey, out _))
            {
                problems.Add(AppStrings.SettingHotkeyInvalid);
                read = read with { Hotkey = AppSettings.DefaultHotkey };
            }

            Current = read;
            Problem = string.Join(" ", problems);
        }
        catch (Exception ex) when (ex is IOException or UnauthorizedAccessException or JsonException)
        {
            Current = new AppSettings();
            Problem = AppStrings.SettingsUnreadable(ex.Message);
        }
    }
}
