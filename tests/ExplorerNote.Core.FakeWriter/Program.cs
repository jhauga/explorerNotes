// Starts a real save of a note and stops partway through writing the new text, prints "stalled", then waits to be
// ended. A test ends this process at that point to prove an interrupted save leaves the old note whole.
// Arguments: the note's path, and how many characters of new text to save.

using System.Globalization;
using ExplorerNote.Core;

if (args.Length != 2)
{
    return 2;
}

string text = new('n', int.Parse(args[1], CultureInfo.InvariantCulture));
NoteFile.Save(args[0], text, stream => new StallingStream(stream, stallAfter: 4096));
return 1;

/// <summary>Writes up to a set number of bytes, makes sure they are on disk, then never returns.</summary>
internal sealed class StallingStream(Stream inner, int stallAfter) : Stream
{
    private long _written;

    public override bool CanRead => false;

    public override bool CanSeek => false;

    public override bool CanWrite => true;

    public override long Length => inner.Length;

    public override long Position
    {
        get => inner.Position;
        set => throw new NotSupportedException();
    }

    public override void Write(byte[] buffer, int offset, int count) => Write(buffer.AsSpan(offset, count));

    public override void Write(ReadOnlySpan<byte> buffer)
    {
        int allowed = (int)Math.Min(buffer.Length, stallAfter - _written);
        inner.Write(buffer[..allowed]);
        _written += allowed;
        if (allowed < buffer.Length)
        {
            if (inner is FileStream file)
            {
                file.Flush(flushToDisk: true);
            }

            Console.Out.WriteLine("stalled");
            Console.Out.Flush();
            Thread.Sleep(Timeout.Infinite);
        }
    }

    public override void Flush() => inner.Flush();

    public override int Read(byte[] buffer, int offset, int count) => throw new NotSupportedException();

    public override long Seek(long offset, SeekOrigin origin) => throw new NotSupportedException();

    public override void SetLength(long value) => throw new NotSupportedException();
}
