using Microsoft.UI.Input;
using Microsoft.UI.Xaml.Controls;

namespace ExplorerNote.App;

/// <summary>The note's paper. Its edges, around the text, are where the note is picked up and moved.</summary>
public sealed partial class NotePaper : Grid
{
    public NotePaper()
    {
        ProtectedCursor = InputSystemCursor.Create(InputSystemCursorShape.SizeAll);
    }
}

/// <summary>The corner of the paper that resizes the note.</summary>
public sealed partial class ResizeGrip : Grid
{
    public ResizeGrip()
    {
        ProtectedCursor = InputSystemCursor.Create(InputSystemCursorShape.SizeNorthwestSoutheast);
    }
}
