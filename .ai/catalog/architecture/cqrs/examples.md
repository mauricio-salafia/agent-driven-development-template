# Command Query Responsibility Segregation – examples

**Do: the command returns the new ID; the query projects without tracking** (hand-written handler interfaces, EF Core).

```csharp
public sealed record PlaceOrderCommand(Guid CustomerId, IReadOnlyList<OrderLineDto> Lines);

public sealed class PlaceOrderCommandHandler(AppDbContext db) : ICommandHandler<PlaceOrderCommand, Guid>
{
    public async Task<Guid> HandleAsync(PlaceOrderCommand command, CancellationToken ct)
    {
        var order = Order.Place(command.CustomerId, command.Lines);
        db.Orders.Add(order);
        await db.SaveChangesAsync(ct);
        return order.Id;
    }
}

public sealed record GetOrderQuery(Guid OrderId);

public sealed class GetOrderQueryHandler(AppDbContext db) : IQueryHandler<GetOrderQuery, OrderDto?>
{
    public Task<OrderDto?> HandleAsync(GetOrderQuery query, CancellationToken ct) =>
        db.Orders.AsNoTracking()
            .Where(o => o.Id == query.OrderId)
            .Select(o => new OrderDto(o.Id, o.Status, o.Total))
            .SingleOrDefaultAsync(ct);
}
```

**Do: validation once, as a decorator** (FluentValidation).

```csharp
public sealed class ValidationDecorator<TCommand, TResult>(
    ICommandHandler<TCommand, TResult> inner, IEnumerable<IValidator<TCommand>> validators)
    : ICommandHandler<TCommand, TResult>
{
    public async Task<TResult> HandleAsync(TCommand command, CancellationToken ct)
    {
        foreach (var validator in validators)
            await validator.ValidateAndThrowAsync(command, ct);
        return await inner.HandleAsync(command, ct);
    }
}
```

**Don't:** return a read model from a command, or write from a query.

```csharp
public async Task<OrderDto> HandleAsync(GetOrderQuery query, CancellationToken ct)
{
    var order = await db.Orders.FindAsync([query.OrderId], ct);
    order!.LastViewedAt = DateTimeOffset.UtcNow;   // side effect in a query
    await db.SaveChangesAsync(ct);
    return order.ToDto();
}
```
