# Feature flags – examples

**Do: one registry with metadata, one decision point.**

```csharp
public static class FeatureFlags
{
    public sealed record Flag(string Name, string Owner, DateOnly Created, DateOnly RemoveBy, string Ticket);

    public static readonly Flag NewCheckout =
        new("NewCheckout", "team-payments", new(2026, 8, 1), new(2026, 9, 30), "PAY-1234");

    public static IReadOnlyList<Flag> All { get; } = [NewCheckout];
}

app.MapPost("/checkout", async (Cart cart, IVariantFeatureManager features,
    CheckoutService checkout, CancellationToken ct) =>
{
    var useNew = await features.IsEnabledAsync(FeatureFlags.NewCheckout.Name, ct);
    return useNew ? await checkout.RunV2Async(cart, ct) : await checkout.RunAsync(cart, ct);
});
```

```json
{ "feature_management": { "feature_flags": [ { "id": "NewCheckout", "enabled": false } ] } }
```

**Do: a test that enforces removal dates.**

```csharp
[Fact]
public void No_flag_is_past_its_removal_date() =>
    Assert.All(FeatureFlags.All, f => Assert.True(
        f.RemoveBy >= DateOnly.FromDateTime(DateTime.UtcNow), $"{f.Name}: remove ({f.Ticket})"));
```

**Don't**

```csharp
if (await features.IsEnabledAsync("AdminTools", ct)) return AdminView(); // flag as permission
if (flagA && await features.IsEnabledAsync("FlagB", ct)) { }           // nested flags
```
