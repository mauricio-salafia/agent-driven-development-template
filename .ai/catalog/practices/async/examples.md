# Async programming in .NET – examples

**Do: token last and passed on, concurrent independent work, timeout.**

```csharp
public async Task<Dashboard> GetDashboardAsync(Guid userId, CancellationToken ct)
{
    using var cts = CancellationTokenSource.CreateLinkedTokenSource(ct);
    cts.CancelAfter(TimeSpan.FromSeconds(5));

    var ordersTask = _orders.GetRecentAsync(userId, cts.Token);
    var invoicesTask = _invoices.GetOpenAsync(userId, cts.Token);
    await Task.WhenAll(ordersTask, invoicesTask);

    return new Dashboard(await ordersTask, await invoicesTask);
}
```

**Do: async lock and async stream.**

```csharp
private readonly SemaphoreSlim _gate = new(1, 1);

public async Task RefreshAsync(CancellationToken ct)
{
    await _gate.WaitAsync(ct);
    try { _token = await _auth.GetTokenAsync(ct); }
    finally { _gate.Release(); }
}

public async IAsyncEnumerable<Order> StreamAsync([EnumeratorCancellation] CancellationToken ct = default)
{
    await foreach (var order in _db.Orders.AsAsyncEnumerable().WithCancellation(ct))
        yield return order;
}
```

**Don't**

```csharp
var user = _users.GetAsync(id).Result;          // blocks, can deadlock
public async void Save() => await _repo.SaveAsync(); // exceptions crash the process
_ = _email.SendAsync(message);                  // fire and forget in a request
lock (_sync) { await RefreshAsync(ct); }        // does not compile (CS1996)
```
