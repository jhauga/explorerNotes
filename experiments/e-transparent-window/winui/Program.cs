// Experiment E, WinUI 3 measurement: a borderless, see-through WinUI 3 window holding a paper rectangle with a soft
// shadow, moved and tilted along a path while frame times are measured. Same paper, margin and motion as Run-Wpf.ps1.
// The window is made see-through the way PowerToys' shared TransparentWindow does it: no frame, no DWM border or
// corner rounding, a tool window, and WinUIEx's TransparentTintBackdrop.
// Run with ..\Run-WinUI.ps1. The window shows in the bottom-right corner of the primary monitor for about five
// seconds, then closes and writes result-winui.md and capture-winui.bmp into the folder named by the first argument.

using System.Diagnostics;
using System.Numerics;
using System.Runtime.InteropServices;
using System.Text;
using Microsoft.UI;
using Microsoft.UI.Composition;
using Microsoft.UI.Dispatching;
using Microsoft.UI.Windowing;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Hosting;
using Microsoft.UI.Xaml.Media;
using Windows.Graphics;
using WinUIEx;

namespace TiltProbe;

public static class Program
{
    [STAThread]
    public static void Main(string[] args)
    {
        WinRT.ComWrappersSupport.InitializeComWrappers();
        Application.Start(callbackParams =>
        {
            SynchronizationContext.SetSynchronizationContext(
                new DispatcherQueueSynchronizationContext(DispatcherQueue.GetForCurrentThread()));
            _ = new ProbeApp(args.Length > 0 ? args[0] : AppContext.BaseDirectory);
        });
    }
}

public sealed class ProbeApp(string outputFolder) : Application
{
    private ProbeWindow? _window;

    protected override void OnLaunched(LaunchActivatedEventArgs args)
    {
        _window = new ProbeWindow(outputFolder);
        _window.Start();
    }
}

public sealed class ProbeWindow : WindowEx
{
    private const int MarginDip = 40;
    private const int PaperDip = 280;
    private const double StaticMs = 700;
    private const double CaptureAtMs = 600;
    private const double DurationMs = 4000;

    private static readonly Windows.UI.Color PaperColor = ColorHelper.FromArgb(255, 0xFF, 0xF5, 0xB8);

    private readonly string _outputFolder;
    private readonly nint _hwnd;
    private readonly CompositeTransform _transform = new();
    private readonly DropShadow _shadow;
    private readonly Stopwatch _clock = new();
    private readonly List<double> _frames = [];

    private double _scale;
    private int _size;
    private int _startLeft;
    private int _startTop;
    private Capture? _before;
    private Capture? _after;
    private double _lastTick = -1;
    private bool _finished;

