using System.Numerics;
using ExplorerNote.Core;
using Microsoft.UI;
using Microsoft.UI.Composition;
using Microsoft.UI.Dispatching;
using Microsoft.UI.Windowing;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Hosting;
using Microsoft.UI.Xaml.Input;
using Microsoft.UI.Xaml.Media;
using Windows.ApplicationModel.DataTransfer;
using Windows.Graphics;
using VirtualKey = Windows.System.VirtualKey;
using Windows.UI;
using Windows.UI.ViewManagement;
using WinUIEx;
using WinUIEx.Messaging;

namespace ExplorerNote.App;

/// <summary>
/// The sticky note window: the paper, its title in bold with a colon after it, an empty line, then the note's text.
/// Saves a second after typing stops and when it closes. Closes on Esc and on a click anywhere outside it. A failed
/// save or rename keeps it open with the reason shown. It cannot be maximized.
/// </summary>
[System.Diagnostics.CodeAnalysis.SuppressMessage(
    "Design",
    "CA1001:Types that own disposable fields should be disposable",
    Justification = "A window's life ends when it closes, and closing releases the hook and the message monitor.")]
public sealed partial class NoteWindow : WindowEx
{
    private const double MarginDip = 40;
    private const double PaperDip = 280;
    private const double MinPaperWidthDip = 200;
    private const double MinPaperHeightDip = 160;
    private const double MaxPaperDip = 600;

    private static readonly TimeSpan AutosaveDelay = TimeSpan.FromSeconds(1);
    private static readonly Color LightPaper = Color.FromArgb(255, 0xFF, 0xF5, 0xB8);
    private static readonly Color DarkPaper = Color.FromArgb(255, 0xD9, 0xC8, 0x6A);

    private readonly nint _hwnd;
    private readonly string _prefix;
    private readonly DispatcherQueueTimer _autosave;
    private readonly WindowMessageMonitor _messages;
    private readonly ClickOutsideWatcher _clickOutside;
    private readonly UISettings _uiSettings = new();
    private readonly SpriteVisual _shadowSprite;
    private readonly DropShadow _shadow;
    private readonly NoteMotion _motion;

    private string _path;
    private string _savedTitle = string.Empty;
    private string _savedText = string.Empty;
    private NoteContentIssue _issue;
    private bool _readOnly;
    private string _warning = string.Empty;
    private string _notice = string.Empty;
    private string _failure = string.Empty;
    private string _diskText = string.Empty;
    private bool _closing;
    private FileSystemWatcher? _watcher;
    private DispatcherQueueTimer? _outsideCheck;
    private string? _renamedTo;

    private double _scale = 1;
    private double _paperWidth = PaperDip;
    private double _paperHeight = PaperDip;
    private SizeInt32 _allowedSize;

    private bool _dragging;
    private bool _resizing;
    private NativeMethods.Point _pressCursor;
    private PointInt32 _pressWindow;
    private double _pressPaperWidth;
    private double _pressPaperHeight;

