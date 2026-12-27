#if DEBUG
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Text.Json;
using Microsoft.UI;
using Microsoft.UI.Windowing;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Media;
using Windows.Graphics;
using Windows.UI;

namespace ExplorerNote.App;

/// <summary>
/// Debug builds only. Drags the note along a set path through the same start, move and end calls a real pointer
/// makes, and records what the screen shows and how often frames arrive. No input is simulated. A plain white window
/// sits behind the note so the measurements never depend on what else is on the screen.
/// tests/WindowChecks/Run-MotionChecks.ps1 starts it with --motion-check, changes Windows' animation setting when the
/// check asks for it through a signal file, and judges the results. While it runs, clicks elsewhere on the screen do
/// not close the note, so someone using the computer meanwhile does not cut the check short.
/// </summary>
internal sealed partial class MotionCheck
{
    // The note swings 300 device-independent pixels right and back in this time, fastest at a quarter and three
    // quarters of the way: about 785 device-independent pixels a second.
    private const double SwingMs = 1200;
    private const double SwingDip = 300;

    private static readonly JsonSerializerOptions Indented = new() { WriteIndented = true };

    private readonly NoteWindow _note;
    private readonly string _output;
    private readonly List<Dictionary<string, object>> _measurements = [];
    private readonly Dictionary<string, object> _frames = [];
    private readonly List<string> _events = [];
    private readonly Stopwatch _clock = Stopwatch.StartNew();
    private readonly List<double> _frameTimes = [];

    private Window? _backdrop;
    private NativeMethods.Point _origin;
    private double _swingStartMs = -1;
    private double _lastFrameMs = -1;
    private double _restWidthPx;
    private bool _closed;
    private bool _finishing;
    private double _dragStartMs;
    private string _dragName = string.Empty;
    private readonly List<string> _longFrames = [];

    public MotionCheck(NoteWindow note, string output)
    {
        _note = note;
        _output = output;
        _note.Closed += (_, _) =>
        {
            _closed = true;
            if (!_finishing)
            {
                _events.Add($"error: the note closed during the check, {Now:0} ms in");
                WriteResults();
            }
        };
    }

    private double Now => _clock.Elapsed.TotalMilliseconds;

    public async Task RunAsync()
    {
        CompositionTarget.Rendering += OnFrame;
        try
        {
            await RunStepsAsync();
        }
        catch (Exception ex) when (ex is not OutOfMemoryException)
        {
            _events.Add("error: " + ex);
        }
        finally
        {
            CompositionTarget.Rendering -= OnFrame;
            _finishing = true;
            WriteResults();
            _backdrop?.Close();
            if (!_closed)
            {
                _note.Close();
            }
        }
    }

    private async Task RunStepsAsync()
    {
        _note.IgnoreClicksOutside();
        await Task.Delay(800);
        PlaceOverBackdrop();
        await Task.Delay(700);
        _restWidthPx = _note.PaperWidthDip * _note.DisplayScale;
        _events.Add($"effects on at the start: {_note.Motion.EffectsOn}");
        Measure("at rest");

        // A: picked up, swung right and back, held still, let go.
        Begin("drag with effects");
        await Task.Delay(300);
        Measure("picked up and held still");
        double swing = Swing();
        await DelayUntil(swing + (SwingMs / 4));
        Measure("moving right at full speed");
        await DelayUntil(swing + (SwingMs * 3 / 4));
        Measure("moving left at full speed");
        await DelayUntil(swing + SwingMs);
        Hold();
        await Task.Delay(350);
        Measure("held still after moving");
        End();
        await Task.Delay(500);
        Measure("let go and settled");
        TakeFrames();

        // B: the setting is turned off while the note is held and moving.
        Begin("drag while the setting turned off");
        await Task.Delay(300);
        Swing();
        Signal("turn-off");
        bool off = await WaitForEffectsAsync(false, 15000);
        _events.Add($"effects turned off during the drag: {off}");
        await Task.Delay(250);
        Measure("moving after the setting turned off");
        Hold();
        End();
        await Task.Delay(400);
        Measure("let go with the setting off");
        TakeFrames();

        // C: the setting is off before the note is picked up.
        Begin("drag with the setting off");
        await Task.Delay(300);
        Measure("picked up with the setting off");
        swing = Swing();
        await DelayUntil(swing + (SwingMs / 4));
        Measure("moving right with the setting off");
        await DelayUntil(swing + SwingMs);
        Hold();
        End();
        await Task.Delay(300);
        TakeFrames();

        // D: the setting comes back on while the note is open.
        Signal("turn-on");
        bool on = await WaitForEffectsAsync(true, 15000);
        _events.Add($"effects back on: {on}");
        Begin("drag after the setting came back on");
        await Task.Delay(300);
        Measure("picked up after the setting came back on");
        End();
        await Task.Delay(500);
        Measure("let go at the end");
        TakeFrames();
    }

