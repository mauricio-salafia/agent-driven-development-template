---
name: flyway-sql
title: Flyway SQL migrations
area: data
version: 1.0.0
target: instructions
applyTo: "**/db/migration/**/*.sql"
description: "Rules for writing Flyway SQL migration scripts for relational databases. Use when adding or reviewing a versioned or repeatable SQL migration."
requires: [flyway]
conflicts: []
stages: [implement, code-review]
detect: ["**/db/migration/**/V*__*.sql", "**/db/migration/**/R__*.sql"]
---

# Flyway SQL migrations

How to write the SQL scripts that Flyway applies to a relational database.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `engine` | Which database engine do the scripts target? | postgresql / sqlserver / mysql | postgresql |
| `batch_size` | Rows changed per batch in large data changes | 1000 / 5000 / 10000 | 1000 (short locks, small log growth) |

## Rules

- Put one logical change in each script (one table, one index set, one data fix), and describe it in the file name.
- Do not write `USE <database>`, `\c` or connection statements; Flyway connects to the configured database.
- Do not write `BEGIN`, `COMMIT` or `ROLLBACK`; Flyway runs each script in its own transaction.
- Qualify every object with its schema (`sales.orders`), or with `${flyway:defaultSchema}` when the schema differs per environment.
- Name every constraint and index explicitly (`pk_orders`, `fk_order_lines_orders`, `ix_orders_customer_id`); later scripts must find them by name.
- (engine=postgresql) Rely on transactional DDL: a failed script rolls back completely, so a script may hold several related DDL statements.
- (engine=sqlserver) Rely on transactional DDL for tables, columns, constraints and indexes; keep statements that SQL Server refuses inside a transaction (for example `ALTER DATABASE`) in their own non-transactional script.
- (engine=mysql) Put at most one DDL statement in a script: MySQL commits after each DDL statement, so a failed script leaves partial changes that must be cleaned up by hand before `flyway repair`.
- (engine=postgresql) Write repeatable scripts with `CREATE OR REPLACE VIEW` / `FUNCTION` / `PROCEDURE`.
- (engine=sqlserver) Write repeatable scripts with `CREATE OR ALTER VIEW` / `PROCEDURE` / `FUNCTION` / `TRIGGER`.
- (engine=mysql) Write repeatable scripts with `CREATE OR REPLACE VIEW`, and `DROP PROCEDURE IF EXISTS` / `DROP FUNCTION IF EXISTS` before `CREATE`.
- Put a statement that cannot run in a transaction (for example PostgreSQL `CREATE INDEX CONCURRENTLY`) alone in its own script, with a script configuration file `<script file name>.conf` next to it that contains `executeInTransaction=false`. Keep `mixed = false`.
- Change more than {{batch_size}} rows in batches of {{batch_size}}, each committed separately (a non-transactional script or a separate backfill job), and make the change re-runnable (`WHERE shipped_at IS NULL`).
- Add `NOT NULL` columns to populated tables with a default, or as nullable followed by a backfill and a later constraint.
- Drop or narrow columns and tables only as the contract step of expand and contract (see `flyway`), after no deployed code uses them.
- Insert reference data only. No environment-specific data, test users or secrets; use Flyway placeholders (`${name}`) for values that differ per environment.

## Review checklist

- [ ] The script makes one logical change, and no applied script is modified.
- [ ] Objects are schema-qualified; constraints and indexes have explicit names.
- [ ] No `USE`, `BEGIN`, `COMMIT` or `ROLLBACK` statements.
- [ ] Non-transactional statements are alone in a script with `executeInTransaction=false`.
- [ ] Large data changes are batched and re-runnable.
- [ ] Destructive statements belong to a planned contract step.

## Verification

- CI: `flyway migrate` and then `flyway validate` on a disposable database of the same engine and major version (see `testcontainers`).
- Run a changed repeatable script twice on that database to prove it re-runs cleanly.
- (optional) Lint scripts with SQLFluff using the matching dialect (`postgres`, `tsql`, `mysql`).
