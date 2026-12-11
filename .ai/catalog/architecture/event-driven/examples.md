# Event-driven architecture – examples

**Do: an immutable, past-tense, versioned event with its key.**

```csharp
public sealed record OrderPlacedV1(
    Guid EventId, DateTimeOffset OccurredAt, Guid OrderId, Guid CustomerId, decimal Total, string Currency)
{
    public const string EventType = "com.example.orders.order-placed.v1";
}
```

**Do: wrap it in a CloudEvents envelope** (`CloudNative.CloudEvents`; `specversion` defaults to 1.0).

```csharp
var cloudEvent = new CloudEvent
{
    Id = evt.EventId.ToString(),
    Type = OrderPlacedV1.EventType,
    Source = new Uri("urn:example:orders"),
    Time = evt.OccurredAt,
    Subject = evt.OrderId.ToString(),      // also the partition key
    DataContentType = "application/json",
    Data = evt
};
```

**Don't:** command-style name, mutable, no ID or version, published after the commit.

```csharp
public class UpdateOrder { public Guid OrderId { get; set; } public string Status { get; set; } = ""; }

await db.SaveChangesAsync(ct);
await bus.PublishAsync(new UpdateOrder { OrderId = id, Status = "Placed" });   // lost if the process stops here
```