    public NoteWindow(string path, string prefix)
    {
        InitializeComponent();
        _path = Path.GetFullPath(path);
        _prefix = prefix;
        _hwnd = WinRT.Interop.WindowNative.GetWindowHandle(this);

        ApplyChrome();

        // The sticky note on the taskbar and in Alt+Tab. Without it the window answered no icon at all (PLAN.md section
        // 11, experiment F).
        AppWindow.SetIcon(Path.Combine(AppContext.BaseDirectory, "note.ico"));
        _messages = new WindowMessageMonitor(this);
        // Window messages come from Windows through the window's subclass procedure, where an error would end the app.
        _messages.WindowMessageReceived += (sender, e) => Guard.Run("a note window message", () => OnWindowMessage(sender, e));
        AppWindow.Changed += OnAppWindowChanged;
        AppWindow.Closing += OnClosing;
        Closed += (_, _) => _messages.Dispose();

        _autosave = DispatcherQueue.CreateTimer();
        _autosave.Interval = AutosaveDelay;
        _autosave.IsRepeating = false;
        _autosave.Tick += Guard.Tick("autosave", () => SaveBody());

        _clickOutside = new ClickOutsideWatcher(DispatcherQueue);
        _clickOutside.ClickedOutside += (_, _) =>
        {
            AppLog.Write(LogLevel.Detail, "close: click outside");
            TryClose();
        };

        _clickOutside.Start();
#if DEBUG
        // The check scripts set this, so that someone using the computer while they run does not close their notes.
        if (Environment.GetEnvironmentVariable("EXPLORERNOTE_CHECKS") == "1")
        {
            _clickOutside.Dispose();
        }
#endif

        Compositor compositor = ElementCompositionPreview.GetElementVisual(ShadowHost).Compositor;
        _shadow = compositor.CreateDropShadow();
        _shadow.Color = Colors.Black;
        _shadowSprite = compositor.CreateSpriteVisual();
        _shadowSprite.Offset = new Vector3(2, 2, 0);
        _shadowSprite.Shadow = _shadow;
        ElementCompositionPreview.SetElementChildVisual(ShadowHost, _shadowSprite);
        _motion = new NoteMotion(PaperHost, _shadow);

        Root.AddHandler(UIElement.KeyDownEvent, new KeyEventHandler(OnRootKeyDown), handledEventsToo: true);
        Root.ActualThemeChanged += (_, _) => ApplyLook();
        _uiSettings.ColorValuesChanged += OnColorValuesChanged;
        _uiSettings.AnimationsEnabledChanged += OnAnimationsEnabledChanged;
        TitleBox.PreviewKeyDown += OnTitlePreviewKeyDown;
        TitleBox.LostFocus += (_, _) =>
        {
            if (!_closing)
            {
                CommitTitle();
            }
        };
        TitleBox.Paste += OnTitlePaste;
        TitleBox.TextChanged += (_, _) => Guard.Enqueue(DispatcherQueue, DispatcherQueuePriority.Low, "the title's colon", PlaceColon);
        TitleBox.SizeChanged += (_, _) => PlaceColon();
        BodyBox.PreviewKeyDown += OnBodyPreviewKeyDown;
        BodyBox.TextChanged += OnBodyTextChanged;
        Paper.PointerPressed += OnPaperPointerPressed;
        Paper.PointerMoved += OnPaperPointerMoved;
        Paper.PointerReleased += (_, e) =>
        {
            Paper.ReleasePointerCapture(e.Pointer);
            EndDrag();
        };
        Paper.PointerCaptureLost += (_, _) => EndDrag();
        Grip.PointerPressed += OnGripPointerPressed;
        Grip.PointerMoved += OnGripPointerMoved;
        Grip.PointerReleased += (_, e) =>
        {
            Grip.ReleasePointerCapture(e.Pointer);
            _resizing = false;
        };
        Grip.PointerCaptureLost += (_, _) => _resizing = false;

        Load();
        WatchFolder();
    }

    /// <summary>The note's file, which changes when the note is renamed here or elsewhere.</summary>
    internal string CurrentPath => _path;

    /// <summary>The note window's handle, for the copy of the app that may bring it to the front.</summary>
    internal nint Handle => _hwnd;

    /// <summary>Brings the note's window to the front.</summary>
    internal void BringForward() => ShowInFront("brought forward");

    // Shows the window in front of the others. Windows lets this copy take the foreground only in some cases (PLAN.md
    // section 5.8). When it does not, the note still goes on top of the other windows, without focus, and never stays
    // behind them; the copy the owner just started, which may take the foreground, then brings it there.
    private void ShowInFront(string why)
    {
        Activate();
        bool taken = NativeMethods.SetForegroundWindow(_hwnd);
        bool front = NativeMethods.GetForegroundWindow() == _hwnd;
        if (!front)
        {
            // Raised to the top of the ordinary windows and lowered back among them at once, so it does not stay on top.
            _ = NativeMethods.SetWindowPos(_hwnd, NativeMethods.HwndTopmost, 0, 0, 0, 0, NativeMethods.SwpNoMove | NativeMethods.SwpNoSize | NativeMethods.SwpNoActivate);
            _ = NativeMethods.SetWindowPos(_hwnd, NativeMethods.HwndNoTopmost, 0, 0, 0, 0, NativeMethods.SwpNoMove | NativeMethods.SwpNoSize | NativeMethods.SwpNoActivate);
        }

        AppLog.Write(LogLevel.Detail, $"note {why}: Windows let it take the front: {taken}; in front: {front}{(front ? string.Empty : "; put on top without focus")}");
    }

