# Result pattern – examples

**Do: a small own Result type and a service that returns it.**

```csharp
public enum ErrorType { Validation, NotFound, Conflict, BusinessRule, Forbidden }
public sealed record Error(string Code, string Message, ErrorType Type);

public sealed class Result<T>
{
    private Result(T? value, Error? error) => (Value, Error) = (value, error);
    public T? Value { get; }
    public Error? Error { get; }
    [MemberNotNullWhen(false, nameof(Error))] public bool IsSuccess => Error is null;
    public static Result<T> Ok(T value) => new(value, null);
    public static Result<T> Fail(Error error) => new(default, error);
}

public async Task<Result<Order>> CancelAsync(Guid id, CancellationToken ct)
{
    var order = await _orders.FindAsync(id, ct);
    if (order is null)
        return Result<Order>.Fail(new("order.not_found", "The order does not exist.", ErrorType.NotFound));
    if (order.IsShipped)
        return Result<Order>.Fail(new("order.already_shipped", "A shipped order cannot be cancelled.", ErrorType.BusinessRule));
    order.Cancel();
    return Result<Order>.Ok(order);
}
```

**Do: one mapping to Problem Details.**

```csharp
public static IResult ToProblem(this Error error) => TypedResults.Problem(
    title: error.Message,
    statusCode: error.Type switch
    {
        ErrorType.Validation => 400, // errors with fields use TypedResults.ValidationProblem
        ErrorType.NotFound => 404, ErrorType.Conflict => 409,
        ErrorType.BusinessRule => 422, ErrorType.Forbidden => 403,
        _ => throw new UnreachableException(),
    },
    extensions: new Dictionary<string, object?> { ["code"] = error.Code });
```

**Don't:** `throw new OrderNotFoundException()` in one method and return `Result.Fail` for the same case in another, or call `CancelAsync(id, ct);` without using its Result.
