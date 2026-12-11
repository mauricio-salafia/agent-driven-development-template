---
name: mongodb-driver
title: MongoDB .NET/C# driver
area: data
version: 1.0.0
target: skill
description: "Data access with the MongoDB .NET/C# driver (MongoDB.Driver v3): client lifetime, typed queries and updates, indexes, document size, transactions, serialization and paging. Use when adding or changing code that reads or writes MongoDB collections."
requires: []
conflicts: []
stages: [tech-spec, plan, implement, code-review, tests]
detect: ["MongoDB.Driver", "IMongoClient", "IMongoCollection", "Builders<"]
---

# MongoDB .NET/C# driver

How application code reads and writes MongoDB through `MongoDB.Driver`.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `index_creation` | Where are indexes created? | migrations / startup | migrations (versioned and reviewed; no race between instances) |
| `write_concern` | Write concern for application writes | majority / w1 | majority (survives failover; server default since 5.0) |
| `element_names` | Element naming convention | camel-case / as-declared | camel-case (matches JSON APIs and other clients) |
| `guid_representation` | GUID representation | Standard / CSharpLegacy | Standard (BSON subtype 4, same in every driver) |

## Rules

- Register one `IMongoClient` as a singleton and inject `IMongoClient`, `IMongoDatabase` or `IMongoCollection<T>`. Never create a client per request.
- Use typed collections (`GetCollection<TDocument>`); use `BsonDocument` only for data without a schema.
- Build filters, updates, sorts and projections with `Builders<T>` or LINQ. Never parse JSON built from input (`BsonDocument.Parse`, string filters) and never use `$where` or `$function`.
- Change documents with update operators (`Builders<T>.Update.Set`, `Inc`, `Push`) or a version-checked `ReplaceOneAsync` (see `concurrency`).
- Project to the fields you need (`Builders<T>.Projection` or `.Project(x => new Dto(...))`).
- Back every new filter and sort with an index.
- (index_creation=migrations) Create indexes only in versioned migration scripts; application code never calls `Indexes.CreateOneAsync` or `CreateManyAsync`.
- (index_creation=startup) Create indexes at startup with `Indexes.CreateManyAsync` and named `CreateIndexModel<T>` definitions, before the app serves traffic.
- Keep documents far below the 16 MB BSON limit: no unbounded arrays. Move growing lists to their own collection or cap them with `PushEach(..., slice: -n)`.
- Use multi-document transactions only when one document cannot hold the change; they need a replica set or sharded cluster. Run them with `session.WithTransactionAsync` (it retries, so the callback must be safe to repeat), pass the session to every operation, and finish within the 60-second server default (`transactionLifetimeLimitSeconds`).
- (write_concern=majority) Set `w=majority` in the connection string; some topologies with an arbiter otherwise default to `w:1`.
- (write_concern=w1) Use `w:1` only for data you can lose on failover, and say so in the spec.
- (element_names=camel-case) Register `new ConventionPack { new CamelCaseElementNameConvention() }` with `ConventionRegistry.Register` once at startup, before any collection is used.
- Register `BsonSerializer.RegisterSerializer(new GuidSerializer(GuidRepresentation.{{guid_representation}}))` at startup. Driver v3 has no default GUID representation and throws when it serializes an unconfigured `Guid`.
- Page with a range filter on an indexed, unique sort key (`_id > lastId`, sorted by `_id`) and `Limit`; never use a large `Skip`.
- Pass the `CancellationToken` to every async call (`ToListAsync(ct)`, `InsertOneAsync(doc, cancellationToken: ct)`).

## Spec inputs

- Collections touched, document shape and which arrays can grow, the index for each new query, and whether a transaction is needed.

## Review checklist

- [ ] One `IMongoClient` singleton; collections are typed.
- [ ] Filters, updates and projections use `Builders<T>` or LINQ; no JSON strings from input.
- [ ] Each new query and sort has an index, created where configured.
- [ ] No array grows without bound.
- [ ] Transactions use `WithTransactionAsync` and pass the session to every operation.
- [ ] Paging uses a range filter, not a large `Skip`.
- [ ] Every async call receives the `CancellationToken`.

## Verification

- Integration tests against a real MongoDB single-node replica set, so transactions work (see `testcontainers`).
- Startup test: a `Guid` and element names round-trip with the configured representation and convention.
- Check new queries with `explain("executionStats")` in `mongosh`: `IXSCAN`, no `COLLSCAN` (optional).
- Run test servers with `--setParameter notablescan=1` so unindexed queries fail (optional).
