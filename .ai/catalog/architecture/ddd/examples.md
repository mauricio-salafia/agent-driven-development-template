# Domain-driven design – examples

**Do: the aggregate guards its invariant, references others by ID and raises the event.**

```csharp
public readonly record struct OrderId(Guid Value);
public readonly record struct CustomerId(Guid Value);

public sealed class Order : AggregateRoot   // base class collects events in Raise()
{
    private readonly List<OrderLine> _lines = [];

    public OrderId Id { get; }
    public CustomerId CustomerId { get; }      // another aggregate, by ID
    public OrderStatus Status { get; private set; }
    public IReadOnlyCollection<OrderLine> Lines => _lines.AsReadOnly();

    public void Ship()
    {
        if (Status != OrderStatus.Paid)
            throw new DomainException("Only paid orders can be shipped.");
        Status = OrderStatus.Shipped;
        Raise(new OrderShipped(Id));
    }
}
```

**Do: the application service orchestrates and decides nothing.**

```csharp
public sealed class ShipOrderHandler(IOrderRepository orders, IUnitOfWork unitOfWork)
{
    public async Task HandleAsync(ShipOrderCommand command, CancellationToken ct)
    {
        var order = await orders.GetByIdAsync(new OrderId(command.OrderId), ct)
            ?? throw new NotFoundException(command.OrderId);
        order.Ship();
        await unitOfWork.SaveChangesAsync(ct);   // saves and dispatches OrderShipped
    }
}
```

**Don't:** public setters, navigation to another aggregate, the rule in the handler.

```csharp
public class Order { public OrderStatus Status { get; set; } public Customer Customer { get; set; } = null!; }

if (order.Status == OrderStatus.Paid) order.Status = OrderStatus.Shipped;   // in the handler; no event
```
