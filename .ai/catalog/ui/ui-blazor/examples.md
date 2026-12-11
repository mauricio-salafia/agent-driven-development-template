# Blazor components – examples

**Do: plain parameters, two-way binding and `EventCallback`s** (`Rating.razor.cs`).

```csharp
public partial class Rating
{
    [Parameter, EditorRequired] public int Max { get; set; }
    [Parameter] public int Value { get; set; }
    [Parameter] public EventCallback<int> ValueChanged { get; set; }
    [Parameter] public Expression<Func<int>>? ValueExpression { get; set; }
    [Parameter(CaptureUnmatchedValues = true)]
    public IReadOnlyDictionary<string, object>? AdditionalAttributes { get; set; }

    private Task SelectAsync(int value) => ValueChanged.InvokeAsync(value);
}
```

Usage: `<Rating Max="5" @bind-Value="model.Stars" />`.

**Do: import the module once, cache it, dispose it safely** (`Chart.razor.cs`).

```csharp
public partial class Chart : IAsyncDisposable
{
    [Inject] private IJSRuntime JS { get; set; } = default!;
    private ElementReference canvas;
    private IJSObjectReference? module;

    protected override async Task OnAfterRenderAsync(bool firstRender)
    {
        if (!firstRender) return;
        module = await JS.InvokeAsync<IJSObjectReference>("import", "./_content/MyLib/Chart.razor.js");
        await module.InvokeVoidAsync("init", canvas);
    }

    public async ValueTask DisposeAsync()
    {
        if (module is null) return;
        try { await module.DisposeAsync(); }
        catch (JSDisconnectedException) { }
    }
}
```

**Don't:** `@((MarkupString)comment.Body)`, `[Parameter] public required int Max { get; init; }`, `Value = 3;` inside the component after the first render, `async void OnClick()`, or `StateHasChanged()` on every `OnAfterRenderAsync`.
