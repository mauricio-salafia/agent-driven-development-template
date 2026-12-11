# MongoDB – examples

**Do: an ESR index for a real query, checked with `explain`** (`mongosh`).

```javascript
// Query: open orders of one tenant with total >= 100, newest first
db.orders.createIndex(
  { tenantId: 1, status: 1, createdAt: -1, total: 1 },   // equality, equality, sort, range
  { name: "ix_orders_tenant_status_created_total" });

db.orders.find({ tenantId: "t-42", status: "open", total: { $gte: 100 } })
  .sort({ createdAt: -1 })
  .explain("executionStats");
```

**Do: expire data with a TTL index and validate documents.**

```javascript
db.sessions.createIndex({ expiresAt: 1 }, { expireAfterSeconds: 0, name: "ttl_sessions_expiresAt" });

db.runCommand({
  collMod: "orders",
  validator: { $jsonSchema: {
    bsonType: "object",
    required: ["tenantId", "status", "createdAt"],
    properties: { status: { enum: ["open", "shipped", "cancelled"] } } } },
  validationLevel: "strict",
  validationAction: "error"
});
```

**Do: reject operator-like keys from user input** (C#).

```csharp
static bool IsSafeFieldName(string name) =>
    name.Length > 0 && !name.StartsWith('$') && !name.Contains('.');
```

**Don't:** push every order event into one `customer.events` array, query with `{ $where: "this.total > " + input }`, or page with `.skip(100000).limit(20)`.
