using ExplorerNote.App;

namespace ExplorerNote.App.Tests;

/// <summary>
/// The rules for holding the note hotkey, looked at with made-up windows. The handles stand for windows; whether each
/// counts as File Explorer is given, as ExplorerHotkey works it out from the window's class and program.
/// </summary>
[TestClass]
public sealed class HotkeyHolderTests
{
    private const nint Explorer = 0x1001;
    private const nint OtherExplorer = 0x1002;
    private const nint Console = 0x2001;
    private const nint Note = 0x3001;

    private static readonly DateTime Start = new(2026, 12, 27, 4, 0, 0, DateTimeKind.Utc);

    [TestMethod]
    public void HoldsTheKeysWhenFileExplorerIsInFront()
    {
        var holder = new HotkeyHolder();

        Assert.AreEqual(HotkeyStep.Register, holder.Decide(Explorer, explorer: true, Start));
        Assert.IsFalse(holder.Registered(true, Explorer, Start));
        Assert.IsTrue(holder.Held);
        Assert.AreEqual(HotkeyStep.None, holder.Decide(Explorer, explorer: true, Start.AddSeconds(1)));
    }

    [TestMethod]
    public void LetsGoWhenAnythingElseIsInFront()
    {
        var holder = Holding();

        Assert.AreEqual(HotkeyStep.Release, holder.Decide(Console, explorer: false, Start));
        holder.Released();
        Assert.IsFalse(holder.Held);
        Assert.AreEqual(HotkeyStep.None, holder.Decide(Console, explorer: false, Start.AddSeconds(1)));
    }

    // Experiment F, way 1: a console takes the front for a moment and goes, and no event says File Explorer is back.
    // The next look, from the timer, finds File Explorer in front and holds the keys again.
    [TestMethod]
    public void HoldsAgainAtTheNextLookAfterAMissedEvent()
    {
        var holder = Holding();
        Assert.AreEqual(HotkeyStep.Release, holder.Decide(Console, explorer: false, Start));
        holder.Released();

        Assert.AreEqual(HotkeyStep.Register, holder.Decide(Explorer, explorer: true, Start.AddMilliseconds(200)));
    }

    // Experiment F, way 2: an event names a note window that never comes to the front. The look reads the window
    // really in front, File Explorer, so the keys stay held.
    [TestMethod]
    public void KeepsTheKeysWhenAnEventNamesAWindowThatIsNotInFront()
    {
        var holder = Holding();

        // The caller passes the window in front, not the window the event named.
        Assert.AreEqual(HotkeyStep.None, holder.Decide(Explorer, explorer: true, Start));
        Assert.IsTrue(holder.Held);
    }

    [TestMethod]
    public void KeepsWhatItHoldsWhileNoWindowIsInFront()
    {
        var holding = Holding();
        Assert.AreEqual(HotkeyStep.None, holding.Decide(0, explorer: false, Start));
        Assert.IsTrue(holding.Held);

        var free = new HotkeyHolder();
        Assert.AreEqual(HotkeyStep.None, free.Decide(0, explorer: false, Start));
        Assert.IsFalse(free.Held);
    }

    [TestMethod]
    public void TellsOnceWhenAnotherProgramHoldsTheCombination()
    {
        var holder = new HotkeyHolder();

        Assert.AreEqual(HotkeyStep.Register, holder.Decide(Explorer, explorer: true, Start));
        Assert.IsTrue(holder.Registered(false, Explorer, Start));
        Assert.IsTrue(holder.Taken);
        Assert.IsFalse(holder.Held);

        Assert.AreEqual(HotkeyStep.Register, holder.Decide(OtherExplorer, explorer: true, Start.AddSeconds(1)));
        Assert.IsFalse(holder.Registered(false, OtherExplorer, Start.AddSeconds(1)));
    }

    [TestMethod]
    public void TriesATakenCombinationAgainInTheSameWindowOnlyAfterAWhile()
    {
        var holder = new HotkeyHolder();
        _ = holder.Registered(false, Explorer, Start);

        Assert.AreEqual(HotkeyStep.None, holder.Decide(Explorer, explorer: true, Start.AddSeconds(1)));
        Assert.AreEqual(HotkeyStep.None, holder.Decide(Explorer, explorer: true, Start + HotkeyHolder.RetryWhenTaken - TimeSpan.FromMilliseconds(1)));
        Assert.AreEqual(HotkeyStep.Register, holder.Decide(Explorer, explorer: true, Start + HotkeyHolder.RetryWhenTaken));
    }

    [TestMethod]
    public void TriesATakenCombinationAgainAtOnceInAnotherWindow()
    {
        var holder = new HotkeyHolder();
        _ = holder.Registered(false, Explorer, Start);

        Assert.AreEqual(HotkeyStep.Register, holder.Decide(OtherExplorer, explorer: true, Start.AddMilliseconds(200)));
    }

    [TestMethod]
    public void HoldsOnceTheTakenCombinationIsFree()
    {
        var holder = new HotkeyHolder();
        _ = holder.Registered(false, Explorer, Start);

        Assert.IsFalse(holder.Registered(true, Explorer, Start + HotkeyHolder.RetryWhenTaken));
        Assert.IsTrue(holder.Held);
        Assert.IsFalse(holder.Taken);
    }

    [TestMethod]
    public void ANewCombinationIsToldAboutAgain()
    {
        var holder = new HotkeyHolder();
        Assert.IsTrue(holder.Registered(false, Explorer, Start));

        holder.Reset();

        Assert.IsFalse(holder.Taken);
        Assert.AreEqual(HotkeyStep.Register, holder.Decide(Explorer, explorer: true, Start.AddSeconds(1)));
        Assert.IsTrue(holder.Registered(false, Explorer, Start.AddSeconds(1)));
    }

    [TestMethod]
    public void ANoteWindowIsNotFileExplorer()
    {
        var holder = Holding();

        Assert.AreEqual(HotkeyStep.Release, holder.Decide(Note, explorer: false, Start));
    }

    [TestMethod]
    [DataRow("CabinetWClass", "explorer", true)]
    [DataRow("Progman", "explorer", true)]
    [DataRow("WorkerW", "Explorer", true)]
    [DataRow("#32770", "explorer", false)]
    [DataRow("OperationStatusWindow", "explorer", false)]
    [DataRow("CabinetWClass", "OtherShell", false)]
    [DataRow("ConsoleWindowClass", "rgnupdt", false)]
    [DataRow("WinUIDesktopWin32WindowClass", "ExplorerNote", false)]
    public void CountsFolderWindowsAndTheDesktopOfFileExplorerOnly(string windowClass, string program, bool expected) =>
        Assert.AreEqual(expected, HotkeyHolder.IsExplorer(windowClass, program));

    private static HotkeyHolder Holding()
    {
        var holder = new HotkeyHolder();
        _ = holder.Decide(Explorer, explorer: true, Start.AddSeconds(-1));
        _ = holder.Registered(true, Explorer, Start.AddSeconds(-1));
        return holder;
    }
}
