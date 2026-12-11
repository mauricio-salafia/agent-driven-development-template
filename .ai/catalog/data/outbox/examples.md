# Transactional outbox – examples

**Do: store the message with the state change** (custom outbox, EF Core).

```csharp
public async Task Handle(ShipOrder cmd, CancellationToken ct)
{
    var order = await db.Orders.SingleAsync(o => o.Id == cmd.OrderId, ct);
    order.Ship(timeProvider.GetUtcNow());

    db.OutboxMessages.Add(new OutboxMessage
    {
        Id = Guid.CreateVersion7(),
        Type = "order-shipped.v1",
        AggregateId = order.Id,
        Payload = JsonSerializer.Serialize(new OrderShipped(order.Id, order.ShippedAt)),
        OccurredAtUtc = timeProvider.GetUtcNow(),
        TraceParent = Activity.Current?.Id,
    });

    await db.SaveChangesAsync(ct);   // one transaction: order row and outbox row
}
```

**Do: claim a batch without blocking other dispatchers** (PostgreSQL).

```sql
SELECT id, type, payload, trace_parent
FROM outbox_messages
WHERE sent_at_utc IS NULL AND parked = false
ORDER BY seq                -- bigint identity; one dispatcher keeps per-aggregate order
LIMIT 100
FOR UPDATE SKIP LOCKED;
```

**Don't:** commit, then publish; a crash between the two lines loses the event.

```csharp
await db.SaveChangesAsync(ct);
await bus.Publish(new OrderShipped(order.Id, order.ShippedAt), ct);
```
