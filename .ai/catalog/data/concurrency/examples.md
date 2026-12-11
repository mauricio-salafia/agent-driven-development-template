# Concurrency control – examples

**Do: version token, `If-Match` and `412`** (EF Core, minimal API).

```csharp
// SQL Server: b.Property(p => p.Version).IsRowVersion();  (byte[] Version)
app.MapPut("/products/{id:guid}", async (Guid id, UpdateProduct body, HttpRequest req, ShopDb db, CancellationToken ct) =>
{
    if (!req.Headers.TryGetValue("If-Match", out var ifMatch))
        return Results.Problem(statusCode: StatusCodes.Status428PreconditionRequired);

    var product = await db.Products.FindAsync([id], ct);
    if (product is null) return Results.NotFound();

    // The client's version becomes the original value EF Core checks in the WHERE clause.
    db.Entry(product).Property(p => p.Version).OriginalValue = Convert.FromBase64String(ifMatch.ToString().Trim('"'));
    product.Rename(body.Name);
    try { await db.SaveChangesAsync(ct); }
    catch (DbUpdateConcurrencyException) { return Results.Problem(statusCode: StatusCodes.Status412PreconditionFailed); }

    req.HttpContext.Response.Headers.ETag = $"\"{Convert.ToBase64String(product.Version)}\"";
    return Results.NoContent();
});
```

**Do: an async critical section.**

```csharp
private readonly SemaphoreSlim _gate = new(1, 1);

public async Task RefreshAsync(CancellationToken ct)
{
    await _gate.WaitAsync(ct);
    try { await ReloadAsync(ct); }
    finally { _gate.Release(); }
}
```

**Don't:** hold a monitor across an `await` (the compiler rejects `await` inside `lock`, but not this).

```csharp
Monitor.Enter(_sync);
try { await ReloadAsync(ct); }   // may resume on another thread; Exit then throws
finally { Monitor.Exit(_sync); }
```