    private void PlaceOverBackdrop()
    {
        AppWindow window = _note.AppWindow;
        RectInt32 work = DisplayArea.GetFromWindowId(window.Id, DisplayAreaFallback.Nearest).WorkArea;
        SizeInt32 size = window.Size;
        int swing = (int)Math.Round(SwingDip * _note.DisplayScale);
        int x = work.X + ((work.Width - size.Width - swing) / 2);
        int y = work.Y + ((work.Height - size.Height) / 2);
        window.Move(new PointInt32(x, y));

        _backdrop = new Window { Content = new Grid { Background = new SolidColorBrush(Colors.White) } };
        _backdrop.AppWindow.MoveAndResize(new RectInt32(x - 60, y - 60, size.Width + swing + 120, size.Height + 120));
        if (_backdrop.AppWindow.Presenter is OverlappedPresenter backdrop)
        {
            // Above other windows too, so a window someone brings forward meanwhile cannot slip between it and the note.
            backdrop.SetBorderAndTitleBar(false, false);
            backdrop.IsAlwaysOnTop = true;
        }

        _backdrop.Activate();
        if (window.Presenter is OverlappedPresenter note)
        {
            note.IsAlwaysOnTop = true;
        }

        _note.Activate();
    }

    private void Begin(string name)
    {
        _dragName = name;
        if (_closed)
        {
            return;
        }

        PointInt32 position = _note.AppWindow.Position;
        SizeInt32 size = _note.AppWindow.Size;
        _origin = new NativeMethods.Point { X = position.X + (size.Width / 2), Y = position.Y + (size.Height / 2) };
        _frameTimes.Clear();
        _lastFrameMs = -1;
        _dragStartMs = Now;
        _note.StartDrag(_origin);
    }

    private double Swing()
    {
        _swingStartMs = Now;
        return _swingStartMs;
    }

    private void Hold() => _swingStartMs = -1;

    private void End()
    {
        Hold();
        if (!_closed)
        {
            _note.EndDrag();
        }
    }

    private void OnFrame(object? sender, object e)
    {
        if (_closed)
        {
            return;
        }

        double now = Now;
        if (_lastFrameMs >= 0)
        {
            _frameTimes.Add(now - _lastFrameMs);
            if (now - _lastFrameMs > 33.4)
            {
                _longFrames.Add($"{_dragName}: {now - _lastFrameMs:0.0} ms, ending {now - _dragStartMs:0} ms after the drag began");
            }
        }

        _lastFrameMs = now;
        if (_swingStartMs < 0)
        {
            return;
        }

        double offset = SwingDip / 2 * (1 - Math.Cos(2 * Math.PI * (now - _swingStartMs) / SwingMs));
        _note.DragTo(new NativeMethods.Point { X = _origin.X + (int)Math.Round(offset * _note.DisplayScale), Y = _origin.Y });
    }

    private async Task DelayUntil(double ms)
    {
        double wait = ms - Now;
        if (wait > 0)
        {
            await Task.Delay(TimeSpan.FromMilliseconds(wait));
        }
    }

    private async Task<bool> WaitForEffectsAsync(bool wanted, int timeoutMs)
    {
        double start = Now;
        double until = start + timeoutMs;
        while (Now < until)
        {
            if (_note.Motion.EffectsOn == wanted)
            {
                _events.Add($"effects {(wanted ? "on" : "off")} {Now - start:0} ms after the signal");
                return true;
            }

            await Task.Delay(20);
        }

        return false;
    }

    private void Signal(string name) => File.WriteAllText(Path.Combine(_output, name + ".signal"), string.Empty);

    private void TakeFrames()
    {
        double[] sorted = [.. _frameTimes.Order()];
        _frames[_dragName] = sorted.Length == 0
            ? new Dictionary<string, object>()
            : new Dictionary<string, object>
            {
                ["count"] = sorted.Length,
                ["averageMs"] = Math.Round(_frameTimes.Average(), 2),
                ["p95Ms"] = Math.Round(sorted[(int)Math.Floor(sorted.Length * 0.95)], 2),
                ["worstMs"] = Math.Round(sorted[^1], 2),
                ["over33Ms"] = sorted.Count(f => f > 33.4),
            };
    }

