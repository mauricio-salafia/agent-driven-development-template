---
name: db-mysql
title: MySQL
area: data
version: 1.0.0
target: skill
description: "Engine, character set, data type, DDL and provider rules for MySQL 8. Use when designing tables, writing migrations or queries, or choosing and configuring the .NET driver or EF Core provider for a MySQL database."
requires: []
conflicts: []
stages: [tech-spec, plan, implement, code-review]
detect: ["MySqlConnector", "MySql.Data", "Pomelo.EntityFrameworkCore.MySql", "Microting.EntityFrameworkCore.MySql", "MySql.EntityFrameworkCore", "UseMySql", "mysql:"]
---

# MySQL

Rules specific to MySQL 8 with InnoDB: character sets, types, keys, DDL behaviour and the .NET providers.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `ef_provider` | Which EF Core provider, if any? | microting / pomelo / oracle / none | microting (maintained successor of Pomelo; EF Core 10+) |
| `collation` | Database collation | utf8mb4_0900_ai_ci / utf8mb4_0900_as_cs / utf8mb4_bin | utf8mb4_0900_ai_ci (MySQL 8 default) |

## Rules

- Use InnoDB for every table; never MyISAM or MEMORY (no transactions, no foreign keys, table-level locks).
- Create the database with `CHARACTER SET utf8mb4 COLLATE {{collation}}` and leave tables and columns on the database default. Never use `utf8` / `utf8mb3`.
- (collation=utf8mb4_0900_ai_ci) Expect case- and accent-insensitive comparisons and unique indexes (`'resume' = 'Résumé'`).
- Give every table an explicit primary key, preferably `BIGINT AUTO_INCREMENT`. InnoDB stores rows in primary key order, so do not use random UUIDs as the primary key.
- Store points in time as `DATETIME(6)` in UTC. Do not use `TIMESTAMP` for values after 2038-01-19 03:14:07 UTC (its upper limit), and remember it converts values through the session `time_zone`.
- Keep strict SQL mode: never remove `STRICT_TRANS_TABLES` or `ONLY_FULL_GROUP_BY` from `sql_mode`.
- Expect every DDL statement to commit the current transaction implicitly; never mix DDL with data changes that must be atomic (see `transactions`, `flyway-sql`).
- Add `ALGORITHM=INSTANT` or `ALGORITHM=INPLACE, LOCK=NONE` to `ALTER TABLE` on large tables, so the statement fails instead of silently copying and locking the table. Plan a maintenance window for changes that need `ALGORITHM=COPY`.
- Name constraints and indexes explicitly (`fk_orders_customers`, `ix_orders_reference`).
- (ef_provider=microting) Use `Microting.EntityFrameworkCore.MySql` (EF Core 10+). Pass a fixed version, `UseMySql(connectionString, new MySqlServerVersion(new Version(8, 4, 0)))`, instead of `ServerVersion.AutoDetect`, which opens a connection to detect it.
- (ef_provider=pomelo) `Pomelo.EntityFrameworkCore.MySql` supports EF Core 9 and earlier only; plan the move to `Microting.EntityFrameworkCore.MySql` before upgrading EF Core. Pass a fixed `MySqlServerVersion` instead of `ServerVersion.AutoDetect`.
- (ef_provider=oracle) Use Oracle's `MySql.EntityFrameworkCore` with `UseMySQL(...)`, and check that its version supports your EF Core version before upgrading.
- (ef_provider=none) Use `MySqlConnector` for ADO.NET and Dapper.
- Set `SslMode=VerifyFull` (or at least `Required`) in connection strings outside local development.

## Review checklist

- [ ] New tables use InnoDB, the database collation and an explicit primary key.
- [ ] Instants use `DATETIME(6)` in UTC, not `TIMESTAMP`.
- [ ] `ALTER TABLE` on large tables states `ALGORITHM` (and `LOCK`).
- [ ] No migration mixes DDL with data changes that must be atomic.
- [ ] `sql_mode` is not relaxed anywhere.

## Verification

- Integration tests against the production version (see `testcontainers`, image `mysql:<version>`).
- `EXPLAIN ANALYZE` for new queries on realistic data.
- `SELECT @@sql_mode, @@character_set_database, @@collation_database;` on each environment matches the rules.
