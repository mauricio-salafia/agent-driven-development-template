---
name: vertical-slice
title: Vertical slice architecture
area: architecture
version: 1.0.0
target: skill
description: "Organises code by feature, where each use case is a slice holding its endpoint, request, handler, validator and response. Use when adding or changing a use case, a feature folder or the shared kernel."
requires: []
conflicts: []
stages: [tech-spec, plan, implement, code-review, tests]
detect: ["Features", "Slices", "Carter", "ICarterModule", "IEndpoint"]
---

# Vertical slice architecture

How features are organised as independent slices. Combines with `cqrs` (each slice is one command or one query) and with `modular-monolith` (slices live inside a module).

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `file_layout` | How are a slice's types split into files? | file-per-type / single-file | file-per-type (small, focused diffs) |
| `endpoint_registration` | How are slice endpoints registered? | explicit / assembly-scan | explicit (no reflection, trimming-safe) |

## Rules

- Put each use case in `Features/<Feature>/<UseCase>/` (`Features/Orders/PlaceOrder/`) with its endpoint, request, handler, validator and response.
- (file_layout=file-per-type) Name the files `<UseCase>Endpoint.cs`, `<UseCase>Request.cs`, `<UseCase>Handler.cs`, `<UseCase>Validator.cs` and `<UseCase>Response.cs`.
- (file_layout=single-file) Put all types of the use case in `<UseCase>.cs`, nested in a static class `<UseCase>`.
- Make slice types `internal` unless the host needs them.
- Never reference another slice's handler, endpoint, request or response; each slice owns its request and response types, even when they look alike.
- Share behaviour between slices only through the domain model, the shared kernel or a published event.
- Keep the shared kernel small: technical building blocks (persistence context, authentication, result types, pipeline behaviours) and domain types; no use-case logic and nothing used by only one slice.
- Duplicate code between slices rather than share it before the shared logic is stable and changes for the same reason.
- Let each slice choose its own data access (EF Core, Dapper, SQL) inside the slice; add no generic repository layer.
- Put cross-cutting concerns in pipeline behaviours or endpoint filters (`AddEndpointFilter`), not in each slice.
- (endpoint_registration=explicit) Each slice exposes a static `Map(IEndpointRouteBuilder app)`; one `Map<Feature>()` extension per feature calls them, and the host calls each feature once.
- (endpoint_registration=assembly-scan) Each slice implements the shared `IEndpoint` interface; the host registers all implementations by scanning the assembly once at startup.
- Removing a slice means deleting its folder and its registration; nothing else breaks.
- Mirror the slice folders in the test project (`Features/<Feature>/<UseCase>Tests.cs`).

## Spec inputs

- For each new or changed use case: the slice folder, the request and response contract, and any shared-kernel addition with its reason.

## Review checklist

- [ ] Each new use case has its own folder with endpoint, request, handler, response and, when needed, validator.
- [ ] No slice references another slice's types.
- [ ] Shared kernel additions are used by more than one slice and contain no use-case logic.
- [ ] Cross-cutting code is in behaviours or filters, not copied into slices.
- [ ] New slices are registered as configured.

## Verification

- Architecture tests (see `architecture-tests`): types in a `Features.<Feature>.<UseCase>` namespace depend on no other use-case namespace; the shared kernel depends on no `Features` namespace.
- Integration test per slice through its endpoint (`WebApplicationFactory<TEntryPoint>`).