    /// <summary>Reads the paper's size, tilt and shadow from the screen.</summary>
    private void Measure(string name)
    {
        if (_closed)
        {
            return;
        }

        const int Around = 16;
        PointInt32 position = _note.AppWindow.Position;
        SizeInt32 size = _note.AppWindow.Size;
        Capture shot = Capture.Screen(position.X - Around, position.Y - Around, size.Width + (2 * Around), size.Height + (2 * Around));
        Color paper = _note.PaperColor;
        bool IsPaper(int x, int y)
        {
            (byte r, byte g, byte b) = shot.Pixel(x, y);
            return Math.Abs(r - paper.R) <= 6 && Math.Abs(g - paper.G) <= 6 && Math.Abs(b - paper.B) <= 10;
        }

        int left = shot.Width, top = shot.Height, right = -1, bottom = -1;
        for (int y = 0; y < shot.Height; y++)
        {
            for (int x = 0; x < shot.Width; x++)
            {
                if (IsPaper(x, y))
                {
                    left = Math.Min(left, x);
                    right = Math.Max(right, x);
                    top = Math.Min(top, y);
                    bottom = Math.Max(bottom, y);
                }
            }
        }

        shot.SaveBmp(Path.Combine(_output, $"{_measurements.Count + 1:00} {name}.bmp"));
        var result = new Dictionary<string, object> { ["name"] = name, ["effectsOn"] = _note.Motion.EffectsOn };
        if (right < 0)
        {
            result["error"] = "no paper found on the screen";
            _measurements.Add(result);
            return;
        }

        int width = right - left + 1;
        int columnA = left + (width / 5);
        int columnB = left + (width * 4 / 5);
        int TopEdge(int column)
        {
            for (int y = 0; y < shot.Height; y++)
            {
                if (IsPaper(column, y))
                {
                    return y;
                }
            }

            return -1;
        }

        double angle = Math.Atan2(TopEdge(columnB) - TopEdge(columnA), columnB - columnA) * 180 / Math.PI;
        double radians = Math.Abs(angle) * Math.PI / 180;
        double side = width / (Math.Cos(radians) + Math.Sin(radians));

        // Shadow: how dark the white backdrop is from 10 to 30 device-independent pixels below the paper.
        double scale = _note.DisplayScale;
        int bandTop = bottom + (int)Math.Round(10 * scale);
        int bandBottom = Math.Min(shot.Height - 1, bottom + (int)Math.Round(30 * scale));
        double darkness = 0;
        int count = 0;
        for (int y = bandTop; y <= bandBottom; y++)
        {
            for (int x = left + (width * 3 / 10); x <= left + (width * 7 / 10); x++)
            {
                darkness += 255 - Luminance(shot.Pixel(x, y));
                count++;
            }
        }

        // A shadow cut off by the window's edge shows as a step between the last row inside and the first outside.
        int inside = Around + size.Height - 1;
        int outside = inside + 3;
        double step = 0;
        for (int x = left + (width * 3 / 10); x <= left + (width * 7 / 10); x++)
        {
            step += Luminance(shot.Pixel(x, outside)) - Luminance(shot.Pixel(x, inside));
        }

        result["paperWidthPx"] = width;
        result["paperHeightPx"] = bottom - top + 1;
        result["scale"] = Math.Round(side / _restWidthPx, 4);
        result["tiltDegrees"] = Math.Round(angle, 2);
        result["motionTilt"] = Math.Round(_note.Motion.Tilt, 2);
        result["visualTilt"] = Math.Round(_note.Motion.VisualTilt, 2);
        result["lifted"] = _note.Motion.IsLifted;
        result["shadowDarkness"] = Math.Round(count == 0 ? 0 : darkness / count, 2);
        result["edgeStep"] = Math.Round(step / ((width * 2 / 5) + 1), 2);
        _measurements.Add(result);
    }

    private static double Luminance((byte R, byte G, byte B) pixel) => (0.299 * pixel.R) + (0.587 * pixel.G) + (0.114 * pixel.B);

