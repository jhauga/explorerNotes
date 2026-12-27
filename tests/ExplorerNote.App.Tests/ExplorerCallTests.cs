using System.Diagnostics;
using ExplorerNote.App;

namespace ExplorerNote.App.Tests;

/// <summary>
/// The time limit on calls into File Explorer, with stand-in calls that answer, hang, or fail. The tests share the one
/// thread kept for those calls, and some hold it up on purpose, so they run one after another.
/// </summary>
[TestClass]
[DoNotParallelize]
public sealed class ExplorerCallTests
{
    private static readonly int[] InOrder = [1, 2, 3, 4, 5];

    [TestMethod]
    public async Task ACallThatAnswersGivesItsResult()
    {
        ExplorerAnswer<int> answer = await ExplorerCall.RunAsync(() => 42, TimeSpan.FromSeconds(2));

        Assert.IsTrue(answer.Answered);
        Assert.AreEqual(42, answer.Value);
        Assert.IsNull(answer.Error);
    }

    [TestMethod]
    public async Task ACallThatDoesNotAnswerIsLeftAfterTheTimeLimit()
    {
        using var release = new ManualResetEventSlim(false);
        var waited = Stopwatch.StartNew();

        ExplorerAnswer<int> answer = await ExplorerCall.RunAsync(
            () =>
            {
                release.Wait(TimeSpan.FromSeconds(10));
                return 1;
            },
            TimeSpan.FromMilliseconds(200));
        waited.Stop();
        release.Set();

        Assert.IsFalse(answer.Answered);
        Assert.IsTrue(waited.Elapsed < TimeSpan.FromSeconds(5), $"waited {waited.Elapsed}");
    }

    [TestMethod]
    public async Task ACallThatFailsGivesItsError()
    {
        ExplorerAnswer<int> answer = await ExplorerCall.RunAsync<int>(() => throw new InvalidOperationException("No view."), TimeSpan.FromSeconds(2));

        Assert.IsTrue(answer.Answered);
        Assert.IsInstanceOfType<InvalidOperationException>(answer.Error);
    }

    // The call runs on the thread kept for File Explorer calls, in a single-threaded apartment, never on the caller's
    // own thread, which in the app is the one that runs the windows.
    [TestMethod]
    public async Task TheCallRunsOnAThreadOfItsOwnInASingleThreadedApartment()
    {
        ExplorerAnswer<(string? Name, ApartmentState Apartment)> answer = await ExplorerCall.RunAsync(
            () => (Thread.CurrentThread.Name, Thread.CurrentThread.GetApartmentState()),
            TimeSpan.FromSeconds(2));

        Assert.AreEqual("File Explorer calls", answer.Value.Name);
        Assert.AreEqual(ApartmentState.STA, answer.Value.Apartment);
    }

    [TestMethod]
    public void AThreadOfItsOwnRunsCallsInOrder()
    {
        var thread = new ExplorerThread();
        var order = new List<int>();

        Task[] calls = [.. Enumerable.Range(1, 5).Select(i => thread.Run(() => { lock (order) { order.Add(i); } return i; }))];
        Assert.IsTrue(Task.WaitAll(calls, TimeSpan.FromSeconds(5)));

        CollectionAssert.AreEqual(InOrder, order);
        thread.Retire();
    }

    // A File Explorer that does not answer holds up the thread its call is on; the next call still answers.
    [TestMethod]
    public async Task AfterACallThatDoesNotAnswerTheNextCallStillDoes()
    {
        using var release = new ManualResetEventSlim(false);
        ExplorerAnswer<int> held = await ExplorerCall.RunAsync(
            () =>
            {
                release.Wait(TimeSpan.FromSeconds(10));
                return 1;
            },
            TimeSpan.FromMilliseconds(200));

        ExplorerAnswer<int> next = await ExplorerCall.RunAsync(() => 2, TimeSpan.FromSeconds(2));
        release.Set();

        Assert.IsFalse(held.Answered);
        Assert.IsTrue(next.Answered);
        Assert.AreEqual(2, next.Value);
    }
}
