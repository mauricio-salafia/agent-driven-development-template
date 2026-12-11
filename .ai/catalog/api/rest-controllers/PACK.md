---
name: rest-controllers
title: ASP.NET Core API controllers
area: api
version: 1.0.0
target: instructions
applyTo: "**/Controllers/**/*.cs"
description: "Coding rules for ASP.NET Core API controllers: attributes, routing, return types, thin actions, problem details and authorization. Use when writing or reviewing controller classes that implement HTTP endpoints."
requires: [rest-api, csharp-conventions]
conflicts: []
stages: [implement, code-review, tests]
detect: ["[ApiController]", "ControllerBase", "AddControllers("]
---

# ASP.NET Core API controllers

How controller classes implement the contract in `rest-api`.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `return_style` | How do actions declare their responses? | action-result / typed-results | action-result (idiomatic for controllers, explicit attributes) |
| `auth_default` | How is authorization enforced by default? | fallback-policy / authorize-attribute | fallback-policy (a forgotten attribute still denies) |

## Rules

- Derive API controllers from `ControllerBase`, never `Controller`, and mark them `[ApiController]`.
- Use attribute routing with literal plural kebab-case routes (`[Route("purchase-orders")]`). The `[controller]` token produces PascalCase unless a slugify parameter transformer is registered.
- Put an HTTP method attribute (`[HttpGet("{id:guid}")]`) on every action.
- Use route constraints only to select routes, never to validate input: a value that fails a constraint returns `404`, not `400`.
- (return_style=action-result) Return `ActionResult<T>` (or `IActionResult` without a body) and declare every status with `[ProducesResponseType<T>(StatusCodes.Status200OK)]` (generic form .NET 8+) and `[ProducesResponseType(StatusCodes.Status404NotFound)]`.
- (return_style=typed-results) Return `Results<Ok<T>, NotFound, ValidationProblem>` built with `TypedResults`; these add their own response metadata, so omit `[ProducesResponseType]` for them.
- Keep actions thin: bind, call one application-layer handler or service, map the result. No `DbContext`, queries or business rules in controllers.
- Accept a `CancellationToken` in every async action and pass it to every call.
- Rely on `[ApiController]` to return `400` `ValidationProblemDetails` for invalid models; never check `ModelState.IsValid` by hand.
- Register `AddProblemDetails()` with `UseExceptionHandler()` and `UseStatusCodePages()`. Never catch exceptions in an action to build a `500`.
- Return expected failures with `NotFound()`, `Conflict()`, `Problem(...)` or `ValidationProblem(...)`; `[ApiController]` turns bodiless error results into Problem Details.
- Return `CreatedAtAction(nameof(GetById), new { id }, dto)` from creations.
- Bind and return DTOs, never entities or domain objects (prevents over-posting and leaking fields).
- (auth_default=fallback-policy) Set a fallback policy with `AddAuthorizationBuilder().SetFallbackPolicy(...)` requiring an authenticated user; add `[Authorize(Policy = "…")]` for permissions.
- (auth_default=authorize-attribute) Put `[Authorize]` on every controller class.
- Use `[AllowAnonymous]` only on actions the spec lists as anonymous.

## Review checklist

- [ ] Every controller is `[ApiController]` on `ControllerBase` with a literal kebab-case route.
- [ ] Every action has a method attribute, a `CancellationToken` and declared responses.
- [ ] Actions delegate to the application layer; no data access or business rules.
- [ ] No manual `ModelState` checks or `try/catch` that builds error responses.
- [ ] `[AllowAnonymous]` appears only where the spec allows it.
- [ ] Requests and responses are DTOs.

## Verification

- Integration tests with `WebApplicationFactory<TProgram>` for each action's documented status codes, including `401` without credentials.
- Generated OpenAPI document lists every declared response (see `openapi`).
- Analyzer CA2016 (forward the `CancellationToken`) as a warning.