    /// <summary>Saves and closes. False, with the note left open and the reason shown, when the text cannot be saved.</summary>
    internal bool CloseIfSaved()
    {
        if (_closing)
        {
            return true;
        }

        if (!SaveAll())
        {
            return false;
        }

        CloseNow();
        return true;
    }

    /// <summary>Shows the note centered on the mouse pointer, fully on that monitor, with the cursor in its text.</summary>
    public void Open()
    {
        _ = NativeMethods.GetCursorPos(out NativeMethods.Point cursor);
        nint monitor = NativeMethods.MonitorFromPoint(cursor, 2);
        _scale = NativeMethods.GetDpiForMonitor(monitor, 0, out uint dpi, out _) == 0 ? dpi / 96.0 : 1;

        double textScale = _uiSettings.TextScaleFactor;
        _paperWidth = Math.Clamp(PaperDip * textScale, PaperDip, MaxPaperDip);
        _paperHeight = _paperWidth;
        SetPaperSize(_paperWidth, _paperHeight);

        RectInt32 work = DisplayArea.GetFromPoint(new PointInt32(cursor.X, cursor.Y), DisplayAreaFallback.Nearest).WorkArea;
        int margin = Px(MarginDip);
        int paperWidth = Px(_paperWidth);
        int paperHeight = Px(_paperHeight);
        int left = Math.Clamp(cursor.X - (paperWidth / 2), work.X, Math.Max(work.X, work.X + work.Width - paperWidth));
        int top = Math.Clamp(cursor.Y - (paperHeight / 2), work.Y, Math.Max(work.Y, work.Y + work.Height - paperHeight));
        AppWindow.Move(new PointInt32(left - margin, top - margin));

        ApplyLook();

        // Focus can only move once the content has loaded; before that, Windows gives it to the first field.
        Root.Loaded += (_, _) =>
        {
            BodyBox.Focus(FocusState.Programmatic);
            BodyBox.Select(BodyBox.Text.Length, 0);
        };
        ShowInFront("opened");
    }

    private void ApplyChrome()
    {
        ExtendsContentIntoTitleBar = true;
        AppWindow.TitleBar.PreferredHeightOption = TitleBarHeightOption.Collapsed;
        if (AppWindow.Presenter is OverlappedPresenter presenter)
        {
            presenter.IsMaximizable = false;
            presenter.IsMinimizable = false;
            presenter.IsResizable = false;
        }

        // The same recipe as PowerToys' TransparentWindow: no frame, no Windows 11 border or rounded corners, and a
        // see-through backdrop. Unlike PowerToys' overlays, a note stays in the taskbar and in Alt+Tab, so a note left
        // open behind other windows can be found again.
        HwndExtensions.ToggleWindowStyle(_hwnd, false, WindowStyle.TiledWindow);
        uint borderColor = NativeMethods.DwmwaColorNone;
        _ = NativeMethods.DwmSetWindowAttribute(_hwnd, NativeMethods.DwmwaBorderColor, ref borderColor, sizeof(uint));
        uint corners = NativeMethods.DwmwcpDoNotRound;
        _ = NativeMethods.DwmSetWindowAttribute(_hwnd, NativeMethods.DwmwaWindowCornerPreference, ref corners, sizeof(uint));
        SystemBackdrop = new TransparentTintBackdrop { TintColor = Colors.Transparent };
    }

    private void OnColorValuesChanged(UISettings sender, object args) => Guard.Enqueue(DispatcherQueue, "a color change", ApplyLook);

    private void OnAnimationsEnabledChanged(UISettings sender, UISettingsAnimationsEnabledChangedEventArgs args) =>
        Guard.Enqueue(DispatcherQueue, "an animations setting change", () =>
        {
            if (!_closing)
            {
                AppLog.Write(LogLevel.Detail, "animations setting changed");
                UpdateEffects();
            }
        });

