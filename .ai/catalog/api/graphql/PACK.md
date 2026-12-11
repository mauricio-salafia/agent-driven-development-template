---
name: graphql
title: GraphQL APIs
area: api
version: 1.0.0
target: skill
description: "GraphQL server rules: schema and nullability design, cursor pagination, DataLoader batching, depth and cost limits, errors, introspection, field authorization and deprecation. Use when adding or changing GraphQL types, fields, resolvers, mutations or server configuration."
requires: []
conflicts: []
stages: [tech-spec, plan, implement, code-review, tests, docs]
detect: ["HotChocolate.AspNetCore", "GraphQL.Server.Transports.AspNetCore", "AddGraphQLServer(", "AddGraphQL(", "*.graphql"]
---

# GraphQL APIs

How the GraphQL schema is designed, protected and evolved.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `server` | Which GraphQL server library? | hot-chocolate / graphql-dotnet / other | hot-chocolate (paging, DataLoader and cost analysis built in) |
| `introspection` | Is introspection allowed in production? | disabled / enabled | disabled (private API; enable for public APIs) |
| `max_depth` | Maximum query depth | 10 / other | 10 |
| `max_page_size` | Largest `first` or `last` a client may request | 50 / 100 / other | 50 |

## Rules

- Design the schema for client use cases; expose only the fields the spec lists, never whole entities.
- Make a field non-null only when it can never be null and cannot fail on its own: an error in a non-null field nulls its parent. Make required arguments and input fields non-null.
- Page every list that can grow with cursor connections (`first`/`after`, `last`/`before`, `pageInfo`). Cap the page size at {{max_page_size}} and require a page boundary.
- Load related data through DataLoaders; never query a store per parent item (N+1).
- Reject queries deeper than {{max_depth}} or over the cost limit before execution.
- (server=hot-chocolate) Use `AddMaxExecutionDepthRule({{max_depth}})`, keep cost limits enforced (`ModifyCostOptions`), set `ModifyPagingOptions` (`MaxPageSize`, `RequirePagingBoundaries = true`), page with `[UsePaging]` and generate DataLoaders with `[DataLoader]`.
- (server=graphql-dotnet) Use `AddComplexityAnalyzer(c => { c.MaxDepth = {{max_depth}}; c.MaxComplexity = …; })` (both are unset by default) and `GraphQL.DataLoader`.
- (server=other) Configure depth, cost and page-size limits and DataLoader batching in the chosen server.
- Give each mutation one `input` argument and its own payload type (`createPurchaseOrder(input: CreatePurchaseOrderInput!): CreatePurchaseOrderPayload!`).
- Give every error a stable `extensions.code` (`NOT_FOUND`, `VALIDATION_FAILED`), or model expected failures as error types in mutation payloads. Map exceptions in one error filter; never return exception messages or stack traces.
- (introspection=disabled) Disable introspection outside development (Hot Chocolate `AllowIntrospection(false)`, GraphQL.NET `NoIntrospectionValidationRule`). This blocks expensive introspection queries; it does not hide the schema. For first-party clients only, accept only trusted documents where the server supports them.
- (introspection=enabled) Keep introspection subject to the same depth and cost limits.
- Authorize per type and field (`[Authorize]` with a policy) for every sensitive field; an authenticated endpoint alone is not enough.
- Pass the resolver `CancellationToken` to every async call.
- Evolve additively. Mark a field `@deprecated(reason: "Use …")` before removing it, and remove it only when it is no longer used.

## Spec inputs

- Schema changes in SDL: new or changed types, fields, arguments and nullability, with the authorization policy of each sensitive field.

## Review checklist

- [ ] New lists are connections with a capped page size.
- [ ] Related data loads through DataLoaders; no per-item queries.
- [ ] Depth and cost limits are configured and tested.
- [ ] Nullability is deliberate; errors carry `extensions.code` and no internals.
- [ ] Sensitive fields have field-level authorization.
- [ ] Removals were deprecated first; the schema diff has no unplanned breaking change.

## Verification

- The exported SDL is committed (Hot Chocolate: `dotnet run -- schema export`); CI fails when a fresh export differs.
- Tests for an over-deep query, an over-sized page, an unauthorized field and the number of store calls for a nested list.
- `graphql-inspector diff old.graphql new.graphql` in CI to flag breaking changes (optional).
