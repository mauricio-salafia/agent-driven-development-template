# Dependency injection – examples

**Do: one registration method per module, with validated options.**

```csharp
public static class OrdersModule
{
    public static IServiceCollection AddOrders(this IServiceCollection services)
    {
        services.AddOptions<OrdersOptions>()
            .BindConfiguration(OrdersOptions.SectionName)
            .ValidateDataAnnotations()
            .ValidateOnStart();

        services.AddScoped<IOrderRepository, SqlOrderRepository>();
        services.AddScoped<OrderService>();
        services.AddHttpClient<ShippingClient>(c => c.BaseAddress = new Uri("https://shipping.example"));
        return services;
    }
}
```

**Do: a singleton that needs scoped services creates a scope.**

```csharp
public sealed class OutboxPublisher(IServiceScopeFactory scopes) : BackgroundService
{
    protected override async Task ExecuteAsync(CancellationToken ct)
    {
        using var timer = new PeriodicTimer(TimeSpan.FromSeconds(5));
        while (await timer.WaitForNextTickAsync(ct))
        {
            await using var scope = scopes.CreateAsyncScope();
            var outbox = scope.ServiceProvider.GetRequiredService<IOutbox>(); // scoped
            await outbox.PublishPendingAsync(ct);
        }
    }
}
```

**Don't**

```csharp
builder.Services.AddSingleton<PriceCache>(); // PriceCache(OrdersDbContext db): captive dependency
var total = _provider.GetRequiredService<ITaxCalculator>().Calculate(order); // service locator
var sp = services.BuildServiceProvider(); // second container during registration
```
