# Data-driven design – examples

**Do: interpret metadata with a closed set of operators and a safe default.**

```csharp
public sealed record DiscountRule(string Key, string Field, string Operator, decimal Value, int Version);

public bool Applies(DiscountRule rule, IReadOnlyDictionary<string, decimal> facts)
{
    if (!facts.TryGetValue(rule.Field, out var actual))
        return false;                                        // safe default: no discount

    return rule.Operator switch
    {
        "gt" => actual > rule.Value,
        "gte" => actual >= rule.Value,
        "eq" => actual == rule.Value,
        _ => LogUnknown(rule)                                // logs an error, returns false
    };
}
```

**Do: track through one abstraction, with documented properties and pseudonymous IDs.**

```csharp
public interface IProductAnalytics
{
    void Track(string eventName, IReadOnlyDictionary<string, object?> properties);
}

analytics.Track("order_submitted", new Dictionary<string, object?>
{
    ["order_id"] = order.Id,
    ["line_count"] = order.Lines.Count,
    ["checkout_variant"] = variant.Name
});
```

**Don't:** execute metadata, or send personal data to analytics.

```csharp
var allowed = await CSharpScript.EvaluateAsync<bool>(rule.Expression);   // arbitrary code from data
analytics.Track("order_submitted", new Dictionary<string, object?> { ["email"] = user.Email });
```
