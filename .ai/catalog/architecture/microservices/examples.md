# Microservices – examples

**Do: separate liveness and readiness** (ASP.NET Core health checks).

```csharp
builder.Services.AddHealthChecks()
    .AddCheck("self", () => HealthCheckResult.Healthy(), tags: ["live"])
    .AddDbContextCheck<OrdersDbContext>(tags: ["ready"]);   // Microsoft.Extensions.Diagnostics.HealthChecks.EntityFrameworkCore

app.MapHealthChecks("/health/live", new HealthCheckOptions { Predicate = c => c.Tags.Contains("live") });
app.MapHealthChecks("/health/ready", new HealthCheckOptions { Predicate = c => c.Tags.Contains("ready") });
```

**Do: call another service through a configured, resilient typed client** (see `resilience`).

```csharp
builder.Services.AddHttpClient<InventoryClient>(client =>
        client.BaseAddress = new Uri(builder.Configuration["Services:Inventory:BaseUrl"]!))
    .AddStandardResilienceHandler();   // Microsoft.Extensions.Http.Resilience
```

**Don't:** read another service's database, or call it at a hard-coded address without resilience.

```csharp
// In the Billing service
await using var orders = new SqlConnection(configuration.GetConnectionString("OrdersDb"));   // Orders owns this data
var inventory = new HttpClient { BaseAddress = new Uri("http://10.0.0.12:8080") };            // no configuration, no policy
```
