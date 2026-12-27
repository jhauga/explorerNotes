using System.Runtime.InteropServices;

namespace ExplorerNote.App;

/// <summary>
/// A hidden window that receives the hotkey and the tray icon's messages. It is a normal top-level window that is never
/// shown, rather than a message-only window, because the tray menu needs a window that can come to the front and
/// because only top-level windows hear that the taskbar was recreated.
/// </summary>
internal sealed unsafe class HostWindow : IDisposable
{
    private const string WindowClass = "ExplorerNote.Host";
    private static HostWindow? s_instance;

    public HostWindow()
    {
        s_instance = this;
        nint module = NativeMethods.GetModuleHandleW(null);
        fixed (char* name = WindowClass)
        {
            var windowClass = new NativeMethods.WindowClassEx
            {
                Size = (uint)sizeof(NativeMethods.WindowClassEx),
                WndProc = &OnMessage,
                Instance = module,
                ClassName = name,
            };
            _ = NativeMethods.RegisterClassExW(&windowClass);
            Handle = NativeMethods.CreateWindowExW(0, name, name, NativeMethods.WsPopup, 0, 0, 0, 0, 0, 0, module, 0);
        }
    }

    /// <summary>A message for this window. Return true when it was handled.</summary>
    public delegate bool MessageHandler(uint message, nint wParam, nint lParam);

    public event MessageHandler? Message;

    public nint Handle { get; }

    public void Dispose()
    {
        _ = NativeMethods.DestroyWindow(Handle);
        if (s_instance == this)
        {
            s_instance = null;
        }
    }

    [UnmanagedCallersOnly]
    private static nint OnMessage(nint hwnd, uint message, nint wParam, nint lParam)
    {
        try
        {
            MessageHandler? handlers = s_instance?.Message;
            if (handlers is not null)
            {
                foreach (MessageHandler handler in handlers.GetInvocationList().Cast<MessageHandler>())
                {
                    if (handler(message, wParam, lParam))
                    {
                        return 0;
                    }
                }
            }
        }
        catch (Exception ex) when (ex is not OutOfMemoryException)
        {
            // An error must not cross back into Windows from here. It is logged in debug builds.
            DebugLog.Write("host window message failed: " + ex);
        }

        return NativeMethods.DefWindowProcW(hwnd, message, wParam, lParam);
    }
}
