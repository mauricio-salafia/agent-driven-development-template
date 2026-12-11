# Integration tests with Testcontainers – examples

**Do: one pinned container per collection, real migrations, Respawn before each test (xUnit v3).**

```csharp
public sealed class PostgresFixture : IAsyncLifetime
{
    private readonly PostgreSqlContainer _db = new PostgreSqlBuilder("postgres:17-alpine").Build();
    private Respawner _respawner = null!;
    public string ConnectionString => _db.GetConnectionString();

    public async ValueTask InitializeAsync()
    {
        await _db.StartAsync();
        await using (var ctx = new ShopDbContext(new DbContextOptionsBuilder<ShopDbContext>().UseNpgsql(ConnectionString).Options))
            await ctx.Database.MigrateAsync();
        await using var conn = new NpgsqlConnection(ConnectionString);
        await conn.OpenAsync();
        _respawner = await Respawner.CreateAsync(conn, new RespawnerOptions
        {
            DbAdapter = DbAdapter.Postgres,
            TablesToIgnore = new Table[] { "__EFMigrationsHistory" },
        });
    }

    public async Task ResetAsync()
    {
        await using var conn = new NpgsqlConnection(ConnectionString);
        await conn.OpenAsync();
        await _respawner.ResetAsync(conn);
    }

    public ValueTask DisposeAsync() => _db.DisposeAsync();
}
```

**Do: the API runs its real pipeline against the container.**

```csharp
[Collection(nameof(PostgresCollection))]
public sealed class CreateOrderTests(PostgresFixture db)
{
    [Fact]
    public async Task S2_AC1_posting_an_order_stores_it()
    {
        await db.ResetAsync();
        await using var api = new WebApplicationFactory<Program>().WithWebHostBuilder(b =>
            b.UseSetting("ConnectionStrings:Shop", db.ConnectionString));
        var response = await api.CreateClient().PostAsJsonAsync("/orders", new { Sku = "A1", Quantity = 2 }, TestContext.Current.CancellationToken);
        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
    }
}
```

**Don't:** `new PostgreSqlBuilder("postgres:latest").WithPortBinding(5432, 5432)` or `ctx.Database.EnsureCreated()`.
