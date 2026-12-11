---
name: transactions
title: Database transactions
area: data
version: 1.0.0
target: skill
description: "Unit-of-work boundaries, transaction scope and isolation for relational databases with EF Core and ADO.NET. Use when adding or changing a command, handler or job that writes to the database, or when choosing an isolation level."
requires: []
conflicts: []
stages: [tech-spec, plan, implement, code-review, tests]
detect: ["BeginTransactionAsync", "TransactionScope", "IsolationLevel", "CreateExecutionStrategy", "IUnitOfWork"]
---

# Database transactions

Where a unit of work starts and ends, and what may run inside it.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `uow_boundary` | Where is the unit of work committed? | command-handler / request | command-handler (one place per use case; works for HTTP, messages and jobs) |

## Rules

- Commit one unit of work per command, message or job; a failure rolls back all of it.
- (uow_boundary=command-handler) Call `SaveChangesAsync` (or commit) once, at the end of the command handler. Repositories and domain services never commit.
- (uow_boundary=request) Commit once per request in a single filter or middleware; endpoints and services never commit.
- Rely on `SaveChangesAsync` being transactional. Open an explicit transaction (`BeginTransactionAsync`) only to combine several saves, raw SQL or `ExecuteUpdate` into one atomic change.
- With a retrying execution strategy (`EnableRetryOnFailure`), run explicit transactions inside `db.Database.CreateExecutionStrategy().ExecuteAsync(...)`; the whole delegate, including reads, must be safe to re-run.
- Make commit-unknown failures safe: client-generated keys in the form the active `db-*` pack prescribes (for example `Guid.CreateVersion7()` on .NET 9+ for PostgreSQL, a sequential GUID on SQL Server) or `ExecuteInTransactionAsync` with a `verifySucceeded` check.
- Keep transactions short: no HTTP calls, broker publishes, e-mails, file I/O or user waits inside. Record outgoing messages with the `outbox` pack.
- Use Read Committed (the SQL Server and PostgreSQL default). Raise isolation (`RepeatableRead`, `Serializable`, `Snapshot`) only with a written reason and a retry on serialization failure or deadlock.
- Never use Read Uncommitted or `NOLOCK`.
- Engine isolation settings (for example SQL Server's `READ_COMMITTED_SNAPSHOT`) belong to the active `db-*` pack; change them only through a reviewed migration script.
- Use `TransactionScope` only when an API requires it: create it with `TransactionScopeAsyncFlowOption.Enabled` and an explicit `IsolationLevel.ReadCommitted` (its default is `Serializable`), and call `Complete()`.
- Never use distributed transactions: one transaction touches one database, and `TransactionManager.ImplicitDistributedTransactions` stays `false`. Coordinate across services with messages (see `outbox`).
- When Dapper or ADO.NET joins an EF Core transaction, pass `db.Database.GetDbConnection()` and `db.Database.CurrentTransaction!.GetDbTransaction()`.
- Dispose transactions with `await using`; an uncommitted transaction rolls back on dispose.
- MongoDB transactions follow `mongodb-driver`.

## Spec inputs

- For each command: the unit-of-work boundary, the tables written, and any isolation level above Read Committed with its reason.

## Review checklist

- [ ] One commit per command, request or message, at the configured boundary.
- [ ] No remote call, publish or e-mail inside an open transaction.
- [ ] Explicit transactions run inside the execution strategy when retries are enabled.
- [ ] Isolation above Read Committed has a written reason; no `NOLOCK` or Read Uncommitted.
- [ ] `TransactionScope` uses async flow, Read Committed and `Complete()`; no distributed transactions.

## Verification

- Integration test against the real engine: a failure after the first write leaves no rows behind (see `testcontainers`).
- Integration test with the retrying execution strategy enabled, so a missing `ExecuteAsync` wrapper throws `InvalidOperationException`.
- Set PostgreSQL `idle_in_transaction_session_timeout` in test environments to expose long transactions (optional).
