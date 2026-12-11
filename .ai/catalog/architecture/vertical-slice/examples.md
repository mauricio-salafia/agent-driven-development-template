# Vertical slice architecture – examples

**Do: one folder per use case; the slice owns its contract, handler and endpoint** (minimal APIs, explicit registration).

```csharp
// Features/Orders/PlaceOrder/PlaceOrderRequest.cs, PlaceOrderResponse.cs
internal sealed record PlaceOrderRequest(Guid CustomerId, IReadOnlyList<PlaceOrderLine> Lines);
internal sealed record PlaceOrderResponse(Guid OrderId);

// Features/Orders/PlaceOrder/PlaceOrderHandler.cs
internal sealed class PlaceOrderHandler(AppDbContext db)
{
    public async Task<PlaceOrderResponse> HandleAsync(PlaceOrderRequest request, CancellationToken ct)
    {
        var order = Order.Place(request.CustomerId, request.Lines.Select(l => (l.ProductId, l.Quantity)));
        db.Orders.Add(order);
        await db.SaveChangesAsync(ct);
        return new PlaceOrderResponse(order.Id);
    }
}

// Features/Orders/PlaceOrder/PlaceOrderEndpoint.cs
internal static class PlaceOrderEndpoint
{
    public static void Map(IEndpointRouteBuilder app) =>
        app.MapPost("/orders", async (PlaceOrderRequest request, PlaceOrderHandler handler, CancellationToken ct) =>
        {
            var response = await handler.HandleAsync(request, ct);
            return TypedResults.Created($"/orders/{response.OrderId}", response);
        });
}

// Features/Orders/OrdersEndpoints.cs
internal static class OrdersEndpoints
{
    public static IEndpointRouteBuilder MapOrders(this IEndpointRouteBuilder app)
    {
        PlaceOrderEndpoint.Map(app);
        GetOrderEndpoint.Map(app);
        return app;
    }
}
```

**Don't:** call another slice's handler or reuse its response.

```csharp
internal sealed class ReorderHandler(PlaceOrderHandler placeOrder)   // couples two slices
{
    public Task<PlaceOrderResponse> HandleAsync(ReorderRequest request, CancellationToken ct) =>
        placeOrder.HandleAsync(new PlaceOrderRequest(request.CustomerId, request.Lines), ct);
}
```
