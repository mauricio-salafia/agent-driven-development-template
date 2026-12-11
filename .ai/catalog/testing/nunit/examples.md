# NUnit – examples

**Do: test cases, a computed source and grouped constraint assertions.**

```csharp
[TestFixture]
public sealed class PriceCalculatorTests
{
    private PriceCalculator _calculator = null!;

    [SetUp]
    public void SetUp() => _calculator = new PriceCalculator();

    [TestCase(10, 1, ExpectedResult = 10)]
    [TestCase(10, 3, ExpectedResult = 27)]
    public decimal Total_ForQuantity_AppliesDiscount(decimal unit, int quantity) =>
        _calculator.Total(unit, quantity);

    private static IEnumerable<TestCaseData> InvalidQuantities()
    {
        yield return new TestCaseData(0).SetName("Total_ZeroQuantity_Throws");
        yield return new TestCaseData(-1).SetName("Total_NegativeQuantity_Throws");
    }

    [TestCaseSource(nameof(InvalidQuantities))]
    public void Total_InvalidQuantity_Throws(int quantity) =>
        Assert.That(() => _calculator.Total(10, quantity), Throws.TypeOf<ArgumentOutOfRangeException>());

    [Test]
    public async Task Quote_ForBasket_ReturnsTotals()
    {
        var quote = await _calculator.QuoteAsync(Basket.Sample, TestContext.CurrentContext.CancellationToken);

        using (Assert.EnterMultipleScope())
        {
            Assert.That(quote.Net, Is.EqualTo(27m));
            Assert.That(quote.Lines, Has.Count.EqualTo(2));
        }
    }
}
```

**Don't:** `ClassicAssert.AreEqual(27m, quote.Net)` in new code, or call `Assert.ThrowsAsync<T>(...)` without `await` (NUnit 5 checks nothing).
