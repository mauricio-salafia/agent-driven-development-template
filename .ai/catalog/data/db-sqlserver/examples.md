# SQL Server – examples

**Do: explicit types, named constraints, indexed foreign key.**

```sql
CREATE TABLE sales.Orders
(
    Id         bigint IDENTITY(1, 1) NOT NULL CONSTRAINT PK_Orders PRIMARY KEY CLUSTERED,
    CustomerId bigint            NOT NULL CONSTRAINT FK_Orders_Customers REFERENCES sales.Customers (Id),
    Reference  nvarchar(32)      NOT NULL,
    Status     nvarchar(16)      NOT NULL,
    Total      decimal(18, 2)    NOT NULL,
    CreatedAt  datetimeoffset(3) NOT NULL CONSTRAINT DF_Orders_CreatedAt DEFAULT SYSDATETIMEOFFSET(),
    RowVersion rowversion        NOT NULL
);
CREATE INDEX IX_Orders_CustomerId ON sales.Orders (CustomerId);
```

**Do: set-based procedure with `SET NOCOUNT ON`.**

```sql
CREATE OR ALTER PROCEDURE sales.CloseStaleOrders @CutOff datetimeoffset(3)
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE sales.Orders
    SET Status = N'Closed'
    WHERE Status = N'Open' AND CreatedAt < @CutOff;
END;
```

**Do: parameterised dynamic SQL with an allow-listed, quoted identifier.**

```sql
IF @SortColumn NOT IN (N'CreatedAt', N'Total') THROW 50001, N'Invalid sort column.', 1;
DECLARE @sql nvarchar(max) = N'SELECT Id, Reference FROM sales.Orders WHERE CustomerId = @CustomerId ORDER BY '
    + QUOTENAME(@SortColumn) + N' DESC;';
EXEC sp_executesql @sql, N'@CustomerId bigint', @CustomerId = @CustomerId;
```

**Don't:** `CreatedAt datetime`, `Reference nvarchar(max)`, `Id uniqueidentifier DEFAULT NEWID() PRIMARY KEY CLUSTERED`, `SELECT ... FROM sales.Orders WITH (NOLOCK)`, or a `CURSOR` that updates one row per iteration.
