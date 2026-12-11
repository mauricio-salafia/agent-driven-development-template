---
name: db-mongodb
title: MongoDB
area: data
version: 1.0.0
target: skill
description: "Document design, indexing, validation and deployment rules for MongoDB. Use when designing collections or documents, adding queries or indexes, or changing schema validation or deployment topology for a MongoDB database."
requires: []
conflicts: []
stages: [tech-spec, plan, implement, code-review]
detect: ["MongoDB.Driver", "mongodb://", "mongodb+srv://", "mongo:", "$jsonSchema"]
---

# MongoDB

Rules for designing MongoDB collections and documents, their indexes and validation, independent of the driver (see `mongodb-driver` for .NET code).

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `validation` | Schema validation level for collections | strict / moderate / none | strict (every insert and update is checked) |
| `topology` | Deployment topology | replica-set / sharded-cluster | replica-set (enough for most workloads; supports transactions and change streams) |

## Rules

- Design each collection from its access patterns: list the queries and updates first, then shape documents so each hot read is one document or one indexed query.
- Embed data that is read together and owned by the parent and stays bounded; reference data that is shared, large or grows without limit.
- Never let an array grow without bound (comments, events, history); use a separate collection or buckets of fixed size. A document cannot exceed 16 MiB; use GridFS for files.
- Back every query pattern with an index. Order compound index keys by the ESR guideline: equality fields, then sort fields, then range fields.
- Name indexes explicitly and create them only through reviewed code or migrations (see `mongodb-driver`, `flyway-mongodb`), never by hand in production.
- Paginate with a range on an indexed key (`{ _id: { $gt: lastId } }`) instead of large `skip` values.
- Use a TTL index (`expireAfterSeconds`) for data that expires. Deletion runs in the background about every 60 seconds, so filter out expired documents when exact expiry matters.
- (validation!=none) Give each collection a `$jsonSchema` validator with `validationLevel: "{{validation}}"` and `validationAction: "error"`; change it only through a versioned migration.
- (validation=moderate) Expect updates to documents that already fail validation to go unchecked; fix those documents with a backfill.
- Run on a replica set, also in tests (a single-node replica set is enough); a standalone server supports neither transactions nor change streams.
- (topology=sharded-cluster) Choose a shard key with high cardinality, low frequency of any single value and non-monotonic values (or a hashed key), and include it in the filter of hot queries to avoid scatter-gather.
- Keep the default write concern `majority` for business data; never lower it to `w: 1` for speed.
- Never use `$where`, `$function`, `$accumulator` or `mapReduce` with user input; use `$expr` and aggregation operators.
- Reject user-supplied field names that start with `$` or contain `.` before building documents or filters (see `mongodb-driver` for typed filters).

## Review checklist

- [ ] Each new query has an index whose key order follows ESR.
- [ ] No array can grow without bound; documents stay far below 16 MiB.
- [ ] Validator changes are versioned migrations.
- [ ] No server-side JavaScript; user-supplied keys are checked for `$` and `.`.
- [ ] Expiring data uses a TTL index instead of a delete job.

## Verification

- `explain("executionStats")` for each new query on realistic data: an `IXSCAN`, no in-memory sort, `totalDocsExamined` close to `nReturned`.
- Integration tests against a replica set of the production version (see `testcontainers`).
- (optional) `$indexStats` to find unused indexes before adding new ones.
