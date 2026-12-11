# Flyway SQL migrations – examples

**Do: one change, schema-qualified, named constraints** (PostgreSQL).

```sql
-- V202506031015__add_orders_shipped_at.sql
ALTER TABLE sales.orders ADD COLUMN shipped_at timestamptz NULL;
ALTER TABLE sales.orders
    ADD CONSTRAINT ck_orders_shipped_after_created
    CHECK (shipped_at IS NULL OR shipped_at >= created_at);
```

**Do: a non-transactional statement alone, with its script configuration file.**

```sql
-- V202506031020__index_orders_customer_id.sql
CREATE INDEX CONCURRENTLY ix_orders_customer_id ON sales.orders (customer_id);
```

```properties
# V202506031020__index_orders_customer_id.sql.conf
executeInTransaction=false
```

**Do: a repeatable script that can run again** (SQL Server).

```sql
-- R__sales_open_orders_view.sql
CREATE OR ALTER VIEW sales.open_orders AS
SELECT o.id, o.customer_id, o.created_at
FROM sales.orders AS o
WHERE o.status = N'Open';
```

**Don't:** start a script with `USE sales;`, add `FOREIGN KEY (customer_id) REFERENCES customers (id)` without a constraint name or schema, or drop the old column in the same release that stops using it.
