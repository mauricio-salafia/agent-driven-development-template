# C# conventions – examples

**Do** (defaults: `_camelCase` fields, `var` when the type is apparent, public members documented).

```csharp
namespace Company.Orders.Pricing;

/// <summary>Calculates order totals including tax.</summary>
public sealed class PriceCalculator(ITaxRateProvider taxRates, ILogger<PriceCalculator> logger)
{
    private const int MaxLines = 500;
    private readonly ITaxRateProvider _taxRates = taxRates;

    /// <summary>Returns the gross total for <paramref name="lines"/>.</summary>
    /// <exception cref="ArgumentException">More than 500 lines.</exception>
    public async Task<decimal> CalculateTotalAsync(IReadOnlyList<OrderLine> lines, CancellationToken cancellationToken)
    {
        ArgumentNullException.ThrowIfNull(lines);
        if (lines.Count > MaxLines)
            throw new ArgumentException($"An order has at most {MaxLines} lines.", nameof(lines));

        decimal rate = await _taxRates.GetRateAsync(cancellationToken);
        decimal net = lines.Sum(l => l.Quantity * l.UnitPrice);
        logger.LogDebug("Calculated {LineCount} lines", lines.Count);
        return net * (1 + rate);
    }
}
```

**Don't**

```csharp
namespace Company.Orders.Pricing
{
    public class priceCalc                               // block namespace, casing, not sealed
    {
        public decimal Calc(List<OrderLine> l)           // no Async suffix or token, abbreviation
        {
            var r = GetRateAsync().Result;               // blocks; type not apparent
            Console.WriteLine("first " + l[0].Sku!);     // console output, unexplained '!'
            return l.Sum(x => x.UnitPrice) * (1 + r);
        }
    }
}
```