    private void WriteResults()
    {
        var results = new Dictionary<string, object>
        {
            ["displayScale"] = _note.DisplayScale,
            ["restWidthPx"] = Math.Round(_restWidthPx, 1),
            ["measurements"] = _measurements,
            ["frames"] = _frames,
            ["longFrames"] = _longFrames,
            ["events"] = _events,
        };
        File.WriteAllText(Path.Combine(_output, "motion.json"), JsonSerializer.Serialize(results, Indented));
    }

    /// <summary>A copy of part of the screen, 32 bits per pixel, top row first.</summary>
    private sealed class Capture(int width, int height, byte[] pixels)
    {
        public int Width { get; } = width;

        public int Height { get; } = height;

        public (byte R, byte G, byte B) Pixel(int x, int y)
        {
            int i = ((Math.Clamp(y, 0, Height - 1) * Width) + Math.Clamp(x, 0, Width - 1)) * 4;
            return (pixels[i + 2], pixels[i + 1], pixels[i]);
        }

        public void SaveBmp(string path)
        {
            using var writer = new BinaryWriter(File.Create(path));
            writer.Write((ushort)0x4D42);
            writer.Write(14 + 40 + pixels.Length);
            writer.Write(0);
            writer.Write(14 + 40);
            writer.Write(40);
            writer.Write(Width);
            writer.Write(-Height);
            writer.Write((ushort)1);
            writer.Write((ushort)32);
            writer.Write(0);
            writer.Write(pixels.Length);
            writer.Write(2835);
            writer.Write(2835);
            writer.Write(0);
            writer.Write(0);
            writer.Write(pixels);
        }

        public static unsafe Capture Screen(int left, int top, int width, int height)
        {
            nint screen = Gdi.GetDC(0);
            nint memory = Gdi.CreateCompatibleDC(screen);
            nint bitmap = Gdi.CreateCompatibleBitmap(screen, width, height);
            nint old = Gdi.SelectObject(memory, bitmap);
            _ = Gdi.BitBlt(memory, 0, 0, width, height, screen, left, top, 0x00CC0020 | 0x40000000);
            _ = Gdi.SelectObject(memory, old);
            var header = new Gdi.BitmapInfoHeader { Size = (uint)sizeof(Gdi.BitmapInfoHeader), Width = width, Height = -height, Planes = 1, BitCount = 32 };
            byte[] pixels = new byte[width * height * 4];
            fixed (byte* bits = pixels)
            {
                _ = Gdi.GetDIBits(memory, bitmap, 0, (uint)height, bits, &header, 0);
            }

            _ = Gdi.DeleteObject(bitmap);
            _ = Gdi.DeleteDC(memory);
            _ = Gdi.ReleaseDC(0, screen);
            return new Capture(width, height, pixels);
        }
    }

    private static unsafe partial class Gdi
    {
        [StructLayout(LayoutKind.Sequential)]
        public struct BitmapInfoHeader
        {
            public uint Size;
            public int Width;
            public int Height;
            public ushort Planes;
            public ushort BitCount;
            public uint Compression;
            public uint SizeImage;
            public int XPelsPerMeter;
            public int YPelsPerMeter;
            public uint ClrUsed;
            public uint ClrImportant;
        }

        [LibraryImport("user32.dll")]
        public static partial nint GetDC(nint hwnd);

        [LibraryImport("user32.dll")]
        public static partial int ReleaseDC(nint hwnd, nint dc);

        [LibraryImport("gdi32.dll")]
        public static partial nint CreateCompatibleDC(nint dc);

        [LibraryImport("gdi32.dll")]
        public static partial nint CreateCompatibleBitmap(nint dc, int width, int height);

        [LibraryImport("gdi32.dll")]
        public static partial nint SelectObject(nint dc, nint obj);

        [LibraryImport("gdi32.dll")]
        [return: MarshalAs(UnmanagedType.Bool)]
        public static partial bool BitBlt(nint dest, int x, int y, int width, int height, nint source, int sourceX, int sourceY, uint rop);

        [LibraryImport("gdi32.dll")]
        public static partial int GetDIBits(nint dc, nint bitmap, uint start, uint lines, byte* bits, BitmapInfoHeader* info, uint usage);

        [LibraryImport("gdi32.dll")]
        [return: MarshalAs(UnmanagedType.Bool)]
        public static partial bool DeleteObject(nint obj);

        [LibraryImport("gdi32.dll")]
        [return: MarshalAs(UnmanagedType.Bool)]
        public static partial bool DeleteDC(nint dc);
    }
}
#endif
