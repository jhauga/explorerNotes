using System.Security.AccessControl;
using System.Security.Principal;
using System.Text;

namespace ExplorerNote.Core.Tests;

[TestClass]
public sealed class NoteFileTests
{
    private static readonly UTF8Encoding Utf8 = new(false);

    [TestMethod]
    public void CreateMakesAnEmptyNote()
    {
        using var scratch = new Scratch();

        NoteResult<string> result = NoteFile.Create(scratch.Folder, "Groceries", "#");

        Assert.IsTrue(result.Succeeded, result.Reason);
        Assert.AreEqual(scratch.PathOf("#Groceries.xnote"), result.Value);
        Assert.AreEqual(0, new FileInfo(result.Value!).Length);
    }

    [TestMethod]
    public void CreateWithNoTitleUsesNewNote()
    {
        using var scratch = new Scratch();

        NoteResult<string> result = NoteFile.Create(scratch.Folder, string.Empty, "#");

        Assert.AreEqual(scratch.PathOf("#New Note.xnote"), result.Value);
    }

    [TestMethod]
    public void CreateNeverTouchesAnExistingFile()
    {
        using var scratch = new Scratch();
        string first = scratch.Write("#Groceries.xnote", "keep me");
        string second = scratch.Write("#Groceries (2).xnote", "keep me too");

        NoteResult<string> result = NoteFile.Create(scratch.Folder, "Groceries", "#");

        Assert.AreEqual(scratch.PathOf("#Groceries (3).xnote"), result.Value);
        Assert.AreEqual("keep me", File.ReadAllText(first));
        Assert.AreEqual("keep me too", File.ReadAllText(second));
    }

    [TestMethod]
    public void CreateSkipsANameAFolderHolds()
    {
        using var scratch = new Scratch();
        Directory.CreateDirectory(scratch.PathOf("#Groceries.xnote"));

        NoteResult<string> result = NoteFile.Create(scratch.Folder, "Groceries", "#");

        Assert.AreEqual(scratch.PathOf("#Groceries (2).xnote"), result.Value);
    }

    [TestMethod]
    public void CreateInAMissingFolderSaysWhy()
    {
        using var scratch = new Scratch();

        NoteResult<string> result = NoteFile.Create(scratch.PathOf("gone"), "Groceries", "#");

        Assert.AreEqual(NoteError.FolderNotFound, result.Error);
        Assert.IsFalse(string.IsNullOrWhiteSpace(result.Reason));
    }

    [TestMethod]
    public void SaveWritesUtf8WithoutByteOrderMarkAndWithCrlf()
    {
        using var scratch = new Scratch();
        string path = scratch.Write("#Lines.xnote", "old");

        NoteResult result = NoteFile.Save(path, "one\ntwo\rthree\r\nfour");

        Assert.IsTrue(result.Succeeded, result.Reason);
        CollectionAssert.AreEqual(Utf8.GetBytes("one\r\ntwo\r\nthree\r\nfour"), File.ReadAllBytes(path));
    }

    [TestMethod]
    public void AccentsAndEmojiComeBackByteForByte()
    {
        using var scratch = new Scratch();
        string path = scratch.Write("#Café.xnote", string.Empty);
        const string text = "Café, naïve, résumé, Zürich, ½\r\nCake 🍰, party 🎉, family 👩‍👩‍👧, flag 🇨🇦\r\n日本語のメモ\r\n";

        NoteResult saved = NoteFile.Save(path, text);
        NoteResult<NoteContent> read = NoteFile.Read(path);

        Assert.IsTrue(saved.Succeeded, saved.Reason);
        CollectionAssert.AreEqual(Utf8.GetBytes(text), File.ReadAllBytes(path));
        Assert.AreEqual(NoteContentIssue.None, read.Value!.Issue);
        Assert.AreEqual(text, read.Value.Text);
    }

    [TestMethod]
    public void SaveLeavesNoTemporaryFileAndTheNoteVisible()
    {
        using var scratch = new Scratch();
        string path = scratch.Write("#Groceries.xnote", "Milk");

        NoteResult result = NoteFile.Save(path, "Milk\r\nEggs");

        Assert.IsTrue(result.Succeeded, result.Reason);
        Assert.AreEqual("#Groceries.xnote", scratch.Listing());
        Assert.IsFalse(File.GetAttributes(path).HasFlag(FileAttributes.Hidden));
        Assert.AreEqual("Milk\r\nEggs", File.ReadAllText(path));
    }

