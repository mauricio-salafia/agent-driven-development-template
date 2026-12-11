# MongoDB .NET/C# driver – examples

**Do: configure once at startup.**

```csharp
BsonSerializer.RegisterSerializer(new GuidSerializer(GuidRepresentation.Standard));
ConventionRegistry.Register("camelCase", new ConventionPack { new CamelCaseElementNameConvention() }, _ => true);

builder.Services.AddSingleton<IMongoClient>(_ => new MongoClient(builder.Configuration.GetConnectionString("Mongo")));
builder.Services.AddSingleton(sp => sp.GetRequiredService<IMongoClient>().GetDatabase("shop"));
```

**Do: typed filter, projection and range paging.**

```csharp
public Task<List<OrderRow>> NextPageAsync(Guid customerId, ObjectId? after, int size, CancellationToken ct)
{
    var f = Builders<Order>.Filter;
    var filter = f.Eq(o => o.CustomerId, customerId);
    if (after is { } last) filter &= f.Gt(o => o.Id, last);

    return orders.Find(filter)
        .SortBy(o => o.Id)
        .Limit(size)
        .Project(o => new OrderRow(o.Id, o.Number, o.Total))
        .ToListAsync(ct);
}
```

**Do: capped array with an update operator.**

```csharp
await orders.UpdateOneAsync(o => o.Id == id,
    Builders<Order>.Update.PushEach(o => o.RecentEvents, [evt], slice: -50),
    cancellationToken: ct);
```

**Don't:** build a filter from input or page with `Skip`.

```csharp
var filter = BsonDocument.Parse("{ number: '" + number + "' }");
var page = await orders.Find(filter).Skip(pageNumber * 50).Limit(50).ToListAsync();
```
