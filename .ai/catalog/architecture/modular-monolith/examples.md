# Modular monolith – examples

**Do: public contract, private data in its own schema, one registration entry point** (EF Core, SQL Server).

```csharp
// Modules/Orders/Orders.Contracts/OrderPlaced.cs: the only public surface
public sealed record OrderPlaced(Guid OrderId, Guid CustomerId, DateTimeOffset OccurredAt);

// Modules/Orders/Orders.Infrastructure/OrdersDbContext.cs
internal sealed class OrdersDbContext(DbContextOptions<OrdersDbContext> options) : DbContext(options)
{
    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.HasDefaultSchema("orders");
        modelBuilder.ApplyConfigurationsFromAssembly(typeof(OrdersDbContext).Assembly);
    }
}

// Modules/Orders/Orders.Infrastructure/OrdersModule.cs
public static class OrdersModule
{
    public static IServiceCollection AddOrdersModule(this IServiceCollection services, IConfiguration config)
    {
        services.AddDbContext<OrdersDbContext>(o => o.UseSqlServer(
            config.GetConnectionString("Main"),
            sql => sql.MigrationsHistoryTable("__EFMigrationsHistory", "orders")));
        return services;
    }
}

// Host: Program.cs
builder.Services.AddOrdersModule(builder.Configuration).AddBillingModule(builder.Configuration);
```

**Don't:** reference another module's implementation, or map its tables.

```xml
<!-- Billing.Infrastructure.csproj -->
<ProjectReference Include="..\..\Orders\Orders.Infrastructure\Orders.Infrastructure.csproj" />
```

```csharp
// BillingDbContext.OnModelCreating
modelBuilder.Entity<OrderRow>().ToTable("Orders", "orders");   // Orders owns this table
```
