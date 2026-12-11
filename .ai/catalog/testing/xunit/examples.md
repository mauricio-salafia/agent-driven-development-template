# xUnit.net – examples

**Do: typed theory data and a collection fixture with async lifetime** (xUnit.net v3).

```csharp
public sealed class PriceCalculatorTests
{
    public static TheoryData<decimal, int, decimal> Totals => new()
    {
        { 10m, 1, 10m },
        { 10m, 3, 27m }, // 10% off from 3 items
    };

    [Theory]
    [MemberData(nameof(Totals))]
    public void Total_ForQuantity_AppliesDiscount(decimal unit, int quantity, decimal expected)
    {
        var total = new PriceCalculator().Total(unit, quantity);

        Assert.Equal(expected, total);
    }
}

public sealed class DatabaseFixture : IAsyncLifetime
{
    public string ConnectionString { get; private set; } = "";
    public async ValueTask InitializeAsync() => ConnectionString = await TestDatabase.CreateAsync();
    public async ValueTask DisposeAsync() => await TestDatabase.DropAsync(ConnectionString);
}

[CollectionDefinition("database")]
public sealed class DatabaseCollection : ICollectionFixture<DatabaseFixture> { }

[Collection("database")]
public sealed class OrderRepositoryTests(DatabaseFixture db)
{
    [Fact]
    public async Task Save_NewOrder_CanBeLoaded()
    {
        var repository = new OrderRepository(db.ConnectionString);
        await repository.SaveAsync(new Order("A-1"), TestContext.Current.CancellationToken);
        Assert.NotNull(await repository.FindAsync("A-1", TestContext.Current.CancellationToken));
    }
}
```

**Don't:** loop over cases inside one `[Fact]`, keep a `static` connection that every class mutates, or write `public async void` tests.
