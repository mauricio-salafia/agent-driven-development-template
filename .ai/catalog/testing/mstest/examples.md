# MSTest – examples

**Do: SDK project, explicit parallelization, data rows and exact exceptions** (MSTest 4).

```xml
<Project Sdk="MSTest.Sdk/4.5.3">
  <PropertyGroup>
    <TargetFramework>net10.0</TargetFramework>
  </PropertyGroup>
</Project>
```

```csharp
[assembly: Parallelize(Scope = ExecutionScope.MethodLevel)]

[TestClass]
public sealed class PriceCalculatorTests(TestContext testContext)
{
    private readonly PriceCalculator _calculator = new();

    public static IEnumerable<object[]> Totals =>
    [
        [10m, 1, 10m],
        [10m, 3, 27m],
    ];

    [TestMethod]
    [DynamicData(nameof(Totals))]
    public void Total_ForQuantity_AppliesDiscount(decimal unit, int quantity, decimal expected) =>
        Assert.AreEqual(expected, _calculator.Total(unit, quantity));

    [TestMethod]
    [DataRow(0)]
    [DataRow(-1)]
    public void Total_InvalidQuantity_Throws(int quantity) =>
        Assert.ThrowsExactly<ArgumentOutOfRangeException>(() => _calculator.Total(10m, quantity));

    [TestMethod]
    public async Task Quote_ForBasket_ReturnsNet()
    {
        var quote = await _calculator.QuoteAsync(Basket.Sample, testContext.CancellationToken);
        Assert.AreEqual(27m, quote.Net);
    }
}
```

**Don't:** `[ExpectedException(typeof(ArgumentOutOfRangeException))]` (removed in MSTest 4), or leave the assembly without `[Parallelize]` or `[DoNotParallelize]`.
