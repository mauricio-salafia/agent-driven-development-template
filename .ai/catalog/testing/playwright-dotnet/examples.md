# Playwright for .NET – examples

**Do: base URL, trace on failure, role locators and web-first assertions** (NUnit).

```csharp
[Parallelizable(ParallelScope.Self)]
public sealed class DraftEditorTests : PageTest
{
    public override BrowserNewContextOptions ContextOptions() =>
        new() { BaseURL = AppServer.BaseUrl };

    [SetUp]
    public Task StartTrace() => Context.Tracing.StartAsync(new()
        { Screenshots = true, Snapshots = true, Sources = true });

    [TearDown]
    public async Task SaveTraceOnFailure()
    {
        var failed = TestContext.CurrentContext.Result.Outcome.Status == TestStatus.Failed;
        await Context.Tracing.StopAsync(new()
        {
            Path = failed
                ? Path.Combine(TestContext.CurrentContext.WorkDirectory, "traces", $"{TestContext.CurrentContext.Test.Name}.zip")
                : null,
        });
    }

    [Test]
    public async Task S1_AC2_SavingADraft_ShowsConfirmation()
    {
        await Page.GotoAsync("/drafts/new?template=blank");

        await Page.GetByLabel("Title").FillAsync("Quarterly report");
        await Page.GetByRole(AriaRole.Button, new() { Name = "Save" }).ClickAsync();

        await Expect(Page.GetByRole(AriaRole.Status)).ToHaveTextAsync("Saved");
        await Expect(Page).ToHaveURLAsync(new Regex("/drafts/\\d+$"));
    }
}
```

**Don't:**

```csharp
await Page.Locator("div.main > form > button:nth-child(3)").ClickAsync();
await Page.WaitForTimeoutAsync(2000);
Assert.That(await Page.Locator("#status").TextContentAsync(), Is.EqualTo("Saved"));
```
