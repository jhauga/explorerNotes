using System.Runtime.InteropServices;

namespace ExplorerNote.App;

// The documented shell interfaces that experiment A in PLAN.md used to find the active tab and start a rename. Only the
// methods called here matter, but every method is declared, in order, because COM calls go by position.

[ComImport]
[Guid("6d5140c1-7436-11ce-8034-00aa006009fa")]
[InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
internal interface IShellServiceProvider
{
    [PreserveSig]
    int QueryService(ref Guid service, ref Guid riid, out nint obj);
}

[ComImport]
[Guid("000214E2-0000-0000-C000-000000000046")]
[InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
internal interface IShellBrowser
{
    [PreserveSig] int GetWindow(out nint hwnd);
    [PreserveSig] int ContextSensitiveHelp(int enterMode);
    [PreserveSig] int InsertMenusSB(nint menuShared, nint menuWidths);
    [PreserveSig] int SetMenuSB(nint menuShared, nint oleMenu, nint activeObject);
    [PreserveSig] int RemoveMenusSB(nint menuShared);
    [PreserveSig] int SetStatusTextSB(nint statusText);
    [PreserveSig] int EnableModelessSB(int enable);
    [PreserveSig] int TranslateAcceleratorSB(nint message, ushort id);
    [PreserveSig] int BrowseObject(nint pidl, uint flags);
    [PreserveSig] int GetViewStateStream(uint mode, out nint stream);
    [PreserveSig] int GetControlWindow(uint id, out nint hwnd);
    [PreserveSig] int SendControlMsg(uint id, uint message, nint wParam, nint lParam, out nint result);
    [PreserveSig] int QueryActiveShellView(out IShellView view);
    [PreserveSig] int OnViewWindowActive(IShellView view);
    [PreserveSig] int SetToolbarItems(nint buttons, uint count, uint flags);
}

[ComImport]
[Guid("000214E3-0000-0000-C000-000000000046")]
[InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
internal interface IShellView
{
    [PreserveSig] int GetWindow(out nint hwnd);
    [PreserveSig] int ContextSensitiveHelp(int enterMode);
    [PreserveSig] int TranslateAccelerator(nint message);
    [PreserveSig] int EnableModeless(int enable);
    [PreserveSig] int UIActivate(uint state);
    [PreserveSig] int Refresh();
    [PreserveSig] int CreateViewWindow(nint previous, nint settings, nint browser, nint rect, out nint hwnd);
    [PreserveSig] int DestroyViewWindow();
    [PreserveSig] int GetCurrentInfo(nint settings);
    [PreserveSig] int AddPropertySheetPages(uint reserved, nint function, nint lParam);
    [PreserveSig] int SaveViewState();
    [PreserveSig] int SelectItem(nint pidl, uint flags);
    [PreserveSig] int GetItemObject(uint item, ref Guid riid, out nint obj);
}

[ComImport]
[Guid("cde725b0-ccc9-4519-917e-325d72fab4ce")]
[InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
internal interface IFolderView
{
    [PreserveSig] int GetCurrentViewMode(out uint mode);
    [PreserveSig] int SetCurrentViewMode(uint mode);
    [PreserveSig] int GetFolder(ref Guid riid, out nint obj);
    [PreserveSig] int Item(int index, out nint pidl);
    [PreserveSig] int ItemCount(uint flags, out int count);
    [PreserveSig] int Items(uint flags, ref Guid riid, out nint obj);
    [PreserveSig] int GetSelectionMarkedItem(out int item);
    [PreserveSig] int GetFocusedItem(out int item);
    [PreserveSig] int GetItemPosition(nint pidl, out NativeMethods.Point point);
    [PreserveSig] int GetSpacing(ref NativeMethods.Point point);
    [PreserveSig] int GetDefaultSpacing(out NativeMethods.Point point);
    [PreserveSig] int GetAutoArrange();
    [PreserveSig] int SelectItem(int item, uint flags);
    [PreserveSig] int SelectAndPositionItems(uint count, nint pidls, nint points, uint flags);
}

[StructLayout(LayoutKind.Explicit, Size = 272)]
internal struct StrRet
{
    [FieldOffset(0)]
    public uint Type;

    [FieldOffset(8)]
    public nint OleString;
}

[ComImport]
[Guid("000214E6-0000-0000-C000-000000000046")]
[InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
internal interface IShellFolder
{
    [PreserveSig] int ParseDisplayName(nint hwnd, nint bindContext, nint displayName, out uint eaten, out nint pidl, ref uint attributes);
    [PreserveSig] int EnumObjects(nint hwnd, uint flags, out nint enumerator);
    [PreserveSig] int BindToObject(nint pidl, nint bindContext, ref Guid riid, out nint obj);
    [PreserveSig] int BindToStorage(nint pidl, nint bindContext, ref Guid riid, out nint obj);
    [PreserveSig] int CompareIDs(nint lParam, nint pidl1, nint pidl2);
    [PreserveSig] int CreateViewObject(nint owner, ref Guid riid, out nint obj);
    [PreserveSig] int GetAttributesOf(uint count, nint pidls, ref uint attributes);
    [PreserveSig] int GetUIObjectOf(nint owner, uint count, nint pidls, ref Guid riid, nint reserved, out nint obj);
    [PreserveSig] int GetDisplayNameOf(nint pidl, uint flags, out StrRet name);
    [PreserveSig] int SetNameOf(nint hwnd, nint pidl, nint name, uint flags, out nint newPidl);
}

internal static partial class NativeMethods
{
    [LibraryImport("shlwapi.dll")]
    public static unsafe partial int StrRetToBufW(StrRet* value, nint pidl, char* buffer, uint size);

    [LibraryImport("ole32.dll")]
    public static partial void CoTaskMemFree(nint memory);
}
