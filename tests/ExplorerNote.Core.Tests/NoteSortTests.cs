namespace ExplorerNote.Core.Tests;

[TestClass]
public sealed class NoteSortTests
{
    // The order a real File Explorer window showed in experiment C of PLAN.md, sorted by name, ascending.
    private static readonly string[] ExplorerOrder =
    [
        "!bang.txt",
        "# spaced hash.txt",
        "#2 second hash.txt",
        "#hash note.txt",
        "(paren.txt",
        ".dot.txt",
        "@at.txt",
        "[bracket.txt",
        "_underscore.txt",
        "1digit.txt",
        "9digit.txt",
        "10digit.txt",
        "apple.txt",
        "lower.txt",
        "Upper.txt",
        "Zebra.txt",
    ];

    [TestMethod]
    public void SortsLikeFileExplorer()
    {
        string[] shuffled = [.. ExplorerOrder.Where((_, i) => i % 2 == 1).Reverse(), .. ExplorerOrder.Where((_, i) => i % 2 == 0)];
        CollectionAssert.AreEquivalent(ExplorerOrder, shuffled);
        CollectionAssert.AreNotEqual(ExplorerOrder, shuffled);

        string[] sorted = [.. shuffled.Order(NoteSort.Comparer)];

        CollectionAssert.AreEqual(ExplorerOrder, sorted);
    }

    [TestMethod]
    public void BangSortsBeforeHash()
    {
        Assert.IsLessThan(0, NoteSort.Compare("!bang", "#hash"));
    }

    [TestMethod]
    [DataRow("(paren")]
    [DataRow(".dot")]
    [DataRow("@at")]
    [DataRow("[bracket")]
    [DataRow("_underscore")]
    [DataRow("1digit")]
    [DataRow("apple")]
    [DataRow("Zebra")]
    public void HashSortsBeforeEveryOtherTestedStart(string other)
    {
        Assert.IsLessThan(0, NoteSort.Compare("#hash", other));
    }

    [TestMethod]
    public void DigitsSortAsNumbers()
    {
        Assert.IsLessThan(0, NoteSort.Compare("#9 notes", "#10 notes"));
    }
}
