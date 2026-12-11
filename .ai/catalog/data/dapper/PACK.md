---
name: dapper
title: Dapper
area: data
version: 1.0.0
target: skill
description: "Data access with Dapper over ADO.NET connections: parameters, connections and transactions, mapping and large results. Use when adding or changing SQL that runs through Dapper."
requires: []
conflicts: []
stages: [tech-spec, plan, implement, code-review, tests]
detect: ["Dapper", "DynamicParameters", "CommandDefinition", "SqlMapper"]
---

# Dapper

How SQL is written, parameterised and mapped when it runs through Dapper.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `sql_location` | Where is SQL text kept? | constants / embedded-resources | constants (next to the code that runs it, easy to review) |
| `column_names` | How are column names written? | pascal-case / snake-case | pascal-case (maps to properties without aliases) |

## Rules

- Pass every value as a parameter: an anonymous object (`new { id }`) or `DynamicParameters`. Never build SQL with concatenation, interpolation or `string.Format`. For a dynamic `ORDER BY` or column, map the input to an allow-list of fixed SQL fragments.
- Pass lists as one parameter (`WHERE Id IN @Ids`); Dapper expands it.
- Name every column; never `SELECT *`.
- (column_names=pascal-case) Keep column names equal to property names; alias the exceptions (`legacy_code AS Code`).
- (column_names=snake-case) Set `DefaultTypeMap.MatchNamesWithUnderscores = true` once at startup; do not alias column by column.
- Open one connection per unit of work with `await using` and let it close at the end. Never share a connection between concurrent operations or keep one in a singleton.
- Call async methods with a `CommandDefinition` that carries the `CancellationToken`: `QueryAsync<T>(new CommandDefinition(sql, args, transaction, cancellationToken: ct))`.
- Inside a transaction, pass the `transaction` to every command (SqlClient throws without it).
- Check the rows affected returned by `ExecuteAsync` when a write must hit a row; zero means not found or a version conflict (see `concurrency`).
- In multi-mapping queries, always set `splitOn` to the first column of each following type (the default is `Id`) and order the `SELECT` to match.
- (sql_location=constants) Keep each statement in a `const string` in the repository class; never in endpoints or handlers.
- (sql_location=embedded-resources) Keep each statement in a `.sql` embedded resource, loaded once and cached; never in endpoints or handlers.
- Map value objects with a `SqlMapper.TypeHandler<T>` registered once at startup with `SqlMapper.AddTypeHandler`; do not unpack them in each query.
- For `varchar` columns (SQL Server), pass strings as `new DbString { Value = code, IsAnsi = true, Length = 20 }` to avoid implicit conversions that skip indexes.
- Use buffered queries (the default) for bounded results. Stream large results with `QueryUnbufferedAsync<T>` (cancel with `WithCancellation(ct)`) and keep the connection open until enumeration ends.

## Spec inputs

- Each new statement: tables and columns, parameters, expected result size, and whether it runs inside a transaction.

## Review checklist

- [ ] Every value reaches SQL as a parameter; no concatenation or interpolation of input.
- [ ] No `SELECT *`; columns map to properties as configured.
- [ ] Connections are opened per unit of work with `await using`; none is shared or stored.
- [ ] Async calls use `CommandDefinition` with the `CancellationToken`; commands in a transaction pass it.
- [ ] Multi-mapping queries set `splitOn` explicitly.
- [ ] SQL sits where configured; value objects use registered type handlers.
- [ ] Large results are streamed, not buffered.

## Verification

- Integration test for each repository method against the real engine (see `testcontainers`), including a value with a quote (`O'Brien`) to prove parameterisation.
- Round-trip test (write, then read) for each type handler and multi-mapping query.
- Review the execution plan of new queries on realistic data (optional).