    private void ApplyLook()
    {
        if (_closing)
        {
            return;
        }

        bool highContrast = NativeMethods.IsHighContrastOn();
        Color paper = highContrast
            ? _uiSettings.UIElementColor(UIElementType.Window)
            : Root.ActualTheme == ElementTheme.Dark ? DarkPaper : LightPaper;
        Paper.Background = new SolidColorBrush(paper);
        Paper.BorderThickness = new Thickness(highContrast ? 2 : 0);
        Paper.BorderBrush = new SolidColorBrush(_uiSettings.UIElementColor(UIElementType.WindowText));
        _shadowSprite.Brush = _shadowSprite.Compositor.CreateColorBrush(paper);
        _shadowSprite.IsVisible = !highContrast;
        PaperColor = paper;
        UpdateEffects();
    }

    // Lift, tilt and settle follow Windows' animation setting, Animation effects in Settings, and are off in high
    // contrast, where the note has no shadow to lift. Read when the note opens, each time it is picked up, and when
    // Windows reports a change.
    private void UpdateEffects()
    {
        bool animations = _uiSettings.AnimationsEnabled;
        bool highContrast = NativeMethods.IsHighContrastOn();
        AppLog.Write(LogLevel.Detail, $"effects: animations {animations} (system parameter {NativeMethods.AreAnimationsOn()}), high contrast {highContrast}");
        _motion.EffectsOn = animations && !highContrast;
    }

    private void Load()
    {
        _savedTitle = NoteName.TitleFromFileName(_path, _prefix);
        TitleBox.Text = _savedTitle;
        Title = _savedTitle;

        NoteResult<NoteContent> read = NoteFile.Read(_path);
        if (!read.Succeeded)
        {
            _readOnly = true;
            BodyBox.IsReadOnly = true;
            TitleBox.IsReadOnly = true;
            _warning = read.Reason;
        }
        else
        {
            NoteContent content = read.Value!;
            BodyBox.Text = content.Text;
            _issue = content.Issue;
            _warning = content.Warning;
            if (content.Issue == NoteContentIssue.TooLarge)
            {
                _readOnly = true;
                BodyBox.IsReadOnly = true;
                OpenInEditorButton.Visibility = Visibility.Visible;
            }
        }

        _savedText = BodyBox.Text;
        _diskText = read.Succeeded ? read.Value!.Text : string.Empty;
        ShowStatus();
    }

    private void OnBodyTextChanged(object sender, TextChangedEventArgs e)
    {
        _autosave.Stop();
        if (BodyBox.Text != _savedText)
        {
            _autosave.Start();
        }
    }

    /// <summary>Saves the note's text if it changed. False when the save failed; the reason is then shown.</summary>
    private bool SaveBody()
    {
        _autosave.Stop();
        string text = BodyBox.Text;
        if (_readOnly || text == _savedText)
        {
            return true;
        }

        NoteResult saved = NoteFile.Save(_path, text);
        if (!saved.Succeeded)
        {
            ShowFailure(AppStrings.CannotSave(saved.Reason));
            return false;
        }

        _savedText = text;
        _diskText = new System.Text.UTF8Encoding(false).GetString(NoteFile.Encode(text));
        _notice = string.Empty;
        if (_issue == NoteContentIssue.NotUtf8)
        {
            _issue = NoteContentIssue.None;
            _warning = string.Empty;
        }

        _failure = string.Empty;
        ShowStatus();
        return true;
    }

    /// <summary>Renames the note if its title was changed. False when the rename failed; the reason is then shown.</summary>
    private bool CommitTitle()
    {
        string typed = TitleBox.Text;
        if (_readOnly || typed == _savedTitle)
        {
            return true;
        }

        NoteResult<string> renamed = NoteFile.Rename(_path, typed, _prefix);
        if (!renamed.Succeeded)
        {
            ShowFailure(AppStrings.CannotRename(renamed.Reason));
            return false;
        }

        _path = renamed.Value!;
        _savedTitle = NoteName.TitleFromFileName(_path, _prefix);
        Title = _savedTitle;
        if (TitleBox.Text != _savedTitle)
        {
            TitleBox.Text = _savedTitle;
            TitleBox.Select(_savedTitle.Length, 0);
        }

        _failure = string.Empty;
        ShowStatus();
        return true;
    }

