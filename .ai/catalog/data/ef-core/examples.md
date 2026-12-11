# Entity Framework Core – examples

**Do: project, page in SQL, pass the token.**

```csharp
public Task<List<OrderSummary>> GetPageAsync(Guid customerId, int page, int size, CancellationToken ct) =>
    db.Orders
        .Where(o => o.CustomerId == customerId)
        .OrderByDescending(o => o.CreatedAt).ThenBy(o => o.Id)
        .Skip((page - 1) * size).Take(size)
        .Select(o => new OrderSummary(o.Id, o.CreatedAt, o.Lines.Count))
        .ToListAsync(ct);
```

**Don't:** load everything, filter in memory and query per row.

```csharp
var orders = db.Orders.ToList().Where(o => o.CustomerId == customerId);
foreach (var o in orders) o.Lines = db.OrderLines.Where(l => l.OrderId == o.Id).ToList();
```

**Do: mapping in a configuration class, value objects as complex types (EF Core 8+).**

```csharp
public sealed class OrderConfiguration : IEntityTypeConfiguration<Order>
{
    public void Configure(EntityTypeBuilder<Order> b)
    {
        b.HasKey(o => o.Id);
        b.Property(o => o.Id).HasConversion(id => id.Value, value => new OrderId(value));
        b.ComplexProperty(o => o.Total); // Money(Amount, Currency)
    }
}
```

**Do: parameterised raw SQL and set-based updates. Don't: concatenate input.**

```csharp
await db.Database.ExecuteSqlAsync($"UPDATE dbo.Orders SET Status = {status} WHERE Id = {id}", ct);

await db.Orders
    .Where(o => o.Status == OrderStatus.Draft && o.CreatedAt < cutoff)
    .ExecuteUpdateAsync(s => s.SetProperty(o => o.Status, OrderStatus.Expired), ct);

// Don't: injectable, flagged by EF1003 (EF Core 10+).
await db.Database.ExecuteSqlRawAsync("UPDATE dbo.Orders SET Status = '" + status + "'");
```
