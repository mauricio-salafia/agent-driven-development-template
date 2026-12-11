---
name: ef-core
title: Entity Framework Core
area: data
version: 1.0.0
target: skill
description: "Data access with Entity Framework Core (relational providers): context lifetime, queries, raw SQL, mapping and bulk updates. Use when adding or changing a DbContext, an entity mapping, or a query or write that goes through EF Core."
requires: []
conflicts: []
stages: [tech-spec, plan, implement, code-review, tests]
detect: ["Microsoft.EntityFrameworkCore", "DbContext", "IEntityTypeConfiguration", "AddDbContext"]
---

# Entity Framework Core

How application code registers a DbContext, queries and saves data with EF Core.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `pooling` | Register the context with `AddDbContextPool`? | no / yes | no (enable after measuring; pooled contexts cannot hold per-request state) |
| `lazy_loading` | Allow lazy loading? | no / yes | no (hides N+1 queries) |

## Rules

- (pooling=no) Register the context with `AddDbContext<TContext>` (scoped).
- (pooling=yes) Register it with `AddDbContextPool<TContext>`. Set per-request data (such as a tenant ID) on each rented instance, never in `OnConfiguring`, which runs once per pooled instance.
- Use one context per unit of work and never from parallel tasks (it is not thread-safe). Singletons and hosted services use `IDbContextFactory<TContext>` and dispose each context.
- Add `AsNoTracking()` to read-only queries that return entities. Project read models to DTOs with `Select`; never return entities from endpoints.
- Load related data with `Include` or in the projection; never query inside a loop (N+1). Add `AsSplitQuery()` when including two or more collections.
- (lazy_loading=no) Do not use `UseLazyLoadingProxies()` or the `Microsoft.EntityFrameworkCore.Proxies` package.
- (lazy_loading=yes) Never touch lazy navigations inside a loop over results or after the context is disposed.
- Filter, sort and page in SQL: a stable `OrderBy` ending with a unique key, then `Skip`/`Take`, or keyset paging for deep pages. Never call `ToList` or `AsEnumerable` before filtering or paging.
- Write raw SQL only with `FromSql`, `SqlQuery` or `ExecuteSqlAsync` and interpolated arguments, which become parameters (EF Core 7+). Never pass concatenated or interpolated input to `FromSqlRaw` or `ExecuteSqlRawAsync`.
- Put each entity's mapping in an `IEntityTypeConfiguration<T>` class applied with `ApplyConfigurationsFromAssembly`; no mapping attributes on domain types.
- Pass the `CancellationToken` to every async call; no synchronous `ToList` or `SaveChanges` in request paths.
- Map value objects with `ComplexProperty` (complex types, EF Core 8+) or, for single values, `HasConversion`.
- Use `ExecuteUpdateAsync`/`ExecuteDeleteAsync` (EF Core 7+) for set-based changes. They run immediately and bypass the change tracker and `SaveChanges` interceptors.
- Keep `DbContext` and every EF Core reference out of the domain layer.
- Call `SaveChangesAsync` once per unit of work (see `transactions`). Tokens: see `concurrency`. Schema: see `ef-core-migrations`.
- Call `EnableSensitiveDataLogging()` only in development and tests.

## Spec inputs

- New or changed entities and their mapping (keys, indexes, complex types, converters).
- Each new query: filter, sort, paging and expected result size.

## Review checklist

- [ ] Read-only queries use `AsNoTracking()` or a projection; endpoints return DTOs.
- [ ] No query inside a loop; several collection includes use `AsSplitQuery()`.
- [ ] Filtering, sorting and paging run in SQL with a stable order.
- [ ] Raw SQL uses `FromSql`, `SqlQuery` or `ExecuteSqlAsync` with interpolated parameters only.
- [ ] Mapping is in `IEntityTypeConfiguration<T>` classes; the domain does not reference EF Core.
- [ ] Every async EF call receives the `CancellationToken`.
- [ ] Bulk changes use `ExecuteUpdateAsync`/`ExecuteDeleteAsync` and rely on no `SaveChanges` logic.

## Verification

- Integration tests against the real database engine (see `testcontainers`), not the InMemory provider.
- In tests, log SQL with `LogTo(output.WriteLine, LogLevel.Information)` or assert on `query.ToQueryString()`.
- In tests, fail on cartesian explosion: `ConfigureWarnings(w => w.Throw(RelationalEventId.MultipleCollectionIncludeWarning))`.
- Count commands per request with a `DbCommandInterceptor` to catch N+1 (optional).
- Treat the raw SQL injection analyzers `EF1002` (EF Core 8+) and `EF1003` (EF Core 10+) as errors.
