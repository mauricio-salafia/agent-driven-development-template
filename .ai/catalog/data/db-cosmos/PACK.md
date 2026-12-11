---
name: db-cosmos
title: Azure Cosmos DB
area: data
version: 1.0.0
target: skill
description: "Partitioning, request unit, consistency and client rules for Azure Cosmos DB for NoSQL with the .NET SDK or EF Core. Use when designing containers or items, writing queries, or configuring the Cosmos DB client."
requires: []
conflicts: []
stages: [tech-spec, plan, implement, code-review]
detect: ["Microsoft.Azure.Cosmos", "Microsoft.EntityFrameworkCore.Cosmos", "CosmosClient", "UseCosmos"]
---

# Azure Cosmos DB

Rules for Azure Cosmos DB for NoSQL: partition keys, request units (RU), consistency, concurrency and the client.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `access` | How does code reach Cosmos DB? | sdk / ef-core | sdk (direct control of partition keys, RU and ETags) |
| `consistency` | Account default consistency level | session / bounded-staleness / strong / eventual / consistent-prefix | session (read-your-writes per client at low cost) |

## Rules

- Choose each container's partition key before creating it; it cannot be changed later. Pick a property with high cardinality, even distribution of storage and requests, and present in the filter of most queries. A logical partition holds at most 20 GB.
- Read a single item with a point read by `id` and partition key, never with a query.
- Give every hot-path query the partition key; cross-partition queries fan out to all physical partitions and cost more RU.
- Keep items small (at most 2 MB). Store growing collections as separate items, not as arrays in one item.
- Index only the paths you filter or sort on; exclude large unqueried paths in the indexing policy to cut write RU.
- Use `TransactionalBatch` for atomic changes to several items; it works only within one logical partition.
- Register one `CosmosClient` per account as a singleton for the application's lifetime.
- Authenticate with Microsoft Entra ID (`new CosmosClient(endpoint, tokenCredential)`) instead of account keys where the account allows it.
- Leave 429 retries to the SDK (by default 9 attempts and 30 seconds of waiting); tune `MaxRetryAttemptsOnRateLimitedRequests` / `MaxRetryWaitTimeOnRateLimitedRequests` instead of adding another retry loop (see `resilience`).
- Log `RequestCharge` for new operations and keep hot paths within an agreed RU budget.
- Use optimistic concurrency on every replace, upsert, patch or delete of shared items: send `IfMatchEtag` and handle `412 Precondition Failed` (see `concurrency`).
- Use TTL for expiring data: enable it on the container (`DefaultTimeToLive = -1` for per-item expiry) and set `ttl` on items, instead of delete jobs.
- Create databases and containers in infrastructure code or deployment, not with `CreateIfNotExistsAsync` on every request.
- (consistency=session) Read-your-writes holds only within one client; when the next request can reach another instance, pass the session token from the write response in `ItemRequestOptions.SessionToken`.
- (access=sdk) Use `ReadItemAsync<T>(id, new PartitionKey(pk))` for point reads and set `QueryRequestOptions.PartitionKey` on queries.
- (access=ef-core) Configure the partition key with `HasPartitionKey(...)`. Filter on `id` and the partition key (or use `WithPartitionKey(...)`) so EF Core 9+ uses point reads or single-partition queries.
- (access=ef-core) Use async methods only; EF Core 9+ throws on synchronous I/O with Cosmos DB.

## Review checklist

- [ ] New containers state the partition key and why it fits the access patterns.
- [ ] Single-item reads are point reads; hot queries are single-partition.
- [ ] Shared-item writes use ETags.
- [ ] `CosmosClient` is a singleton; no keys in code or configuration files.
- [ ] No unbounded arrays inside items.

## Verification

- Integration tests against the Cosmos DB emulator (see `testcontainers`), asserting results and logging `RequestCharge` for new operations.
- Test that a stale ETag produces `412` and is handled.
- (optional) Azure Monitor metrics for normalized RU consumption and 429 responses after release.
