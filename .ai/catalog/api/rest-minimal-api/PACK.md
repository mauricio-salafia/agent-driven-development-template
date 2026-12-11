---
name: rest-minimal-api
title: ASP.NET Core minimal APIs
area: api
version: 1.0.0
target: skill
description: "Rules for ASP.NET Core minimal API endpoints: route groups, typed results, endpoint filters, metadata, validation, problem details and authorization. Use when adding or changing endpoints mapped with MapGet, MapPost or MapGroup."
requires: [rest-api]
conflicts: []
stages: [plan, implement, code-review, tests]
detect: ["MapGroup(", "TypedResults", "AddEndpointFilter", "WebApplication.CreateBuilder"]
---

# ASP.NET Core minimal APIs

How minimal API endpoints implement the contract in `rest-api`.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `validation` | How are request models validated? | built-in / endpoint-filter | built-in (`AddValidation`, .NET 10+; use endpoint-filter on older versions) |
| `auth_default` | How is authorization enforced by default? | fallback-policy / require-authorization | fallback-policy (a forgotten call still denies) |

## Rules

- Map each feature in one `MapXxxEndpoints(this IEndpointRouteBuilder app)` extension method; `Program.cs` only calls these methods.
- Create one `MapGroup("/purchase-orders")` per resource and put shared metadata on the group: `WithTags`, authorization, filters, `ProducesProblem`.
- Give every endpoint a unique `WithName` (it becomes the OpenAPI operationId) and a `WithSummary`.
- Return `TypedResults` and declare a `Results<Ok<T>, NotFound, ValidationProblem>` return type so the response metadata comes from the signature. Never return anonymous objects or untyped `Results.*`.
- Keep handlers as named static methods that bind, call one application service and map the result. No business rules, data access or multi-line logic in lambdas.
- Accept a `CancellationToken` in every handler and pass it on. Group many parameters with `[AsParameters]`.
- Use route constraints (`{id:guid}`) only to select routes, never to validate input (a mismatch returns `404`).
- Use endpoint filters (`AddEndpointFilter<T>()`) for per-endpoint cross-cutting concerns; put them on the group when they apply to all its endpoints.
- (validation=built-in) Call `builder.Services.AddValidation()` (.NET 10+) and annotate request types with DataAnnotations. The source generator only finds types in the project that calls it. Use `.DisableValidation()` only with a stated reason.
- (validation=endpoint-filter) Validate through one generic endpoint filter that returns `TypedResults.ValidationProblem(errors)`.
- Register `AddProblemDetails()`, `UseExceptionHandler()` and `UseStatusCodePages()` so exceptions and bodiless error results become Problem Details.
- Return expected failures with `TypedResults.Problem(...)` or `TypedResults.ValidationProblem(...)`; never catch exceptions in a handler to build a `500`.
- Return `TypedResults.Created(location, dto)` or `TypedResults.CreatedAtRoute(dto, "GetPurchaseOrder", new { id })` from creations.
- (auth_default=fallback-policy) Set a fallback policy with `AddAuthorizationBuilder().SetFallbackPolicy(...)` requiring an authenticated user; add `RequireAuthorization("policy")` for permissions.
- (auth_default=require-authorization) Call `RequireAuthorization()` on every group.
- Call `AllowAnonymous()` only on endpoints the spec lists as anonymous.

## Review checklist

- [ ] Endpoints live in a per-feature `MapXxxEndpoints` method under a resource group.
- [ ] Every endpoint has `WithName`, `WithSummary`, a tag and a `Results<…>` return type.
- [ ] Handlers delegate to the application layer and take a `CancellationToken`.
- [ ] Validation and error handling follow the configured approach; no hand-built `500`s.
- [ ] `AllowAnonymous()` appears only where the spec allows it.

## Verification

- Unit tests call static handlers directly and assert the typed result (`Assert.IsType<NotFound>(result.Result)`).
- Integration tests with `WebApplicationFactory<TProgram>` for status codes, `401` and validation errors.
- Generated OpenAPI document shows names, tags and all responses (see `openapi`).
