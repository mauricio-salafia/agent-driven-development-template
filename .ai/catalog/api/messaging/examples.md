# Asynchronous messaging – examples

**Do: an immutable, versioned event with its metadata in headers.**

```csharp
namespace Company.Purchasing.Contracts.V1;

/// Published once a purchase order is placed. Ordered per PurchaseOrderId.
public sealed record PurchaseOrderPlaced(
    Guid PurchaseOrderId,
    Guid SupplierId,
    decimal Total,
    string Currency,
    DateTimeOffset PlacedAt,
    string? CostCenter = null);   // added later: optional, so old messages still read
```

```text
message-id:     5b0e6c1e-2f43-4d3a-9a51-0f6b8f1d2c77
correlation-id: 4bf92f3577b34da6a3ce929d0e0e4736
causation-id:   0c1d7e2a-7a9b-4f0e-8c3b-6a2b9d4e1f10   (the PlacePurchaseOrder command)
sent-at:        2026-03-01T14:30:00Z
```

**Do: publish through the outbox in the same transaction.**

```csharp
order.Place();
await outbox.AddAsync(new PurchaseOrderPlaced(order.Id, order.SupplierId, order.Total, order.Currency, now), ct);
await db.SaveChangesAsync(ct);   // state change and outgoing message commit together
```

**Don't:**

```csharp
public record OrderEvent(PurchaseOrder Order);   // vague name, sends the entity
await db.SaveChangesAsync(ct);
await bus.PublishAsync(new OrderEvent(order));    // lost if the process dies here
// v1 later renames Total to Amount: every existing consumer breaks.
```
