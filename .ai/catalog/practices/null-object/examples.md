# Null Object pattern – examples

**Do: an optional collaborator with a Null Object.**

```csharp
public interface INotificationSender
{
    Task SendAsync(Notification notification, CancellationToken ct);
}

public sealed class NullNotificationSender : INotificationSender
{
    public static readonly NullNotificationSender Instance = new();
    private NullNotificationSender() { }
    public Task SendAsync(Notification notification, CancellationToken ct) => Task.CompletedTask;
}

// Program.cs, when notifications are switched off in this deployment:
builder.Services.AddSingleton<INotificationSender>(NullNotificationSender.Instance);

// Tests:
var service = new OrderService(repository, NullLogger<OrderService>.Instance);
```

**Do: empty collections, and visible absence for lookups.**

```csharp
public IReadOnlyList<OrderLine> LinesFor(Guid orderId) =>
    _lines.TryGetValue(orderId, out var lines) ? lines : [];

public Task<Order?> FindAsync(Guid id, CancellationToken ct); // caller must handle "not found"
```

**Don't**

```csharp
private readonly INotificationSender? _sender;
if (_sender != null) await _sender.SendAsync(n, ct); // null checks everywhere
public List<OrderLine>? LinesFor(Guid orderId) => null; // null collection
public sealed class AllowAllAuthorizer : IOrderAuthorizer { ... } // Null Object for security
```
