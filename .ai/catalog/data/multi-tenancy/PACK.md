---
name: multi-tenancy
title: Multi-tenancy
area: data
version: 1.0.0
target: skill
description: "Tenant isolation for data, caches, messages and jobs: tenant resolution, EF Core query filters, tenant-aware keys and cross-tenant tests. Use when the system serves several tenants and code adds or changes tenant-owned data or how the tenant is resolved."
requires: []
conflicts: []
stages: [tech-spec, plan, implement, code-review, tests]
detect: ["TenantId", "ITenantContext", "ITenantProvider", "Finbuckle.MultiTenant"]
---

# Multi-tenancy

How the current tenant is resolved and how each tenant's data stays isolated.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `isolation` | How is tenant data isolated? | shared-db / schema-per-tenant / db-per-tenant | shared-db (one schema to migrate; isolation by `TenantId`, filters and tests) |
| `tenant_source` | Where does the tenant come from? | claim / subdomain / header / route | claim (signed by the identity provider) |
| `cross_tenant_status` | Response for a resource of another tenant | 404 / 403 | 404 (does not reveal that the resource exists) |

## Rules

- Resolve the tenant once per request, after authentication, into a scoped `ITenantContext`; all code reads it from there. Never take the tenant from the request body or query string.
- (tenant_source=claim) Read the tenant ID from a claim issued by the identity provider.
- (tenant_source!=claim) Look up the {{tenant_source}} value in the tenant catalogue and check that the authenticated user belongs to that tenant; otherwise return `403`.
- Fail closed: without a resolved tenant, return no tenant data, never all tenants.
- (isolation=shared-db) Give every tenant-owned table a non-null `TenantId`, set from `ITenantContext` in a `SaveChangesInterceptor`, never from input.
- (isolation=shared-db) Add a global query filter on every tenant-owned entity that compares with a `DbContext` property (`HasQueryFilter(e => e.TenantId == TenantId)`), not a captured local. On EF Core 10+, name it (`HasQueryFilter("Tenant", ...)`). With context pooling, set the tenant on each leased context through a scoped factory over `AddPooledDbContextFactory`.
- Use `IgnoreQueryFilters` only with a code comment giving the reason and a review. On EF Core 10+, ignore other filters by name (`IgnoreQueryFilters(["SoftDelete"])`) so the tenant filter stays.
- Add `TenantId = @TenantId` explicitly to `Database.SqlQuery`, `ExecuteSql`, Dapper, ADO.NET and MongoDB filters; query filters do not cover them.
- Start unique indexes on tenant-owned tables with `TenantId` (`HasIndex(e => new { e.TenantId, e.Code }).IsUnique()`).
- (isolation=schema-per-tenant) Set the schema from `ITenantContext`, add it to the model cache key with `IModelCacheKeyFactory`, and migrate every tenant schema (see `ef-core-migrations`).
- (isolation=db-per-tenant) Take the connection string from the tenant catalogue and secret store, never from client input, and migrate every tenant database.
- Carry the tenant ID in cache keys (see `caching`), message headers (see `messaging`), job payloads (see `background-workers`), log scopes (see `observability`) and storage paths; restore `ITenantContext` from them before touching data.
- Return {{cross_tenant_status}} for another tenant's resource, exactly as for a missing one.
- Keep cross-tenant administration in separate endpoints with their own authorization policy, and audit them (see `auditing`).

## Spec inputs

- Tenant-owned entities, how the tenant is resolved for each entry point (HTTP, message, job), and any cross-tenant operation with its reason.

## Review checklist

- [ ] The tenant comes from `ITenantContext`, never from the body or query.
- [ ] New tenant-owned entities have `TenantId`, a query filter and tenant-first unique indexes.
- [ ] Raw SQL, Dapper and MongoDB queries filter by tenant explicitly.
- [ ] `IgnoreQueryFilters` has a reason and does not drop the tenant filter by accident.
- [ ] Cache keys, messages, jobs and logs carry the tenant.

## Verification

- Integration tests with two tenants: every new read, update, delete and list returns {{cross_tenant_status}} or excludes the other tenant's data.
- Model test: iterate `context.Model.GetEntityTypes()` and assert every type with `TenantId` has a query filter.
- Row-level security in the database as a second line (`CREATE SECURITY POLICY` on SQL Server, `CREATE POLICY` on PostgreSQL) (optional).
