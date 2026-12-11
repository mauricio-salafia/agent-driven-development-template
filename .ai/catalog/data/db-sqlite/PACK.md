---
name: db-sqlite
title: SQLite
area: data
version: 1.0.0
target: skill
description: "Rules for SQLite through Microsoft.Data.Sqlite and EF Core: journal mode, concurrency, foreign keys, in-memory databases and migration limits. Use when a project stores data in SQLite or uses SQLite for local development or tests."
requires: []
conflicts: []
stages: [tech-spec, plan, implement, code-review, tests]
detect: ["Microsoft.Data.Sqlite", "Microsoft.EntityFrameworkCore.Sqlite", "UseSqlite", "*.db", "*.sqlite"]
---

# SQLite

Rules specific to SQLite with Microsoft.Data.Sqlite and the EF Core SQLite provider.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `usage` | What is SQLite used for? | embedded-production / dev-test-only | embedded-production (test against the engine you ship) |
| `access` | How does code reach the database? | ef-core / ado-net | ef-core |

## Rules

- (usage=dev-test-only) Do not use SQLite to test queries, migrations, transactions or concurrency of the production engine; run those integration tests on the production engine (see `testcontainers`).
- (usage=dev-test-only) Keep SQLite-specific SQL out of shared code. With EF Core, keep one migrations assembly per provider.
- (usage=embedded-production) Store the database file in the per-user application data folder (for example `Environment.SpecialFolder.LocalApplicationData`), never next to the executable, in a temp folder or on a network share.
- (usage=embedded-production) Back up with `SqliteConnection.BackupDatabase(...)` or `VACUUM INTO`, never by copying the files while the database is open.
- Use WAL journal mode (`PRAGMA journal_mode = WAL;`, stored in the database file; EF Core sets it when it creates the database). Do not combine WAL with `Cache=Shared`.
- Expect one writer at a time. Keep write transactions short and never hold one open across slow I/O; other writers wait up to the command timeout (30 seconds by default) and then fail with `SQLITE_BUSY`.
- Do not share a `SqliteConnection` between threads; open one per unit of work and rely on connection pooling (on by default).
- Make sure foreign keys are enforced: the bundled `e_sqlite3` library enables them by default; with any other native library add `Foreign Keys=True` to the connection string.
- In tests, keep one connection open for the whole test when using `Data Source=:memory:`; the database is deleted when that connection closes. Share one in-memory database between connections with `Data Source=<name>;Mode=Memory;Cache=Shared`.
- (access=ef-core) Expect table rebuilds: `AlterColumn`, `DropColumn`, `AddForeignKey`, `AddPrimaryKey` and similar operations copy the table. An operation on an object that is not in the model (for example one created with raw SQL) throws `NotSupportedException`.
- (access=ef-core) Use UTC `DateTime` instead of `DateTimeOffset`; comparisons and ordering on `DateTimeOffset`, `TimeSpan` and `ulong` are not translated to SQL.
- (access=ef-core) Apply migrations with `dotnet ef database update` or `Migrate()`; SQLite cannot run idempotent scripts. If a crash leaves a row in `__EFMigrationsLock` (EF Core 9+), delete it before migrating again.
- (access=ado-net) Always use parameters (`command.Parameters.AddWithValue("$id", id)`); never concatenate values into SQL.

## Review checklist

- [ ] No connection is shared between threads; write transactions are short.
- [ ] WAL is on and not combined with `Cache=Shared`.
- [ ] Foreign keys are enforced on every connection.
- [ ] In-memory test databases keep a connection open for the whole test.
- [ ] EF Core migrations are checked for table rebuilds and unsupported operations.

## Verification

- Integration test: write from two connections at once and assert that neither fails before the timeout.
- `PRAGMA journal_mode;` returns `wal` and `PRAGMA foreign_keys;` returns `1` on a production-like connection.
- When SQLite is used only for development and tests: a CI job runs the same integration tests on the production engine.
