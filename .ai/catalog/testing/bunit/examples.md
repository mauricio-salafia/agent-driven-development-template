# bUnit component tests – examples

**Do: explicit services, strict JSInterop, semantic selectors and waiting for the render** (bUnit 2, xUnit).

```csharp
public sealed class SaveButtonTests : BunitContext
{
    [Fact]
    public void Click_WhenSaved_ShowsConfirmationAndFocusesStatus()
    {
        Services.AddSingleton<IDraftStore>(new FakeDraftStore());
        JSInterop.SetupVoid("ui.focus", "#status");
        var saved = false;
        var cut = Render<SaveButton>(p => p
            .Add(c => c.Label, "Save")
            .Add(c => c.OnSaved, () => saved = true));

        cut.Find("[data-testid=save]").Click();

        cut.WaitForAssertion(() => cut.Find("[role=status]").MarkupMatches("<p role=\"status\">Saved</p>"));
        Assert.True(saved);
        JSInterop.VerifyInvoke("ui.focus");
    }

    [Fact]
    public async Task Dispose_UnsubscribesFromStore()
    {
        var store = new FakeDraftStore();
        Services.AddSingleton<IDraftStore>(store);
        Render<SaveButton>();

        await DisposeComponentsAsync();

        Assert.Equal(0, store.SubscriberCount);
    }
}
```

**Don't:**

```csharp
var cut = RenderComponent<SaveButton>();          // bUnit 1 API
JSInterop.Mode = JSRuntimeMode.Loose;             // hides the call the test should verify
cut.Find("div > div:nth-child(2) button").Click();
await Task.Delay(500);                            // use WaitForAssertion
cut.Instance.Save();                              // bypasses the UI
```
