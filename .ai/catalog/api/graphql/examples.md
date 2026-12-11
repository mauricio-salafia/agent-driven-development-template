# GraphQL APIs – examples

**Do: batch related data with a source-generated DataLoader** (Hot Chocolate).

```csharp
internal static class SupplierDataLoaders
{
    [DataLoader]
    public static async Task<Dictionary<Guid, Supplier>> GetSupplierByIdAsync(
        IReadOnlyList<Guid> ids, PurchasingDbContext db, CancellationToken ct)
        => await db.Suppliers.Where(s => ids.Contains(s.Id)).ToDictionaryAsync(s => s.Id, ct);
}

[ObjectType<PurchaseOrder>]
public static partial class PurchaseOrderNode
{
    public static async Task<Supplier?> GetSupplierAsync(
        [Parent] PurchaseOrder order, ISupplierByIdDataLoader supplierById, CancellationToken ct)
        => await supplierById.LoadAsync(order.SupplierId, ct);
}
```

**Do: limits in the server setup** (Hot Chocolate 16).

```csharp
builder
    .AddGraphQL()
    .AddAuthorization()
    .AddMaxExecutionDepthRule(10)
    .ModifyPagingOptions(o => { o.MaxPageSize = 50; o.RequirePagingBoundaries = true; })
    .AllowIntrospection(builder.Environment.IsDevelopment())
    .AddTypes();
```

**Don't:** call `db.Suppliers.FindAsync(order.SupplierId)` in the `supplier` resolver (one query per order), return `List<PurchaseOrder>` without paging, put `ex.Message` in the error message, or delete `supplierName` without first marking it `@deprecated(reason: "Use supplier { name }.")`.
