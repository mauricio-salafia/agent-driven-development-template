# Idempotency – examples

**Do: retries with the same key replay the first outcome.**

```http
POST /payments HTTP/1.1
Idempotency-Key: "8e03978e-40d5-43e8-bc93-6894a57f9324"
Content-Type: application/json

{"invoiceId": "inv-311", "amount": 120.00, "currency": "EUR"}

HTTP/1.1 201 Created          (first request: payment created)
HTTP/1.1 201 Created          (retry, same key and body: stored response, no second payment)
HTTP/1.1 422 Unprocessable Content   (same key, different body)
HTTP/1.1 409 Conflict         (same key while the first request is still running)
```

**Do: an inbox row and the side effect in one transaction.**

```csharp
public async Task HandleAsync(Guid messageId, PurchaseOrderPlaced message, CancellationToken ct)
{
    await using var tx = await db.Database.BeginTransactionAsync(ct);
    if (await db.InboxMessages.AnyAsync(m => m.MessageId == messageId && m.Consumer == ConsumerName, ct))
        return;   // duplicate delivery

    db.InboxMessages.Add(new InboxMessage(messageId, ConsumerName, timeProvider.GetUtcNow()));
    var budget = await db.Budgets.SingleAsync(b => b.CostCenter == message.CostCenter, ct);
    budget.Reserve(message.PurchaseOrderId, message.Total);   // keyed by order: reserving twice is a no-op

    await db.SaveChangesAsync(ct);   // unique index on (MessageId, Consumer) stops a concurrent duplicate
    await tx.CommitAsync(ct);
}
```

**Don't:** `budget.Spent += message.Total` without an inbox check, store the key only after the side effect, or let two clients share keys.
