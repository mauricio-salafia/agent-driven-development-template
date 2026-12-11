# MySQL – examples

**Do: InnoDB, utf8mb4, explicit key, `DATETIME(6)` in UTC.**

```sql
CREATE DATABASE sales CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;

CREATE TABLE sales.orders (
    id          BIGINT      NOT NULL AUTO_INCREMENT,
    customer_id BIGINT      NOT NULL,
    reference   VARCHAR(32) NOT NULL,
    created_at  DATETIME(6) NOT NULL,
    CONSTRAINT pk_orders PRIMARY KEY (id),
    CONSTRAINT fk_orders_customers FOREIGN KEY (customer_id) REFERENCES sales.customers (id)
) ENGINE = InnoDB;
```

**Do: state the online DDL algorithm so a table copy fails fast.**

```sql
ALTER TABLE sales.orders ADD COLUMN shipped_at DATETIME(6) NULL, ALGORITHM = INSTANT;
ALTER TABLE sales.orders ADD INDEX ix_orders_reference (reference), ALGORITHM = INPLACE, LOCK = NONE;
```

**Do: fixed server version with the Pomelo-family provider.**

```csharp
builder.Services.AddDbContext<SalesDbContext>(options => options.UseMySql(
    builder.Configuration.GetConnectionString("Sales"),
    new MySqlServerVersion(new Version(8, 4, 0))));
```

**Don't:** `DEFAULT CHARSET=utf8`, `created_at TIMESTAMP` for dates that may pass 2038, `ServerVersion.AutoDetect(connectionString)` at startup, or `SET SESSION sql_mode = ''` to make an insert pass.
