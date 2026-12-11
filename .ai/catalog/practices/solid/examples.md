# SOLID principles – examples

**Don't: switch on a type code (OCP) and break the base contract (LSP).**

```csharp
public decimal Shipping(Order order) => order.Method switch
{
    "standard" => 5m,
    "express" => 15m,
    _ => throw new ArgumentOutOfRangeException(nameof(order)), // every new method edits this
};

public sealed class ReadOnlyOrderRepository : IOrderRepository
{
    // FindAsync implemented
    public Task SaveAsync(Order order, CancellationToken ct) => throw new NotSupportedException(); // LSP
}
```

**Do: add a type per variant, and split the interface by role (ISP).**

```csharp
public interface IShippingRate
{
    string Method { get; }
    decimal For(Order order);
}

public sealed class ExpressShipping : IShippingRate
{
    public string Method => "express";
    public decimal For(Order order) => 15m;
}

public sealed class ShippingCalculator(IEnumerable<IShippingRate> rates)
{
    public decimal Shipping(Order order) => rates.Single(r => r.Method == order.Method).For(order);
}

public interface IOrderReader { Task<Order?> FindAsync(Guid id, CancellationToken ct); }
public interface IOrderWriter { Task SaveAsync(Order order, CancellationToken ct); }
```

**Don't: speculative abstraction.** An `IPriceCalculator` with one implementation, no I/O and no second use, or an `AbstractBaseService<T>` created "for later".
