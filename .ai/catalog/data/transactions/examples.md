# Database transactions – examples

**Do: one explicit transaction inside the execution strategy.**

```csharp
public async Task Handle(TransferStock cmd, CancellationToken ct)
{
    var strategy = db.Database.CreateExecutionStrategy();
    await strategy.ExecuteAsync(async () =>
    {
        db.ChangeTracker.Clear();   // the delegate may run again after a transient failure
        await using var tx = await db.Database.BeginTransactionAsync(ct);

        await db.Stock.Where(s => s.Sku == cmd.Sku && s.WarehouseId == cmd.From)
            .ExecuteUpdateAsync(s => s.SetProperty(x => x.Quantity, x => x.Quantity - cmd.Quantity), ct);
        db.Movements.Add(new Movement(cmd.MovementId, cmd.Sku, cmd.From, cmd.To, cmd.Quantity));
        await db.SaveChangesAsync(ct);

        await tx.CommitAsync(ct);
    });
}
```

**Do: `TransactionScope` with async flow and an explicit isolation level.**

```csharp
using var scope = new TransactionScope(
    TransactionScopeOption.Required,
    new TransactionOptions { IsolationLevel = IsolationLevel.ReadCommitted },
    TransactionScopeAsyncFlowOption.Enabled);
await repository.SaveAsync(order, ct);
scope.Complete();
```

**Don't:** call a remote service while the transaction holds locks.

```csharp
await using var tx = await db.Database.BeginTransactionAsync(ct);
order.MarkPaid();
await db.SaveChangesAsync(ct);
await paymentClient.CaptureAsync(order.Id, ct);   // locks held while waiting; a failed commit leaves the payment captured
await tx.CommitAsync(ct);
```