    public ProbeWindow(string outputFolder)
    {
        _outputFolder = outputFolder;
        _hwnd = WinRT.Interop.WindowNative.GetWindowHandle(this);

        ExtendsContentIntoTitleBar = true;
        AppWindow.TitleBar.PreferredHeightOption = TitleBarHeightOption.Collapsed;
        if (AppWindow.Presenter is OverlappedPresenter presenter)
        {
            presenter.IsMaximizable = false;
            presenter.IsMinimizable = false;
            presenter.IsResizable = false;
            presenter.IsAlwaysOnTop = true;
        }

        HwndExtensions.ToggleWindowStyle(_hwnd, false, WindowStyle.TiledWindow);
        uint borderColor = Native.DwmwaColorNone;
        _ = Native.DwmSetWindowAttribute(_hwnd, Native.DwmwaBorderColor, ref borderColor, sizeof(uint));
        uint cornerPreference = Native.DwmwcpDoNotRound;
        _ = Native.DwmSetWindowAttribute(_hwnd, Native.DwmwaWindowCornerPreference, ref cornerPreference, sizeof(uint));
        nint exStyle = Native.GetWindowLongPtr(_hwnd, Native.GwlExStyle);
        _ = Native.SetWindowLongPtr(_hwnd, Native.GwlExStyle, exStyle | Native.WsExToolWindow);

        SystemBackdrop = new TransparentTintBackdrop { TintColor = Colors.Transparent };

        var shadowHost = new Canvas { Width = PaperDip, Height = PaperDip };
        var paper = new Border
        {
            Width = PaperDip,
            Height = PaperDip,
            Background = new SolidColorBrush(PaperColor),
            CornerRadius = new CornerRadius(4),
            Child = new TextBlock
            {
                Text = "Groceries:\n\nWinUI 3 data point",
                Margin = new Thickness(16),
                FontFamily = new FontFamily("Segoe UI Variable"),
                FontSize = 14,
                Foreground = new SolidColorBrush(ColorHelper.FromArgb(255, 0x1F, 0x23, 0x28)),
            },
        };
        var paperHost = new Grid
        {
            Width = PaperDip,
            Height = PaperDip,
            HorizontalAlignment = HorizontalAlignment.Center,
            VerticalAlignment = VerticalAlignment.Center,
            RenderTransformOrigin = new Windows.Foundation.Point(0.5, 0.5),
            RenderTransform = _transform,
        };
        paperHost.Children.Add(shadowHost);
        paperHost.Children.Add(paper);
        Content = new Grid { Background = new SolidColorBrush(Colors.Transparent), Children = { paperHost } };

        // The shadow is a composition sprite behind the paper, inset 2 pixels so its square corners stay hidden
        // behind the paper's rounded ones.
        Compositor compositor = ElementCompositionPreview.GetElementVisual(shadowHost).Compositor;
        _shadow = compositor.CreateDropShadow();
        _shadow.Color = Colors.Black;
        SpriteVisual sprite = compositor.CreateSpriteVisual();
        sprite.Size = new Vector2(PaperDip - 4, PaperDip - 4);
        sprite.Offset = new Vector3(2, 2, 0);
        sprite.Brush = compositor.CreateColorBrush(PaperColor);
        sprite.Shadow = _shadow;
        ElementCompositionPreview.SetElementChildVisual(shadowHost, sprite);
        ApplyLift(0);
    }

    public void Start()
    {
        _scale = Native.GetDpiForWindow(_hwnd) / 96.0;
        _size = (int)Math.Round((PaperDip + 2 * MarginDip) * _scale);
        RectInt32 work = DisplayArea.Primary.WorkArea;
        _startLeft = work.X + work.Width - _size - (int)Math.Round(20 * _scale);
        _startTop = work.Y + work.Height - _size - (int)Math.Round(20 * _scale);
        AppWindow.MoveAndResize(new RectInt32(_startLeft, _startTop, _size, _size));

        _before = Capture.Screen(_startLeft, _startTop, _size, _size);
        CompositionTarget.Rendering += OnRendering;
        Activate();
        _clock.Start();
    }

    private void OnRendering(object? sender, object e)
    {
        if (_finished)
        {
            return;
        }

        double now = _clock.Elapsed.TotalMilliseconds;
        if (now < StaticMs)
        {
            if (now >= CaptureAtMs && _after is null)
            {
                _after = Capture.Screen(_startLeft, _startTop, _size, _size);
            }

            return;
        }

        double t = now - StaticMs;
        if (_lastTick >= 0)
        {
            _frames.Add(now - _lastTick);
        }

        _lastTick = now;
        if (t > DurationMs)
        {
            Finish();
            return;
        }

        // Lift for the first 150 ms, settle during the last 200 ms, drift along a circle in between and tilt with
        // the motion. The same formulas as Run-Wpf.ps1.
        double phase = t / 1000.0;
        double lift = Math.Min(1.0, t / 150.0);
        if (t > DurationMs - 200)
        {
            lift = Math.Max(0.0, (DurationMs - t) / 200.0);
        }

        ApplyLift(lift);
        int left = (int)Math.Round(_startLeft + (-120 + 120 * Math.Cos(phase * 2)) * _scale);
        int top = (int)Math.Round(_startTop + (-60 + 60 * Math.Sin(phase * 2)) * _scale);
        AppWindow.Move(new PointInt32(left, top));
        _transform.Rotation = 3 * Math.Sin(phase * 2 + 1.57) * lift;
    }