    [TestMethod]
    public void SaveThatFailsPartwayLeavesTheOldNoteWholeAndNoTemporaryFile()
    {
        using var scratch = new Scratch();
        byte[] before = Utf8.GetBytes("Milk\r\nEggs\r\n");
        string path = scratch.Write("#Groceries.xnote", before);

        NoteResult result = NoteFile.Save(path, new string('n', 100_000), stream => new FailingStream(stream, failAfter: 4096));

        Assert.IsFalse(result.Succeeded);
        Assert.IsFalse(string.IsNullOrWhiteSpace(result.Reason));
        CollectionAssert.AreEqual(before, File.ReadAllBytes(path));
        Assert.AreEqual("#Groceries.xnote", scratch.Listing());
    }

    [TestMethod]
    public void SaveWhenTheNoteVanishesMidwayStillPutsTheTextInPlace()
    {
        using var scratch = new Scratch();
        string path = scratch.Write("#Groceries.xnote", "Milk");

        NoteResult result = NoteFile.Save(path, "Milk\r\nEggs", stream =>
        {
            File.Delete(path);
            return stream;
        });

        Assert.IsTrue(result.Succeeded, result.Reason);
        Assert.AreEqual("Milk\r\nEggs", File.ReadAllText(path));
        Assert.IsFalse(File.GetAttributes(path).HasFlag(FileAttributes.Hidden));
        Assert.AreEqual("#Groceries.xnote", scratch.Listing());
    }

    [TestMethod]
    public void SaveRecreatesANoteDeletedWhileOpen()
    {
        using var scratch = new Scratch();
        string path = scratch.PathOf("#Groceries.xnote");

        NoteResult result = NoteFile.Save(path, "Milk");

        Assert.IsTrue(result.Succeeded, result.Reason);
        Assert.AreEqual("Milk", File.ReadAllText(path));
    }

    [TestMethod]
    public void SaveRefusesAReadOnlyNoteAndSaysWhy()
    {
        using var scratch = new Scratch();
        string path = scratch.Write("#Groceries.xnote", "Milk");
        File.SetAttributes(path, FileAttributes.ReadOnly);

        NoteResult result = NoteFile.Save(path, "Changed");

        Assert.AreEqual(NoteError.NoteReadOnly, result.Error);
        Assert.Contains("read-only", result.Reason);
        Assert.AreEqual("Milk", File.ReadAllText(path));
        Assert.AreEqual("#Groceries.xnote", scratch.Listing());
    }

    [TestMethod]
    public void SaveIntoAFolderThatCannotBeWrittenToKeepsTheNoteAndSaysWhy()
    {
        using var scratch = new Scratch();
        string path = scratch.Write("#Groceries.xnote", "Milk");
        var folder = new DirectoryInfo(scratch.Folder);
        var deny = new FileSystemAccessRule(
            WindowsIdentity.GetCurrent().User!,
            FileSystemRights.CreateFiles | FileSystemRights.CreateDirectories,
            AccessControlType.Deny);
        DirectorySecurity security = folder.GetAccessControl();
        security.AddAccessRule(deny);
        folder.SetAccessControl(security);
        try
        {
            NoteResult result = NoteFile.Save(path, "Changed");

            Assert.AreEqual(NoteError.AccessDenied, result.Error);
            Assert.IsFalse(string.IsNullOrWhiteSpace(result.Reason));
            Assert.AreEqual("Milk", File.ReadAllText(path));
            Assert.AreEqual("#Groceries.xnote", scratch.Listing());
        }
        finally
        {
            security.RemoveAccessRule(deny);
            folder.SetAccessControl(security);
        }
    }

    [TestMethod]
    public void SaveReplacesItsOwnLeftoverTemporaryFile()
    {
        using var scratch = new Scratch();
        string path = scratch.Write("#Groceries.xnote", "Milk");
        string temp = scratch.Write("~#Groceries.xnote.tmp", "half a save");
        File.SetAttributes(temp, FileAttributes.Hidden);

        NoteResult result = NoteFile.Save(path, "Milk\r\nEggs");

        Assert.IsTrue(result.Succeeded, result.Reason);
        Assert.AreEqual("Milk\r\nEggs", File.ReadAllText(path));
        Assert.AreEqual("#Groceries.xnote", scratch.Listing());
    }

