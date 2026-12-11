# Caching – examples

**Do: HybridCache with a versioned, tenant-scoped key and invalidation on write.**

```csharp
public sealed class ProductCatalog(HybridCache cache, IProductRepository repository)
{
    private static readonly HybridCacheEntryOptions Options = new()
    {
        Expiration = TimeSpan.FromMinutes(10),
        LocalCacheExpiration = TimeSpan.FromMinutes(2),
    };

    private static string Key(Guid tenantId, Guid productId) => $"products:v1:{tenantId}:{productId}";

    public ValueTask<ProductDto?> GetAsync(Guid tenantId, Guid productId, CancellationToken ct) =>
        cache.GetOrCreateAsync(
            Key(tenantId, productId),
            async token => await repository.FindDtoAsync(tenantId, productId, token),
            Options,
            tags: [$"tenant:{tenantId}"],
            cancellationToken: ct);

    public async Task RenameAsync(Guid tenantId, Guid productId, string name, CancellationToken ct)
    {
        await repository.RenameAsync(tenantId, productId, name, ct);
        await cache.RemoveAsync(Key(tenantId, productId), ct);
    }
}
```

**Do: HTTP caching headers for a public resource.**

```csharp
context.Response.Headers.CacheControl = "public, max-age=300";
context.Response.Headers.ETag = $"\"{product.Version}\"";
```

**Don't**

```csharp
_cache.Set($"user-{Request.Query["name"]}", profile);  // raw input in key, no expiration
_cache.Set("current-user", profile, TimeSpan.FromHours(1)); // key without user: data leak
```