    private void ApplyLift(double lift)
    {
        _transform.ScaleX = 1 + 0.03 * lift;
        _transform.ScaleY = _transform.ScaleX;
        _shadow.Offset = new Vector3(0, (float)(4 + 8 * lift), 0);
        _shadow.BlurRadius = (float)(12 + 16 * lift);
        _shadow.Opacity = (float)(0.18 + 0.10 * lift);
    }

    private void Finish()
    {
        _finished = true;
        CompositionTarget.Rendering -= OnRendering;
        try
        {
            WriteResult();
        }
        finally
        {
            Close();
            Application.Current.Exit();
        }
    }

    private void WriteResult()
    {
        var lines = new List<string>
        {
            "# Experiment E, WinUI 3 data point",
            string.Empty,
            $"Run on {DateTime.Now:yyyy-MM-dd HH:mm}. Borderless WinUI 3 window made see-through as in PowerToys' TransparentWindow, 280 by 280 paper, 40 pixel transparent margin, composition drop shadow, scale, rotate and window movement every frame for {DurationMs:0} ms, after {StaticMs:0} ms at rest.",
            string.Empty,
        };

        if (_frames.Count > 0)
        {
            double[] sorted = [.. _frames.Order()];
            double average = _frames.Average();
            lines.Add($"- Frames rendered: {_frames.Count}");
            lines.Add($"- Average frame time: {average:0.00} ms ({1000 / average:0.0} frames per second)");
            lines.Add($"- 95th percentile frame time: {sorted[(int)Math.Floor(sorted.Length * 0.95)]:0.00} ms");
            lines.Add($"- Worst frame time: {sorted[^1]:0.00} ms");
            lines.Add($"- Frames longer than two 60 Hz intervals (33.4 ms): {_frames.Count(f => f > 33.4)}");
        }
        else
        {
            lines.Add("- No frames were measured.");
        }

        lines.Add($"- Display scale: {_scale * 100:0} percent. Window: {_size} by {_size} physical pixels");
        lines.Add(string.Empty);

        if (_before is not null && _after is not null)
        {
            int marginPx = (int)Math.Round(MarginDip * _scale);
            int paperPx = (int)Math.Round(PaperDip * _scale);
            (int same, int total) = CompareCorners(_before, _after, 8, 4);
            (byte r, byte g, byte b) center = _after.Pixel(_size / 2, _size / 2);
            int shadowY = marginPx + paperPx + (int)Math.Round(6 * _scale);
            (byte r, byte g, byte b) shadowBefore = _before.Pixel(_size / 2, shadowY);
            (byte r, byte g, byte b) shadowAfter = _after.Pixel(_size / 2, shadowY);
            lines.Add("See-through check, from a screen capture of the window's rectangle taken before the window showed and one taken at rest:");
            lines.Add(string.Empty);
            lines.Add($"- Margin corners, four 8 by 8 blocks: {same} of {total} pixels unchanged from what was behind the window");
            lines.Add($"- Paper center: #{center.r:X2}{center.g:X2}{center.b:X2}, expected #FFF5B8");
            lines.Add($"- 6 pixels below the paper, inside the shadow: #{shadowBefore.r:X2}{shadowBefore.g:X2}{shadowBefore.b:X2} before, #{shadowAfter.r:X2}{shadowAfter.g:X2}{shadowAfter.b:X2} with the window");
            _after.SaveBmp(Path.Combine(_outputFolder, "capture-winui.bmp"));
        }
        else
        {
            lines.Add("- The see-through check did not run: a capture is missing.");
        }

        lines.Add(string.Empty);
        lines.Add("WinUI 3 reports its UI thread frame through CompositionTarget.Rendering, the same measure the WPF data point uses. The window is a normal composition window, not a layered one: the paper, shadow, scale and tilt are drawn by the GPU compositor.");
        File.WriteAllLines(Path.Combine(_outputFolder, "result-winui.md"), lines, new UTF8Encoding(false));
    }

