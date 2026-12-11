# Flyway MongoDB migrations – examples

**Do: an idempotent JavaScript migration** (`mongosh`).

```javascript
// V3__create_orders.js
if (!db.getCollectionNames().includes("orders")) {
  db.createCollection("orders", {
    validator: { $jsonSchema: { bsonType: "object", required: ["customerId", "createdAt"] } },
    validationLevel: "strict",
    validationAction: "error"
  });
}
db.orders.createIndex({ customerId: 1, createdAt: -1 }, { name: "ix_orders_customerId_createdAt" });
```

**Do: a batched, re-runnable backfill** (JavaScript).

```javascript
// V4__backfill_order_status.js
let ids;
do {
  ids = db.orders.find({ status: { $exists: false } }, { _id: 1 }).limit(1000).toArray().map(d => d._id);
  if (ids.length > 0) {
    db.orders.updateMany({ _id: { $in: ids }, status: { $exists: false } }, { $set: { status: "open" } });
  }
} while (ids.length > 0);
```

**Do: a JSON migration is one database command.**

```json
{ "update": "orders",
  "updates": [ { "q": { "status": { "$exists": false } }, "u": { "$set": { "status": "open" } }, "multi": true } ] }
```

**Don't:** call `db.orders.drop()` in the release that stops reading the collection, mix `.js` and `.json` files, or start two pipeline jobs that both run `flyway migrate` on the same database.
