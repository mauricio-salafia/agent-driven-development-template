# N-tier layered architecture – examples

**Do: Business holds the rule and maps; Presentation only translates HTTP.**

```csharp
// Business/OrderService.cs
public sealed class OrderService(IOrderRepository repository) : IOrderService
{
    public async Task<OrderDto> SubmitAsync(int orderId, CancellationToken ct)
    {
        var order = await repository.GetAsync(orderId, ct) ?? throw new OrderNotFoundException(orderId);
        if (order.LineCount == 0)
            throw new BusinessRuleException("An order needs at least one line.");

        order.Status = OrderStatus.Submitted;
        await repository.UpdateAsync(order, ct);
        return order.ToDto();
    }
}

// Presentation: Program.cs
app.MapPost("/orders/{id:int}/submit", async (int id, IOrderService orders, CancellationToken ct) =>
    TypedResults.Ok(await orders.SubmitAsync(id, ct)));
```

**Don't:** Presentation reaching Data Access with a business rule, or Business taking a UI type.

```csharp
app.MapPost("/orders/{id:int}/submit", async (int id, AppDbContext db) =>
{
    var order = await db.Orders.FindAsync(id);
    if (order!.LineCount == 0) return Results.BadRequest();   // business rule in Presentation
    order.Status = OrderStatus.Submitted;
    await db.SaveChangesAsync();
    return Results.Ok(order);                                  // entity leaves its layer
});

public Task ImportAsync(IFormFile file);   // in IOrderService: pass a Stream or a DTO instead
```