    /// <summary>Saves, renames if needed, and closes. Stays open with the reason shown if either fails.</summary>
    private void TryClose()
    {
        if (!_closing && SaveAll())
        {
            CloseNow();
        }
    }

    private bool SaveAll()
    {
        bool titleDone = CommitTitle();
        bool textDone = SaveBody();
        return titleDone && textDone;
    }

    private void CloseNow()
    {
        StopEverything();
        Close();
    }

    // From here on nothing queued earlier may touch the window, which is about to go.
    private void StopEverything()
    {
        _closing = true;
        _watcher?.Dispose();
        _outsideCheck?.Stop();
        CompositionTarget.Rendering -= OnDragFrame;
        _uiSettings.AnimationsEnabledChanged -= OnAnimationsEnabledChanged;
        _autosave.Stop();
        _clickOutside.Dispose();
        _uiSettings.ColorValuesChanged -= OnColorValuesChanged;
    }

    private void OnClosing(AppWindow sender, AppWindowClosingEventArgs args)
    {
        // A close from outside, such as Alt+F4 or the taskbar: the same rules as Esc, without closing a second time.
        if (_closing)
        {
            return;
        }

        AppLog.Write(LogLevel.Detail, "close: asked by Windows");

        if (SaveAll())
        {
            StopEverything();
        }
        else
        {
            args.Cancel = true;
        }
    }

    private void ShowFailure(string message)
    {
        _failure = message;
        ShowStatus();
    }

    private void ShowStatus()
    {
        string message = _failure.Length > 0 ? _failure : _notice.Length > 0 ? _notice : _warning;
        StatusText.Text = message;
        StatusPanel.Visibility = message.Length > 0 ? Visibility.Visible : Visibility.Collapsed;
        CopyAndCloseButton.Visibility = _failure.Length > 0 ? Visibility.Visible : Visibility.Collapsed;
    }

    private void OnCopyAndCloseClick(object sender, RoutedEventArgs e)
    {
        var package = new DataPackage();
        package.SetText(BodyBox.Text);
        Clipboard.SetContent(package);
        Clipboard.Flush();
        CloseNow();
    }

    // Opens the file with whatever program opens .txt files, rather than with this app.
    private void OnOpenInEditorClick(object sender, RoutedEventArgs e) => Launcher.OpenAsText(_path, _hwnd);

    /// <summary>
    /// Watches the note's folder for changes made by other programs. Several events arrive for one change, and a
    /// save by this note causes some too, so they are gathered for a quarter of a second and the file is then checked
    /// as it is.
    /// </summary>
    private void WatchFolder()
    {
        string? folder = Path.GetDirectoryName(_path);
        if (folder is null || !Directory.Exists(folder))
        {
            return;
        }

        _outsideCheck = DispatcherQueue.CreateTimer();
        _outsideCheck.Interval = TimeSpan.FromMilliseconds(250);
        _outsideCheck.IsRepeating = false;
        _outsideCheck.Tick += Guard.Tick("the outside change check", () => CheckOutsideChange());
        _watcher = new FileSystemWatcher(folder)
        {
            NotifyFilter = NotifyFilters.FileName | NotifyFilters.LastWrite | NotifyFilters.Size,
            EnableRaisingEvents = true,
        };
        _watcher.Changed += (_, e) => Guard.Enqueue(DispatcherQueue, "the note's folder watcher", () => OnFolderEvent(e.FullPath, null));
        _watcher.Created += (_, e) => Guard.Enqueue(DispatcherQueue, "the note's folder watcher", () => OnFolderEvent(e.FullPath, null));
        _watcher.Deleted += (_, e) => Guard.Enqueue(DispatcherQueue, "the note's folder watcher", () => OnFolderEvent(e.FullPath, null));
        _watcher.Renamed += (_, e) => Guard.Enqueue(DispatcherQueue, "the note's folder watcher", () => OnFolderEvent(e.OldFullPath, e.FullPath));
    }

