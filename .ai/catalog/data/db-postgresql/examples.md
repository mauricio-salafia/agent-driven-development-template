# PostgreSQL – examples

**Do: identity key, `timestamptz`, `jsonb` with GIN, indexed foreign key.**

```sql
CREATE TABLE sales.orders (
    id          bigint GENERATED ALWAYS AS IDENTITY CONSTRAINT pk_orders PRIMARY KEY,
    customer_id bigint NOT NULL CONSTRAINT fk_orders_customers REFERENCES sales.customers (id),
    reference   text NOT NULL,
    attributes  jsonb NOT NULL DEFAULT '{}',
    created_at  timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX ix_orders_customer_id ON sales.orders (customer_id);
CREATE INDEX ix_orders_attributes ON sales.orders USING gin (attributes jsonb_path_ops);
```

**Do: snake_case names and a concurrent index with EF Core.**

```csharp
builder.Services.AddDbContext<SalesDbContext>(options => options
    .UseNpgsql(builder.Configuration.GetConnectionString("Sales"))
    .UseSnakeCaseNamingConvention());

// In OnModelCreating
modelBuilder.Entity<Order>().HasIndex(o => o.Reference).IsCreatedConcurrently();
```

**Do: add a constraint to a large table without a long lock.**

```sql
SET LOCAL lock_timeout = '5s';
ALTER TABLE sales.order_lines
    ADD CONSTRAINT fk_order_lines_orders FOREIGN KEY (order_id) REFERENCES sales.orders (id) NOT VALID;
-- later, in its own migration
ALTER TABLE sales.order_lines VALIDATE CONSTRAINT fk_order_lines_orders;
```

**Don't:** `id serial`, `created_at timestamp` for an instant, writing `DateTime.Now` to a `timestamptz` column, `CREATE INDEX CONCURRENTLY` inside a transaction, or `SET search_path` behind PgBouncer in transaction mode.