    private static (int Same, int Total) CompareCorners(Capture before, Capture after, int block, int inset)
    {
        int same = 0;
        int total = 0;
        int far = before.Width - inset - block;
        foreach ((int x0, int y0) in new[] { (inset, inset), (far, inset), (inset, far), (far, far) })
        {
            for (int y = y0; y < y0 + block; y++)
            {
                for (int x = x0; x < x0 + block; x++)
                {
                    (byte r1, byte g1, byte b1) = before.Pixel(x, y);
                    (byte r2, byte g2, byte b2) = after.Pixel(x, y);
                    total++;
                    if (Math.Abs(r1 - r2) <= 3 && Math.Abs(g1 - g2) <= 3 && Math.Abs(b1 - b2) <= 3)
                    {
                        same++;
                    }
                }
            }
        }

        return (same, total);
    }
}

/// <summary>A copy of part of the screen, 32 bits per pixel, top row first, in blue, green, red, unused order.</summary>
public sealed class Capture(int width, int height, byte[] pixels)
{
    public int Width { get; } = width;

    public int Height { get; } = height;

    public (byte R, byte G, byte B) Pixel(int x, int y)
    {
        int i = ((y * Width) + x) * 4;
        return (pixels[i + 2], pixels[i + 1], pixels[i]);
    }

    public static unsafe Capture Screen(int left, int top, int width, int height)
    {
        nint screen = Native.GetDC(0);
        nint memory = Native.CreateCompatibleDC(screen);
        nint bitmap = Native.CreateCompatibleBitmap(screen, width, height);
        nint old = Native.SelectObject(memory, bitmap);
        _ = Native.BitBlt(memory, 0, 0, width, height, screen, left, top, Native.SrcCopy | Native.CaptureBlt);
        _ = Native.SelectObject(memory, old);

        var header = new Native.BitmapInfoHeader
        {
            Size = (uint)sizeof(Native.BitmapInfoHeader),
            Width = width,
            Height = -height,
            Planes = 1,
            BitCount = 32,
        };
        byte[] pixels = new byte[width * height * 4];
        fixed (byte* bits = pixels)
        {
            _ = Native.GetDIBits(memory, bitmap, 0, (uint)height, bits, &header, 0);
        }

        _ = Native.DeleteObject(bitmap);
        _ = Native.DeleteDC(memory);
        _ = Native.ReleaseDC(0, screen);
        return new Capture(width, height, pixels);
    }

    public void SaveBmp(string path)
    {
        using var writer = new BinaryWriter(File.Create(path));
        int dataSize = pixels.Length;
        writer.Write((ushort)0x4D42);
        writer.Write(14 + 40 + dataSize);
        writer.Write(0);
        writer.Write(14 + 40);
        writer.Write(40);
        writer.Write(Width);
        writer.Write(-Height);
        writer.Write((ushort)1);
        writer.Write((ushort)32);
        writer.Write(0);
        writer.Write(dataSize);
        writer.Write(2835);
        writer.Write(2835);
        writer.Write(0);
        writer.Write(0);
        writer.Write(pixels);
    }
}

internal static partial class Native
{
    public const uint DwmwaWindowCornerPreference = 33;
    public const uint DwmwaBorderColor = 34;
    public const uint DwmwaColorNone = 0xFFFFFFFE;
    public const uint DwmwcpDoNotRound = 1;
    public const int GwlExStyle = -20;
    public const nint WsExToolWindow = 0x00000080;
    public const uint SrcCopy = 0x00CC0020;
    public const uint CaptureBlt = 0x40000000;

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

    [LibraryImport("dwmapi.dll")]
    public static partial int DwmSetWindowAttribute(nint hwnd, uint attribute, ref uint value, int size);

    [LibraryImport("user32.dll", EntryPoint = "GetWindowLongPtrW")]
    public static partial nint GetWindowLongPtr(nint hwnd, int index);

    [LibraryImport("user32.dll", EntryPoint = "SetWindowLongPtrW")]
    public static partial nint SetWindowLongPtr(nint hwnd, int index, nint value);

    [LibraryImport("user32.dll")]
    public static partial uint GetDpiForWindow(nint hwnd);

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
    public static unsafe partial int GetDIBits(nint dc, nint bitmap, uint start, uint lines, byte* bits, BitmapInfoHeader* info, uint usage);

    [LibraryImport("gdi32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool DeleteObject(nint obj);

    [LibraryImport("gdi32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool DeleteDC(nint dc);
}
