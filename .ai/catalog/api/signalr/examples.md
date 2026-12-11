# ASP.NET Core SignalR – examples

**Do: a typed, authorized hub that takes identity from the connection.**

```csharp
public interface IOrderClient
{
    Task OrderStatusChanged(Guid orderId, string status);
}

[Authorize]
public sealed class OrdersHub(IOrderAccess access) : Hub<IOrderClient>
{
    public async Task WatchOrder(Guid orderId)
    {
        if (!await access.CanReadAsync(Context.UserIdentifier!, orderId, Context.ConnectionAborted))
            throw new HubException("Order not found.");

        await Groups.AddToGroupAsync(Context.ConnectionId, $"order-{orderId}");
    }
}

// Push from an application service, outside the hub.
public sealed class OrderStatusNotifier(IHubContext<OrdersHub, IOrderClient> hub)
{
    public Task NotifyAsync(Guid orderId, string status) =>
        hub.Clients.Group($"order-{orderId}").OrderStatusChanged(orderId, status);
}
```

**Do: reconnect and reload state** (JavaScript client).

```javascript
const connection = new signalR.HubConnectionBuilder()
  .withUrl("/hubs/orders")
  .withAutomaticReconnect()
  .build();
connection.onreconnected(async () => {
  await connection.invoke("WatchOrder", orderId);
  await reloadOrderFromApi(orderId);
});
```

**Don't:** accept `string userId` or `bool isAdmin` as hub method arguments, `await` a report that takes minutes inside a hub method, or join any group a client names without checking access.
