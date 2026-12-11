# Dapper – examples

**Do: parameters, explicit columns, cancellation, transaction.**

```csharp
private const string SelectOrder = """
    SELECT o.Id, o.Number, o.CreatedAt, c.Id, c.Name
    FROM dbo.Orders o JOIN dbo.Customers c ON c.Id = o.CustomerId
    WHERE o.Id = @Id
    """;

public async Task<Order?> GetAsync(Guid id, CancellationToken ct)
{
    await using var connection = await dataSource.OpenConnectionAsync(ct); // DbDataSource
    var rows = await connection.QueryAsync<Order, Customer, Order>(
        new CommandDefinition(SelectOrder, new { Id = id }, cancellationToken: ct),
        (order, customer) => { order.Customer = customer; return order; },
        splitOn: "Id"); // the second Id column starts Customer
    return rows.SingleOrDefault();
}

public Task<int> RenameAsync(DbConnection cn, DbTransaction tx, Guid id, string name, CancellationToken ct) =>
    cn.ExecuteAsync(new CommandDefinition(
        "UPDATE dbo.Customers SET Name = @name WHERE Id = @id", new { id, name }, tx, cancellationToken: ct));
```

**Do: a type handler for a value object.**

```csharp
public sealed class EmailHandler : SqlMapper.TypeHandler<Email>
{
    public override void SetValue(IDbDataParameter parameter, Email? value) => parameter.Value = (object?)value?.Value ?? DBNull.Value;
    public override Email? Parse(object value) => new Email((string)value);
}
// At startup: SqlMapper.AddTypeHandler(new EmailHandler());
```

**Don't:** concatenate input or select everything.

```csharp
var rows = await cn.QueryAsync<Order>("SELECT * FROM dbo.Orders WHERE Number = '" + number + "'");
```