    private void OnFolderEvent(string path, string? renamedTo)
    {
        if (_closing || !string.Equals(path, _path, StringComparison.OrdinalIgnoreCase))
        {
            return;
        }

        if (renamedTo is not null)
        {
            _renamedTo = renamedTo;
        }

        _outsideCheck?.Stop();
        _outsideCheck?.Start();
    }

    /// <summary>
    /// Renamed elsewhere: follows the new name. Deleted or moved away: keeps the text and says the next save creates
    /// the file again. Changed by another program: reloads when there are no unsaved edits; otherwise keeps both, by
    /// saving the edits and writing the other version beside the note as a conflict copy.
    /// </summary>
    private void CheckOutsideChange()
    {
        string? renamedTo = _renamedTo;
        _renamedTo = null;
        if (_closing)
        {
            return;
        }

        if (!File.Exists(_path))
        {
            if (renamedTo is not null && File.Exists(renamedTo) && NoteName.IsNoteFile(renamedTo))
            {
                FollowRename(renamedTo);
            }
            else
            {
                _notice = AppStrings.NoteFileGone;
                ShowStatus();
            }

            return;
        }

        NoteResult<NoteContent> read = NoteFile.Read(_path);
        if (!read.Succeeded || read.Value!.Issue != NoteContentIssue.None || read.Value.Text == _diskText)
        {
            return;
        }

        string theirs = read.Value.Text;
        if (BodyBox.Text == _savedText)
        {
            _diskText = theirs;
            BodyBox.Text = theirs;
            _savedText = BodyBox.Text;
            AppLog.Write(LogLevel.Detail, "reloaded after an outside change");
            return;
        }

        // Both changed. The edits here win the note's name; the other version is kept beside it. The note is saved
        // first, since a save clears the last notice, and the notice then says where the other version went.
        _diskText = theirs;
        NoteResult<string> copy = NoteFile.Create(Path.GetDirectoryName(_path)!, _savedTitle + " " + AppStrings.ConflictSuffix, _prefix);
        bool kept = copy.Succeeded && NoteFile.Save(copy.Value!, theirs).Succeeded;
        SaveBody();
        _notice = kept ? AppStrings.NoteConflict(NoteName.TitleFromFileName(copy.Value!, _prefix)) : AppStrings.NoteConflictNotKept;
        ShowStatus();
    }

    private void FollowRename(string newPath)
    {
        string oldTitle = _savedTitle;
        _path = newPath;
        _savedTitle = NoteName.TitleFromFileName(_path, _prefix);
        Title = _savedTitle;
        if (TitleBox.Text == oldTitle)
        {
            TitleBox.Text = _savedTitle;
        }

        AppLog.Write(LogLevel.Detail, $"followed a rename to {Path.GetFileName(newPath)}");
    }

    private void OnRootKeyDown(object sender, KeyRoutedEventArgs e)
    {
        if (e.Key == VirtualKey.Escape)
        {
            e.Handled = true;
            AppLog.Write(LogLevel.Detail, "close: Esc");
            TryClose();
        }
        else if (e.Key == VirtualKey.S && IsControlDown())
        {
            e.Handled = true;
            CommitTitle();
            SaveBody();
        }
    }

    private void OnTitlePreviewKeyDown(object sender, KeyRoutedEventArgs e)
    {
        if (e.Key is VirtualKey.Enter or VirtualKey.Down)
        {
            e.Handled = true;
            BodyBox.Focus(FocusState.Keyboard);
            BodyBox.Select(0, 0);
        }
    }

    private void OnBodyPreviewKeyDown(object sender, KeyRoutedEventArgs e)
    {
        if (e.Key == VirtualKey.Up && IsCaretOnFirstLine())
        {
            e.Handled = true;
            TitleBox.Focus(FocusState.Keyboard);
            TitleBox.Select(TitleBox.Text.Length, 0);
        }
    }

    private bool IsCaretOnFirstLine()
    {
        string text = BodyBox.Text;
        if (text.Length == 0 || BodyBox.SelectionStart == 0)
        {
            return true;
        }

        int caret = Math.Min(BodyBox.SelectionStart, text.Length - 1);
        return BodyBox.GetRectFromCharacterIndex(caret, BodyBox.SelectionStart >= text.Length).Top
            <= BodyBox.GetRectFromCharacterIndex(0, false).Top + 1;
    }

