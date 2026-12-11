---
name: db-sqlserver
title: SQL Server
area: data
version: 1.0.0
target: skill
description: "Schema, data type, key, indexing and T-SQL rules for Microsoft SQL Server and Azure SQL Database. Use when designing tables, writing migrations, queries or stored procedures, or configuring access to a SQL Server database."
requires: []
conflicts: []
stages: [tech-spec, plan, implement, code-review]
detect: ["Microsoft.Data.SqlClient", "Microsoft.EntityFrameworkCore.SqlServer", "UseSqlServer", "*.sqlproj", "mcr.microsoft.com/mssql/server"]
---

# SQL Server

Rules specific to SQL Server and Azure SQL Database: types, keys, indexes, isolation and T-SQL.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `key_type` | Clustered primary key type | int-identity / bigint-identity / sequential-guid | bigint-identity (narrow, ever-increasing, no overflow) |
| `rcsi` | Is READ_COMMITTED_SNAPSHOT on? | on / off | on (readers do not block writers; Azure SQL default) |
| `collation` | Case sensitivity of the database collation | case-insensitive / case-sensitive | case-insensitive (SQL Server and Azure SQL default) |

## Rules

- Store points in time as `datetimeoffset`, or as UTC in `datetime2`; use `date` for dates. Never use `datetime` or `smalldatetime` in new work.
- Use `nvarchar(n)` with an explicit length for text. Use `nvarchar(max)` only for unbounded content; it cannot be an index key column.
- Use `decimal(p, s)` for money and exact quantities, never `float` or `real`.
- Use a `rowversion` column as the optimistic concurrency token (see `concurrency`).
- (key_type=int-identity) Cluster each table on an `int IDENTITY` primary key.
- (key_type=bigint-identity) Cluster each table on a `bigint IDENTITY` primary key.
- (key_type=sequential-guid) Cluster on a `uniqueidentifier` key with sequential values: EF Core's default client-side generator or a `NEWSEQUENTIALID()` default. Never `NEWID()`, `Guid.NewGuid()` or `Guid.CreateVersion7()` (not sequential in SQL Server's sort order).
- Name constraints and indexes explicitly (`PK_Orders`, `FK_Orders_Customers`, `IX_Orders_CustomerId`).
- Create an index on every foreign key column; SQL Server does not create one.
- Start every stored procedure and trigger with `SET NOCOUNT ON;`.
- Use set-based statements; no cursors or row-by-row loops for work one `INSERT ... SELECT` or `UPDATE` can do.
- Build dynamic SQL only with `sp_executesql` and parameters; wrap allow-listed identifiers in `QUOTENAME`.
- Give parameters the column's exact type and length; an `nvarchar` parameter compared with a `varchar` column causes an implicit conversion and prevents index seeks.
- (rcsi=on) Turn on read committed snapshot with `ALTER DATABASE ... SET READ_COMMITTED_SNAPSHOT ON` (off by default on SQL Server, on in Azure SQL Database; see `transactions`). Reads no longer wait for writers, so protect read-then-write logic with a concurrency token or `WITH (UPDLOCK, HOLDLOCK)`.
- (rcsi=off) Expect readers and writers to block each other; access tables in the same order everywhere to limit deadlocks.
- (collation=case-insensitive) Expect `'abc' = 'ABC'` in comparisons and unique indexes; do not lower-case values for lookups.
- (collation=case-sensitive) Normalise case-insensitive values (email addresses, codes) before storing and comparing them.
- Use `Microsoft.Data.SqlClient`, not the deprecated `System.Data.SqlClient`. Keep `Encrypt=True` (the default since version 4.0) and set `TrustServerCertificate=True` only for local development.

## Review checklist

- [ ] No `datetime`, `float` for money, or `nvarchar(max)` for bounded text.
- [ ] The clustered key follows the configured key type.
- [ ] Foreign key columns are indexed; constraints and indexes are named.
- [ ] Procedures start with `SET NOCOUNT ON`; no cursors for set-based work.
- [ ] Dynamic SQL uses `sp_executesql` with parameters.
- [ ] Connection strings keep encryption and certificate validation on.

## Verification

- Integration tests against the production major version (see `testcontainers`, image `mcr.microsoft.com/mssql/server`).
- Check the actual execution plan of new queries on realistic data: no unexpected scans, no implicit conversion warnings.
- (optional) Query Store to compare plans and durations before and after a release.
