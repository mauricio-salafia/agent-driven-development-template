# Audit trail – examples

**Do: audit in a `SaveChangesInterceptor`** (registered with `AddInterceptors`).

```csharp
public sealed class AuditInterceptor(ICurrentUser user, ICorrelationContext correlation, TimeProvider clock)
    : SaveChangesInterceptor
{
    public override ValueTask<InterceptionResult<int>> SavingChangesAsync(
        DbContextEventData eventData, InterceptionResult<int> result, CancellationToken ct = default)
    {
        var db = eventData.Context!;
        var entries = db.ChangeTracker.Entries<IAudited>()
            .Where(e => e.State is EntityState.Added or EntityState.Modified or EntityState.Deleted)
            .ToList();

        foreach (var e in entries)
        {
            var changed = e.Properties.Where(p => e.State != EntityState.Modified || p.IsModified).ToList();
            db.Set<AuditRecord>().Add(new AuditRecord
            {
                ActorId = user.Id,                     // from the authenticated principal
                Action = e.State.ToString(),
                EntityType = e.Metadata.ClrType.Name,
                EntityId = e.Property("Id").CurrentValue!.ToString()!,   // client-generated keys
                AtUtc = clock.GetUtcNow(),
                CorrelationId = correlation.Id,
                Before = e.State == EntityState.Added ? null : Json(changed, p => p.OriginalValue),
                After = e.State == EntityState.Deleted ? null : Json(changed, p => p.CurrentValue),
            });
        }
        return base.SavingChangesAsync(eventData, result, ct);   // Json(...) serialises the selected values
    }
}
```

**Don't:** trust the client for the actor, or log the whole entity.

```csharp
audit.Add(new AuditRecord { ActorId = request.UserId, After = JsonSerializer.Serialize(customer) });
```
