using System.Runtime.InteropServices;

namespace ExplorerNote.App;

/// <summary>The documented Windows calls the note window uses.</summary>
internal static unsafe partial class NativeMethods
{
    public const uint WmWindowPosChanging = 0x0046;
    public const uint WmNcLButtonDblClk = 0x00A3;
    public const uint WmSysCommand = 0x0112;
    public const uint WmDpiChanged = 0x02E0;
    public const int ScMaximize = 0xF030;
    public const uint SwpNoSize = 0x0001;
    public const uint SwpNoMove = 0x0002;
    public const uint SwpNoActivate = 0x0010;
    public const nint HwndTopmost = -1;
    public const nint HwndNoTopmost = -2;

    [LibraryImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool SetWindowPos(nint hwnd, nint after, int x, int y, int width, int height, uint flags);

    public const uint DwmwaWindowCornerPreference = 33;
    public const uint DwmwaBorderColor = 34;
    public const uint DwmwaColorNone = 0xFFFFFFFE;
    public const uint DwmwcpDoNotRound = 1;

    public const int WhMouseLl = 14;
    public const int WmLButtonDown = 0x0201;
    public const int WmRButtonDown = 0x0204;
    public const int WmMButtonDown = 0x0207;
    public const int WmXButtonDown = 0x020B;
    public const uint GaRoot = 2;

    public const uint WmSettingChange = 0x001A;
    public const uint SpiGetHighContrast = 0x0042;
    public const uint SpiSetHighContrast = 0x0043;
    public const uint SpiGetClientAreaAnimation = 0x1042;
    public const uint SpiSetClientAreaAnimation = 0x1043;
    public const uint HcfHighContrastOn = 0x00000001;

    public const uint SeeMaskClassName = 0x00000001;
    public const int SwShowNormal = 1;

    [StructLayout(LayoutKind.Sequential)]
    public struct Point
    {
        public int X;
        public int Y;
    }

    [StructLayout(LayoutKind.Sequential)]
    public struct Rect
    {
        public int Left;
        public int Top;
        public int Right;
        public int Bottom;
    }

    [StructLayout(LayoutKind.Sequential)]
    public struct WindowPos
    {
        public nint Hwnd;
        public nint HwndInsertAfter;
        public int X;
        public int Y;
        public int Cx;
        public int Cy;
        public uint Flags;
    }

    [StructLayout(LayoutKind.Sequential)]
    public struct MouseLowLevelHookInfo
    {
        public Point Pt;
        public uint MouseData;
        public uint Flags;
        public uint Time;
        public nuint ExtraInfo;
    }

    [StructLayout(LayoutKind.Sequential)]
    public struct HighContrastInfo
    {
        public uint Size;
        public uint Flags;
        public nint DefaultScheme;
    }

    [StructLayout(LayoutKind.Sequential)]
    public struct ShellExecuteInfo
    {
        public int Size;
        public uint Mask;
        public nint Hwnd;
        public char* Verb;
        public char* File;
        public char* Parameters;
        public char* Directory;
        public int Show;
        public nint InstApp;
        public nint IdList;
        public char* Class;
        public nint ClassKey;
        public uint HotKey;
        public nint IconOrMonitor;
        public nint Process;
    }

    /// <summary>Whether Windows' high contrast mode is on.</summary>
    public static bool IsHighContrastOn()
    {
        var info = new HighContrastInfo { Size = (uint)sizeof(HighContrastInfo) };
        return SystemParametersInfoW(SpiGetHighContrast, info.Size, ref info, 0) && (info.Flags & HcfHighContrastOn) != 0;
    }

    /// <summary>Whether Windows' animation setting, Animation effects in Settings, is on.</summary>
    public static bool AreAnimationsOn()
    {
        int on = 1;
        return !SystemParametersInfoBool(SpiGetClientAreaAnimation, 0, ref on, 0) || on != 0;
    }

    [LibraryImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool SystemParametersInfoW(uint action, uint param, ref HighContrastInfo info, uint update);

    [LibraryImport("user32.dll", EntryPoint = "SystemParametersInfoW")]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool SystemParametersInfoBool(uint action, uint param, ref int value, uint update);

    [LibraryImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool GetCursorPos(out Point point);

    [LibraryImport("user32.dll")]
    public static partial nint MonitorFromPoint(Point point, uint flags);

    [LibraryImport("shcore.dll")]
    public static partial int GetDpiForMonitor(nint monitor, int dpiType, out uint dpiX, out uint dpiY);

    [LibraryImport("user32.dll")]
    public static partial nint WindowFromPoint(Point point);

    [LibraryImport("user32.dll")]
    public static partial nint GetAncestor(nint hwnd, uint flags);

    [LibraryImport("user32.dll")]
    public static partial uint GetWindowThreadProcessId(nint hwnd, out uint processId);

    [LibraryImport("dwmapi.dll")]
    public static partial int DwmSetWindowAttribute(nint hwnd, uint attribute, ref uint value, int size);

    [LibraryImport("user32.dll", SetLastError = true)]
    public static partial nint SetWindowsHookExW(int hookId, delegate* unmanaged<int, nint, nint, nint> proc, nint module, uint threadId);

    [LibraryImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool UnhookWindowsHookEx(nint hook);

    [LibraryImport("user32.dll")]
    public static partial nint CallNextHookEx(nint hook, int code, nint wParam, nint lParam);

    [LibraryImport("kernel32.dll", StringMarshalling = StringMarshalling.Utf16)]
    public static partial nint GetModuleHandleW(string? moduleName);

    [LibraryImport("shell32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool ShellExecuteExW(ref ShellExecuteInfo info);
}
