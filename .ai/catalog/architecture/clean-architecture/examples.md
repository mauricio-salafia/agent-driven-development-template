# Clean Architecture – examples

**Do: port in Application, adapter in Infrastructure, wiring in the host.**

```csharp
// Application/Abstractions/IOrderRepository.cs
public interface IOrderRepository
{
    Task<Order?> GetByIdAsync(OrderId id, CancellationToken ct);
    void Add(Order order);
}

// Infrastructure/Persistence/OrderRepository.cs
internal sealed class OrderRepository(AppDbContext db) : IOrderRepository
{
    public Task<Order?> GetByIdAsync(OrderId id, CancellationToken ct) =>
        db.Orders.SingleOrDefaultAsync(o => o.Id == id, ct);

    public void Add(Order order) => db.Orders.Add(order);
}

// Infrastructure/DependencyInjection.cs
public static class DependencyInjection
{
    public static IServiceCollection AddInfrastructure(this IServiceCollection services, IConfiguration config)
    {
        services.AddDbContext<AppDbContext>(o => o.UseSqlServer(config.GetConnectionString("Main")));
        services.AddScoped<IOrderRepository, OrderRepository>();
        return services;
    }
}

// Host: Program.cs
builder.Services.AddApplication().AddInfrastructure(builder.Configuration);
```

**Don't:** persistence and serialisation in Domain, or an endpoint that skips Application.

```csharp
// Domain/Order.cs
[Table("Orders")]
public class Order { [Key] public Guid Id { get; set; } [JsonPropertyName("status")] public string Status { get; set; } = ""; }

// Api: Program.cs
app.MapGet("/orders/{id:guid}", (Guid id, AppDbContext db) => db.Orders.Find(id));   // returns the entity
```
