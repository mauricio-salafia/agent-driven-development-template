# Multi-tenancy – examples

**Do: tenant filter and tenant-first unique index** (shared database, EF Core 10).

```csharp
public sealed class ShopDb(DbContextOptions<ShopDb> options, ITenantContext tenant) : DbContext(options)
{
    private Guid TenantId => tenant.TenantId;

    protected override void OnModelCreating(ModelBuilder b)
    {
        b.Entity<Product>().HasQueryFilter("Tenant", p => p.TenantId == TenantId);
        b.Entity<Product>().HasIndex(p => new { p.TenantId, p.Sku }).IsUnique();
    }
}
```

**Do: resolve the tenant once, from a claim.**

```csharp
app.UseAuthentication();
app.Use(async (http, next) =>
{
    var claim = http.User.FindFirst("tenant_id")?.Value;
    if (claim is null || !Guid.TryParse(claim, out var tenantId))
    {
        http.Response.StatusCode = StatusCodes.Status403Forbidden;
        return;
    }
    http.RequestServices.GetRequiredService<TenantContext>().Set(tenantId);
    await next();
});
```

**Don't:** trust a tenant sent by the client, or forget the tenant in raw SQL.

```csharp
var orders = await db.Orders.IgnoreQueryFilters().Where(o => o.TenantId == body.TenantId).ToListAsync(ct);
var rows = await cn.QueryAsync<Order>("SELECT Id, Number FROM Orders WHERE Number = @number", new { number });
```
