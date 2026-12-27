using System.Text;

namespace ExplorerNote.Core.Tests;

[TestClass]
public sealed class NoteNameTests
{
    private const string Folder = @"C:\Notes";

    [TestMethod]
    [DataRow("NOTE: text", "NOTE - text")]
    [DataRow("Time: 10:30", "Time - 10 - 30")]
    [DataRow("Groceries:", "Groceries")]
    [DataRow("Groceries :: ", "Groceries")]
    [DataRow(@"a/b\c|d", "a-b-c-d")]
    [DataRow("say \"hi\"", "say 'hi'")]
    [DataRow("<draft>", "(draft)")]
    [DataRow("Why? Because*", "Why Because")]
    [DataRow("  lots   of   space  ", "lots of space")]
    [DataRow("..dots..", "dots")]
    [DataRow("tab\there", "tab here")]
    [DataRow("line\r\nbreak", "line break")]
    [DataRow("Café 🍰", "Café 🍰")]
    public void CleanTitleReplacesWhatWindowsRefuses(string title, string expected)
    {
        Assert.AreEqual(expected, NoteName.CleanTitle(title));
    }

    [TestMethod]
    [DataRow("")]
    [DataRow("   ")]
    [DataRow(" . . ")]
    [DataRow(":")]
    [DataRow("?*")]
    public void EmptyTitleBecomesNewNote(string title)
    {
        Assert.AreEqual("New Note", NoteName.CleanTitle(title));
    }

    [TestMethod]
    [DataRow("NOTE: text", "#", "#NOTE - text.xnote")]
    [DataRow("Groceries", "#", "#Groceries.xnote")]
    [DataRow("#Groceries", "#", "#Groceries.xnote")]
    [DataRow("Groceries", "", "Groceries.xnote")]
    [DataRow("Groceries", "# ", "# Groceries.xnote")]
    [DataRow("#Groceries", "# ", "#Groceries.xnote")]
    [DataRow("Groceries", "!", "!Groceries.xnote")]
    [DataRow("", "#", "#New Note.xnote")]
    public void FileNameAddsPrefixOnceAndExtension(string title, string prefix, string expected)
    {
        Assert.AreEqual(expected, NoteName.FileNameFor(Folder, title, prefix));
    }

    [TestMethod]
    [DataRow("CON", "CON_.xnote")]
    [DataRow("com1", "com1_.xnote")]
    [DataRow("Nul", "Nul_.xnote")]
    [DataRow("PRN", "PRN_.xnote")]
    [DataRow("aux", "aux_.xnote")]
    [DataRow("LPT9", "LPT9_.xnote")]
    [DataRow("COM\u00B9", "COM\u00B9_.xnote")]
    [DataRow("CON.notes", "CON_.notes.xnote")]
    [DataRow("COM0", "COM0.xnote")]
    [DataRow("CONSOLE", "CONSOLE.xnote")]
    public void DeviceNamesAreMadeSafeWithEmptyPrefix(string title, string expected)
    {
        Assert.AreEqual(expected, NoteName.FileNameFor(Folder, title, string.Empty));
    }

    [TestMethod]
    [DataRow("CON")]
    [DataRow("com1")]
    [DataRow("Nul")]
    public void DeviceNamesNeedNothingWithDefaultPrefix(string title)
    {
        Assert.AreEqual("#" + title + ".xnote", NoteName.FileNameFor(Folder, title, "#"));
    }

    [TestMethod]
    public void NumberedNamesForTakenNames()
    {
        Assert.AreEqual("#Groceries (2).xnote", NoteName.FileNameFor(Folder, "Groceries", "#", 2));
        Assert.AreEqual("#Groceries (3).xnote", NoteName.FileNameFor(Folder, "Groceries", "#", 3));
    }

    [TestMethod]
    public void LongTitleIsShortenedFromTheEndToFitThePath()
    {
        string folder = @"C:\" + new string('f', 196);
        string? name = NoteName.FileNameFor(folder, new string('t', 100) + "END", "#");

        Assert.IsNotNull(name);
        Assert.StartsWith("#ttt", name);
        Assert.EndsWith("t.xnote", name);
        Assert.AreEqual(NoteName.MaxPathLength, Path.Join(folder, "~" + name + ".tmp").Length);
    }

    [TestMethod]
    public void LongTitleWithNumberStillFits()
    {
        string folder = @"C:\" + new string('f', 196);
        string? name = NoteName.FileNameFor(folder, new string('t', 100), "#", 12);

        Assert.IsNotNull(name);
        Assert.EndsWith(" (12).xnote", name);
        Assert.IsLessThanOrEqualTo(NoteName.MaxPathLength, Path.Join(folder, "~" + name + ".tmp").Length);
    }

    [TestMethod]
    public void ShorteningNeverSplitsAnEmoji()
    {
        var strict = new UTF8Encoding(false, throwOnInvalidBytes: true);
        string folder = @"C:\" + new string('f', 196);
        for (int lead = 40; lead < 50; lead++)
        {
            string? name = NoteName.FileNameFor(folder, new string('t', lead) + string.Concat(Enumerable.Repeat("🍰", 20)), "#");

            Assert.IsNotNull(name);
            _ = strict.GetBytes(name);
        }
    }

    [TestMethod]
    public void LongTitleIsShortenedToTheLongestSingleName()
    {
        string? name = NoteName.FileNameFor(@"C:\", new string('t', 400), "#");

        Assert.IsNotNull(name);
        Assert.AreEqual(NoteName.MaxComponentLength, ("~" + name + ".tmp").Length);
    }

    [TestMethod]
    public void FolderTooLongForAnyNameGivesNoName()
    {
        Assert.IsNull(NoteName.FileNameFor(@"C:\" + new string('f', 250), "Groceries", "#"));
    }

    [TestMethod]
    [DataRow("#Title.xnote", "#", "Title")]
    [DataRow("Title.xnote", "#", "Title")]
    [DataRow("#.xnote", "#", "#")]
    [DataRow("#Title.XNOTE", "#", "Title")]
    [DataRow("# spaced hash.xnote", "#", "spaced hash")]
    [DataRow("#Groceries.xnote", "# ", "Groceries")]
    [DataRow("# Groceries.xnote", "# ", "Groceries")]
    [DataRow("#Groceries.xnote", "", "#Groceries")]
    [DataRow(@"C:\Notes\#Title.xnote", "#", "Title")]
    [DataRow("Readme.txt", "#", "Readme.txt")]
    public void TitleReadBackFromFileName(string fileName, string prefix, string expected)
    {
        Assert.AreEqual(expected, NoteName.TitleFromFileName(fileName, prefix));
    }

    [TestMethod]
    [DataRow("#", true)]
    [DataRow("", true)]
    [DataRow("# ", true)]
    [DataRow("!", true)]
    [DataRow("📌", true)]
    [DataRow(":", false)]
    [DataRow("a/b", false)]
    [DataRow("\t", false)]
    [DataRow("#################", false)]
    public void PrefixMayHoldOnlyWhatWindowsAllows(string prefix, bool valid)
    {
        Assert.AreEqual(valid, NoteName.IsValidPrefix(prefix));
    }

    [TestMethod]
    [DataRow("#Groceries.xnote", true)]
    [DataRow("Groceries.XNote", true)]
    [DataRow("Groceries.txt", false)]
    [DataRow("Groceries.xnote.txt", false)]
    public void ExtensionMakesANote(string name, bool isNote)
    {
        Assert.AreEqual(isNote, NoteName.IsNoteFile(name));
    }
}
