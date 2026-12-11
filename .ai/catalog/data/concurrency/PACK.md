---
name: concurrency
title: Concurrency control
area: data
version: 1.0.0
target: skill
description: "Optimistic concurrency for stored data and HTTP updates (version tokens, ETag and If-Match), plus in-process and distributed locking. Use when adding or changing an update or delete of shared data, an endpoint that modifies a resource, or code that shares state between threads or instances."
requires: []
conflicts: []
stages: [tech-spec, plan, implement, code-review, tests]
detect: ["DbUpdateConcurrencyException", "IsRowVersion", "[Timestamp]", "If-Match", "ETag", "SemaphoreSlim"]
---

# Concurrency control

How concurrent writers are detected and how shared state is protected.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `require_if_match` | Require `If-Match` on PUT, PATCH and DELETE? | yes / no | yes (clients cannot skip the check) |
| `distributed_lock` | Distributed lock provider | none / redis / database | none (prefer version checks, unique constraints or one consumer per key) |

## Rules

- Protect every entity that more than one actor can change with an optimistic concurrency token. Read, change, then write with the token in the condition.
- SQL Server: a `rowversion` column (`[Timestamp] byte[]` or `IsRowVersion()`). PostgreSQL with Npgsql EF Core: a `uint` property mapped to `xmin` with `[Timestamp]` or `IsRowVersion()`. Cosmos DB: `_etag` (`UseETagConcurrency()` in EF Core, `ItemRequestOptions.IfMatchEtag` in the SDK).
- MongoDB and raw SQL: put the expected version in the filter (`WHERE Id = @Id AND Version = @Version`), increment it in the same write, and treat 0 matched rows (`MatchedCount == 0`) as a conflict.
- Return the token as a strong `ETag` on GET and on successful writes. Compare `If-Match` with it and return `412 Precondition Failed` on mismatch (RFC 9110). A weak ETag (`W/"..."`) never matches `If-Match`.
- (require_if_match=yes) Return `428 Precondition Required` (RFC 6585) for PUT, PATCH and DELETE without `If-Match`.
- (require_if_match=no) Without `If-Match`, require the version in the request body and return `409 Conflict` on mismatch.
- Map `DbUpdateConcurrencyException` in one place: `412` when the request carried `If-Match`, otherwise `409`, as Problem Details (see `error-handling`). Never `500`.
- Never resolve a conflict by reloading and overwriting (last write wins) unless the spec says so.
- Use pessimistic locks (`SELECT ... FOR UPDATE`, `UPDLOCK`) only with a reason written in the spec, inside a short transaction, never across user input or remote calls.
- In process, guard async critical sections with `SemaphoreSlim.WaitAsync(ct)` and `Release()` in `finally`. Never hold a `lock`, `Monitor` or `Mutex` across an `await`.
- Use `ConcurrentDictionary` or `Channel<T>` instead of locking shared collections. `GetOrAdd` can run the factory more than once; wrap side effects in `Lazy<T>`.
- In-process locks protect one process only; never rely on them when several instances run.
- (distributed_lock=none) Do not add distributed locks.
- (distributed_lock!=none) Give every distributed lock a lease (expiry) and a unique owner token, document the lease next to the code, and pass a fencing token that the protected resource checks.
- (distributed_lock=redis) Acquire with `SET key token NX PX <ms>`; release with a script that deletes only when the value still equals the token.
- (distributed_lock=database) Use locks that end with the transaction: `sp_getapplock` (owner `Transaction`) on SQL Server, `pg_try_advisory_xact_lock` on PostgreSQL.

## Spec inputs

- For each changed resource: the concurrency token, how clients send it (`If-Match` or body) and the conflict response.

## Review checklist

- [ ] New updatable entities have a concurrency token for their engine.
- [ ] Raw SQL and driver updates filter by version and check the affected count.
- [ ] Endpoints return `ETag` and answer stale `If-Match` with `412` (missing with `428` when required).
- [ ] `DbUpdateConcurrencyException` maps to `409` or `412`.
- [ ] No `lock` or `Monitor` spans an `await`; `SemaphoreSlim` is released in `finally`.
- [ ] Every pessimistic or distributed lock has a written reason, a short scope and a lease.

## Verification

- Integration test: two contexts load the same row and both save; the second fails with `DbUpdateConcurrencyException`.
- API test: stale `If-Match` returns `412`; a successful write returns a new `ETag`; a missing `If-Match` returns `428` when required.
- Concurrency test: parallel calls to an async critical section never overlap (counter or `Barrier`).