    [TestMethod]
    public void SaveLeavesSomeoneElsesFileAloneAndSaysWhy()
    {
        using var scratch = new Scratch();
        string path = scratch.Write("#Groceries.xnote", "Milk");
        string theirs = scratch.Write("~#Groceries.xnote.tmp", "not ours");

        NoteResult result = NoteFile.Save(path, "Changed");

        Assert.AreEqual(NoteError.InTheWay, result.Error);
        Assert.Contains("~#Groceries.xnote.tmp", result.Reason);
        Assert.AreEqual("not ours", File.ReadAllText(theirs));
        Assert.AreEqual("Milk", File.ReadAllText(path));
    }

    [TestMethod]
    public void ReadDropsAByteOrderMark()
    {
        using var scratch = new Scratch();
        string path = scratch.Write("#Marked.xnote", [0xEF, 0xBB, 0xBF, .. Utf8.GetBytes("Hello")]);

        NoteResult<NoteContent> result = NoteFile.Read(path);

        Assert.AreEqual("Hello", result.Value!.Text);
        Assert.AreEqual(NoteContentIssue.None, result.Value.Issue);
    }

    [TestMethod]
    public void ReadOfTextThatIsNotUtf8WarnsAndChangesNothing()
    {
        using var scratch = new Scratch();
        byte[] bytes = [0x48, 0xFF, 0x49];
        string path = scratch.Write("#Odd.xnote", bytes);

        NoteResult<NoteContent> result = NoteFile.Read(path);

        Assert.IsTrue(result.Succeeded, result.Reason);
        Assert.AreEqual(NoteContentIssue.NotUtf8, result.Value!.Issue);
        Assert.AreEqual("H�I", result.Value.Text);
        Assert.IsFalse(string.IsNullOrWhiteSpace(result.Value.Warning));
        CollectionAssert.AreEqual(bytes, File.ReadAllBytes(path));
    }

    [TestMethod]
    public void ReadOfAVeryLargeFileReadsNothing()
    {
        using var scratch = new Scratch();
        string path = scratch.Write("#Huge.xnote", new byte[NoteFile.MaxBytes + 1]);

        NoteResult<NoteContent> result = NoteFile.Read(path);

        Assert.IsTrue(result.Succeeded, result.Reason);
        Assert.AreEqual(NoteContentIssue.TooLarge, result.Value!.Issue);
        Assert.AreEqual(string.Empty, result.Value.Text);
    }

    [TestMethod]
    public void ReadOfAMissingNoteSaysWhy()
    {
        using var scratch = new Scratch();

        NoteResult<NoteContent> result = NoteFile.Read(scratch.PathOf("#Gone.xnote"));

        Assert.AreEqual(NoteError.NoteNotFound, result.Error);
        Assert.IsFalse(string.IsNullOrWhiteSpace(result.Reason));
    }

    [TestMethod]
    public void ReadWorksWhileAnotherProgramHasTheNoteOpenForWriting()
    {
        using var scratch = new Scratch();
        string path = scratch.Write("#Shared.xnote", "Milk");
        using var other = new FileStream(path, FileMode.Open, FileAccess.ReadWrite, FileShare.ReadWrite);

        NoteResult<NoteContent> result = NoteFile.Read(path);

        Assert.AreEqual("Milk", result.Value!.Text);
    }

    [TestMethod]
    public void RenameOntoATakenNameIsRefused()
    {
        using var scratch = new Scratch();
        string groceries = scratch.Write("#Groceries.xnote", "Milk");
        string shopping = scratch.Write("#Shopping.xnote", "Shoes");

        NoteResult<string> result = NoteFile.Rename(groceries, "Shopping", "#");

        Assert.AreEqual(NoteError.NameTaken, result.Error);
        Assert.Contains("#Shopping", result.Reason);
        Assert.AreEqual("Milk", File.ReadAllText(groceries));
        Assert.AreEqual("Shoes", File.ReadAllText(shopping));
    }