    private async void OnTitlePaste(object sender, TextControlPasteEventArgs e)
    {
        // A title is one line, so a paste keeps only the first line of what was copied.
        e.Handled = true;
        DataPackageView content = Clipboard.GetContent();
        if (!content.Contains(StandardDataFormats.Text))
        {
            return;
        }

        string text = await content.GetTextAsync();
        if (_closing)
        {
            return;
        }

        int lineEnd = text.IndexOfAny(['\r', '\n']);
        TitleBox.SelectedText = lineEnd < 0 ? text : text[..lineEnd];
        TitleBox.Select(TitleBox.SelectionStart + TitleBox.SelectionLength, 0);
    }

    private void PlaceColon()
    {
        if (_closing)
        {
            return;
        }

        string text = TitleBox.Text;
        if (text.Length == 0)
        {
            ColonOffset.X = 0;
            ColonOffset.Y = 0;
            return;
        }

        Windows.Foundation.Rect end = TitleBox.GetRectFromCharacterIndex(text.Length - 1, true);
        ColonOffset.X = end.X;
        ColonOffset.Y = end.Y;
    }

    private void OnPaperPointerPressed(object sender, PointerRoutedEventArgs e)
    {
        if (!e.GetCurrentPoint(Paper).Properties.IsLeftButtonPressed || !Paper.CapturePointer(e.Pointer))
        {
            return;
        }

        _ = NativeMethods.GetCursorPos(out NativeMethods.Point cursor);
        StartDrag(cursor);
        e.Handled = true;
    }

    private void OnPaperPointerMoved(object sender, PointerRoutedEventArgs e)
    {
        if (_dragging)
        {
            _ = NativeMethods.GetCursorPos(out NativeMethods.Point cursor);
            DragTo(cursor);
        }
    }

    /// <summary>The note is picked up with the pointer at <paramref name="cursor"/>, in screen pixels.</summary>
    internal void StartDrag(NativeMethods.Point cursor)
    {
        _pressCursor = cursor;
        _pressWindow = AppWindow.Position;
        _dragging = true;
        UpdateEffects();
        _motion.Lift(cursor.X / _scale);
        CompositionTarget.Rendering -= OnDragFrame;
        CompositionTarget.Rendering += OnDragFrame;
    }

    /// <summary>
    /// The held note follows the pointer. It is moved by the app rather than through Windows' own move, so Windows
    /// never snaps or maximizes it.
    /// </summary>
    internal void DragTo(NativeMethods.Point cursor)
    {
        if (_closing)
        {
            return;
        }

        AppWindow.Move(new PointInt32(_pressWindow.X + cursor.X - _pressCursor.X, _pressWindow.Y + cursor.Y - _pressCursor.Y));
        _motion.Track(cursor.X / _scale);
    }

    /// <summary>The note is let go.</summary>
    internal void EndDrag()
    {
        if (!_dragging)
        {
            return;
        }

        _dragging = false;
        CompositionTarget.Rendering -= OnDragFrame;
        _motion.Settle();
    }

    private void OnDragFrame(object? sender, object e)
    {
        if (!_closing)
        {
            _motion.OnFrame();
        }
    }

    private void OnGripPointerPressed(object sender, PointerRoutedEventArgs e)
    {
        if (!e.GetCurrentPoint(Grip).Properties.IsLeftButtonPressed)
        {
            return;
        }

        _ = NativeMethods.GetCursorPos(out _pressCursor);
        _pressPaperWidth = _paperWidth;
        _pressPaperHeight = _paperHeight;
        _resizing = Grip.CapturePointer(e.Pointer);
        e.Handled = true;
    }

    private void OnGripPointerMoved(object sender, PointerRoutedEventArgs e)
    {
        if (_resizing)
        {
            _ = NativeMethods.GetCursorPos(out NativeMethods.Point now);
            SetPaperSize(_pressPaperWidth + ((now.X - _pressCursor.X) / _scale), _pressPaperHeight + ((now.Y - _pressCursor.Y) / _scale));
        }
    }

