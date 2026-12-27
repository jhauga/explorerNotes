using System.Diagnostics;
using System.Text;

namespace ExplorerNote.Core.Tests;

[TestClass]
public sealed class InterruptedSaveTests
{
    private static readonly string FakeWriter = Path.Join(AppContext.BaseDirectory, "ExplorerNote.Core.FakeWriter.exe");

    [TestMethod]
    public async Task SaveEndedPartwayLeavesTheOldNoteWholeAndTheNextOpenCleansUp()
    {
        using var scratch = new Scratch();
        const string before = "Milk\r\nEggs\r\n";
        string path = scratch.Write("#Groceries.xnote", before);
        byte[] beforeBytes = File.ReadAllBytes(path);
        string temp = NoteFile.TempPathFor(path);

        var start = new ProcessStartInfo(FakeWriter)
        {
            RedirectStandardOutput = true,
            UseShellExecute = false,
            CreateNoWindow = true,
            StandardOutputEncoding = Encoding.UTF8,
        };
        start.ArgumentList.Add(path);
        start.ArgumentList.Add("200000");
        using Process process = Process.Start(start)!;
        try
        {
            string? line = await process.StandardOutput.ReadLineAsync().WaitAsync(TimeSpan.FromSeconds(30));

            Assert.AreEqual("stalled", line);
            Assert.IsTrue(File.Exists(temp), "The save should be partway through its temporary file.");
            Assert.AreEqual(4096, new FileInfo(temp).Length);
        }
        finally
        {
            process.Kill(entireProcessTree: true);
            await process.WaitForExitAsync();
        }

        CollectionAssert.AreEqual(beforeBytes, File.ReadAllBytes(path));
        Assert.IsTrue(File.Exists(temp), "Ending the process leaves its temporary file behind.");

        NoteResult<NoteContent> read = NoteFile.Read(path);

        Assert.AreEqual(before, read.Value!.Text);
        Assert.IsFalse(File.Exists(temp), "The next open removes the leftover temporary file.");
        Assert.AreEqual("#Groceries.xnote", scratch.Listing());
    }
}