    [TestMethod]
    public void RenameOfUpperAndLowerCaseOnlySucceeds()
    {
        using var scratch = new Scratch();
        string path = scratch.Write("#groceries.xnote", "Milk");

        NoteResult<string> result = NoteFile.Rename(path, "Groceries", "#");

        Assert.IsTrue(result.Succeeded, result.Reason);
        Assert.AreEqual(scratch.PathOf("#Groceries.xnote"), result.Value);
        Assert.AreEqual("#Groceries.xnote", scratch.Listing());
        Assert.AreEqual("Milk", File.ReadAllText(result.Value!));
    }

    [TestMethod]
    public void RenameKeepsThePrefixAndTheExtension()
    {
        using var scratch = new Scratch();
        string path = scratch.Write("#Old.xnote", "Milk");

        NoteResult<string> result = NoteFile.Rename(path, "NOTE: text", "#");

        Assert.AreEqual(scratch.PathOf("#NOTE - text.xnote"), result.Value);
        Assert.AreEqual("#NOTE - text.xnote", scratch.Listing());
    }

    [TestMethod]
    public void RenameToTheSameNameChangesNothing()
    {
        using var scratch = new Scratch();
        string path = scratch.Write("#Groceries.xnote", "Milk");

        NoteResult<string> result = NoteFile.Rename(path, "Groceries", "#");

        Assert.IsTrue(result.Succeeded, result.Reason);
        Assert.AreEqual(path, result.Value);
    }

    [TestMethod]
    public void RenameThatMayNumberGetsTheNextFreeNumber()
    {
        using var scratch = new Scratch();
        string path = scratch.Write("#Old.xnote", "Milk");
        scratch.Write("#Groceries.xnote", "Eggs");

        NoteResult<string> result = NoteFile.Rename(path, "Groceries", "#", NameConflict.Number);

        Assert.AreEqual(scratch.PathOf("#Groceries (2).xnote"), result.Value);
        Assert.AreEqual("Eggs", File.ReadAllText(scratch.PathOf("#Groceries.xnote")));
    }

    [TestMethod]
    public void RenameOfAMissingNoteSaysWhy()
    {
        using var scratch = new Scratch();

        NoteResult<string> result = NoteFile.Rename(scratch.PathOf("#Gone.xnote"), "Groceries", "#");

        Assert.AreEqual(NoteError.NoteNotFound, result.Error);
    }

    [TestMethod]
    public void PrefixReturnsAfterARenameInFileExplorer()
    {
        using var scratch = new Scratch();
        string path = scratch.Write("Groceries.xnote", "Milk");

        NoteResult<string> result = NoteFile.AddPrefix(path, "#");

        Assert.AreEqual(scratch.PathOf("#Groceries.xnote"), result.Value);
    }

    [TestMethod]
    public void PrefixReturnsWithANumberWhenTheNameIsTaken()
    {
        using var scratch = new Scratch();
        scratch.Write("#Groceries.xnote", "Eggs");
        string path = scratch.Write("Groceries.xnote", "Milk");

        NoteResult<string> result = NoteFile.AddPrefix(path, "#");

        Assert.AreEqual(scratch.PathOf("#Groceries (2).xnote"), result.Value);
        Assert.AreEqual("Eggs", File.ReadAllText(scratch.PathOf("#Groceries.xnote")));
    }

    [TestMethod]
    public void PrefixIsNotAddedTwice()
    {
        using var scratch = new Scratch();
        string path = scratch.Write("#Groceries.xnote", "Milk");

        NoteResult<string> result = NoteFile.AddPrefix(path, "#");

        Assert.AreEqual(path, result.Value);
    }

    /// <summary>Writes up to a set number of bytes, then fails the way a full disk or a pulled drive would.</summary>
    private sealed class FailingStream(Stream inner, int failAfter) : Stream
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
            int allowed = (int)Math.Min(buffer.Length, failAfter - _written);
            inner.Write(buffer[..allowed]);
            _written += allowed;
            if (allowed < buffer.Length)
            {
                throw new IOException("The device stopped responding.");
            }
        }

        public override void Flush() => inner.Flush();

        public override int Read(byte[] buffer, int offset, int count) => throw new NotSupportedException();

        public override long Seek(long offset, SeekOrigin origin) => throw new NotSupportedException();

        public override void SetLength(long value) => throw new NotSupportedException();
    }
}
