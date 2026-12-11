# Observability – examples

**Do: one host registration, exported over OTLP.**

```csharp
builder.Services.AddOpenTelemetry()
    .ConfigureResource(r => r.AddService("orders-api"))
    .WithTracing(t => t
        .AddSource(OrderTelemetry.SourceName)
        .AddAspNetCoreInstrumentation()
        .AddHttpClientInstrumentation())
    .WithMetrics(m => m
        .AddMeter(OrderTelemetry.SourceName)
        .AddAspNetCoreInstrumentation())
    .UseOtlpExporter();
```

**Do: component telemetry with stable names and a source-generated log.**

```csharp
public sealed partial class OrderTelemetry
{
    public const string SourceName = "Company.Orders.Checkout";
    public static readonly ActivitySource Source = new(SourceName);
    private readonly Counter<long> _placed;
    private readonly ILogger<OrderTelemetry> _logger;

    public OrderTelemetry(IMeterFactory meterFactory, ILogger<OrderTelemetry> logger)
    {
        _placed = meterFactory.Create(SourceName).CreateCounter<long>("orders.placed", unit: "{order}");
        _logger = logger;
    }

    public void Placed(Guid orderId, string channel)
    {
        _placed.Add(1, new KeyValuePair<string, object?>("orders.channel", channel));
        LogPlaced(orderId);
    }

    [LoggerMessage(Level = LogLevel.Information, Message = "Order {OrderId} placed")]
    private partial void LogPlaced(Guid orderId);
}
```

**Don't:**

```csharp
logger.LogInformation($"Order {orderId} placed by {customer.Email}"); // interpolated, personal data
logger.LogError("Validation failed for {Field}", field);               // expected outcome as Error
counter.Add(1, new KeyValuePair<string, object?>("user.id", userId)); // unbounded tag
```
