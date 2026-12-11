# Azure Cosmos DB – examples

**Do: one client, Entra ID authentication** (.NET SDK v3).

```csharp
builder.Services.AddSingleton(_ => new CosmosClient(
    builder.Configuration["Cosmos:Endpoint"],
    new DefaultAzureCredential(),
    new CosmosClientOptions { ApplicationName = "sales-api" }));
```

**Do: point read, then replace with the ETag.**

```csharp
ItemResponse<Order> read = await container.ReadItemAsync<Order>(id, new PartitionKey(tenantId), cancellationToken: ct);
logger.LogDebug("Read order: {RequestCharge} RU", read.RequestCharge);

var updated = read.Resource with { Status = "Shipped" };
try
{
    await container.ReplaceItemAsync(updated, updated.Id, new PartitionKey(tenantId),
        new ItemRequestOptions { IfMatchEtag = read.ETag }, ct);
}
catch (CosmosException ex) when (ex.StatusCode == HttpStatusCode.PreconditionFailed)
{
    // Changed by someone else: reload and retry, or report a conflict (see `concurrency`).
}
```

**Do: a single-partition query with parameters.**

```csharp
var query = new QueryDefinition("SELECT * FROM c WHERE c.status = @status").WithParameter("@status", "Open");
using FeedIterator<Order> feed = container.GetItemQueryIterator<Order>(query,
    requestOptions: new QueryRequestOptions { PartitionKey = new PartitionKey(tenantId) });
```

**Don't:** create a `CosmosClient` per request, find an item with `SELECT * FROM c WHERE c.id = @id` across partitions, or catch 429 and retry in a tight loop.