    private void SetPaperSize(double width, double height)
    {
        _paperWidth = Math.Clamp(width, MinPaperWidthDip, MaxPaperDip);
        _paperHeight = Math.Clamp(height, MinPaperHeightDip, MaxPaperDip);
        PaperHost.Width = _paperWidth;
        PaperHost.Height = _paperHeight;
        _shadowSprite.Size = new Vector2((float)_paperWidth - 4, (float)_paperHeight - 4);
        ResizeToPaper();
    }

    private void ResizeToPaper()
    {
        _allowedSize = new SizeInt32(Px(_paperWidth + (2 * MarginDip)), Px(_paperHeight + (2 * MarginDip)));
        AppWindow.Resize(_allowedSize);
    }

    private void OnAppWindowChanged(AppWindow sender, AppWindowChangedEventArgs args)
    {
        if (sender.Presenter is OverlappedPresenter { State: OverlappedPresenterState.Maximized } presenter)
        {
            presenter.Restore();
        }
    }

    private unsafe void OnWindowMessage(object? sender, WindowMessageEventArgs e)
    {
        if (e.Message.MessageId == NativeMethods.WmSettingChange)
        {
            AppLog.Write(LogLevel.Detail, $"setting changed: 0x{(ulong)e.Message.WParam:X}");
        }

        switch (e.Message.MessageId)
        {
            case NativeMethods.WmSysCommand when ((int)e.Message.WParam & 0xFFF0) == NativeMethods.ScMaximize:
            case NativeMethods.WmNcLButtonDblClk:
                // Maximize requests from the keyboard, the system and double-clicks are refused.
                e.Handled = true;
                e.Result = 0;
                break;

            case NativeMethods.WmWindowPosChanging when _allowedSize.Width > 0:
                // Only the note itself changes its size, so snapping and other outside resizes keep the note's size.
                var position = (NativeMethods.WindowPos*)e.Message.LParam;
                if ((position->Flags & NativeMethods.SwpNoSize) == 0)
                {
                    position->Cx = _allowedSize.Width;
                    position->Cy = _allowedSize.Height;
                }

                break;

            case NativeMethods.WmSettingChange:
                // A Windows setting changed while the note is open, perhaps animations or high contrast.
                Guard.Enqueue(DispatcherQueue, "a Windows setting change", () =>
                {
                    if (!_closing)
                    {
                        UpdateEffects();
                    }
                });
                break;

            case NativeMethods.WmDpiChanged:
                // Moved to a monitor with different scaling: keep the note's size in device-independent pixels.
                _scale = ((int)e.Message.WParam & 0xFFFF) / 96.0;
                var suggested = (NativeMethods.Rect*)e.Message.LParam;
                _allowedSize = new SizeInt32(Px(_paperWidth + (2 * MarginDip)), Px(_paperHeight + (2 * MarginDip)));
                suggested->Right = suggested->Left + _allowedSize.Width;
                suggested->Bottom = suggested->Top + _allowedSize.Height;
                break;
        }
    }

    /// <summary>The paper's color as drawn now.</summary>
    internal Color PaperColor { get; private set; }

    /// <summary>The screen's scale for this window: 1 at 100 percent, 1.25 at 125 percent.</summary>
    internal double DisplayScale => _scale;

    /// <summary>The paper's width, in device-independent pixels.</summary>
    internal double PaperWidthDip => _paperWidth;

    /// <summary>The margin around the paper, in device-independent pixels.</summary>
    internal static double PaperMarginDip => MarginDip;

    internal NoteMotion Motion => _motion;

    /// <summary>Stops closing on clicks outside. Used only by the debug build's motion check.</summary>
    internal void IgnoreClicksOutside() => _clickOutside.Dispose();

    private int Px(double dip) => (int)Math.Round(dip * _scale);

    private static bool IsControlDown() =>
        Microsoft.UI.Input.InputKeyboardSource.GetKeyStateForCurrentThread(VirtualKey.Control)
            .HasFlag(Windows.UI.Core.CoreVirtualKeyStates.Down);
}
