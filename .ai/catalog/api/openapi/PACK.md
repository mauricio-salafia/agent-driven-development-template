---
name: openapi
title: OpenAPI documents
area: api
version: 1.0.0
target: skill
description: "Generating, exposing and checking OpenAPI documents for HTTP APIs: generator, UI, operation metadata, responses, security and breaking-change checks. Use when adding or changing HTTP endpoints, their documentation or the OpenAPI setup."
requires: [rest-api]
conflicts: []
stages: [tech-spec, plan, implement, code-review, docs]
detect: ["Microsoft.AspNetCore.OpenApi", "Swashbuckle.AspNetCore", "NSwag.AspNetCore", "Scalar.AspNetCore", "openapi.json", "openapi.yaml"]
---

# OpenAPI documents

How the API contract is described, published and protected against accidental breaking changes.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `generator` | Which library generates the document? | microsoft-openapi / swashbuckle / nswag | microsoft-openapi (built in, .NET 9+) |
| `ui` | Which interactive UI is served? | scalar / swagger-ui / none | scalar (reads any OpenAPI document, one call) |
| `expose_in` | Where are the document and UI served? | development / all | development (smaller attack surface) |
| `approach` | What is the source of truth? | code-first / design-first | code-first (no second artifact to keep in sync) |
| `commit_document` | Is the generated document committed? | yes / no | yes (contract changes show up in reviews) |

## Rules

- (generator=microsoft-openapi) Use `Microsoft.AspNetCore.OpenApi` (.NET 9+): `AddOpenApi()` and `MapOpenApi()`; customize with document, operation and schema transformers.
- (generator=swashbuckle) Use `Swashbuckle.AspNetCore` (`AddSwaggerGen`, `UseSwagger`); customize with filters.
- (generator=nswag) Use `NSwag.AspNetCore` (`AddOpenApiDocument`, `UseOpenApi`).
- (ui=scalar) Serve `Scalar.AspNetCore` with `MapScalarApiReference()`.
- (ui=swagger-ui) Serve Swagger UI (`UseSwaggerUI`) pointed at each document's URL.
- (expose_in=development) Map the document and UI only when `app.Environment.IsDevelopment()`.
- (expose_in=all) Serve the document and UI behind the API's authentication, unless the spec declares them public.
- (approach=code-first) Treat the code as the source; never hand-edit the generated document.
- (approach=design-first) Review the document before coding; CI fails when the generated document differs from the design.
- (commit_document=yes) Generate the document at build time and commit it (`Microsoft.Extensions.ApiDescription.Server` with `<OpenApiDocumentsDirectory>` for the built-in generator); CI regenerates it and fails on any difference.
- (commit_document=no) Publish the generated document as a CI artifact of every build.
- Give every operation a unique, stable operationId (`WithName` or `[EndpointName]`). Renaming one breaks generated clients.
- Give every operation a summary and a tag named after its resource.
- Document every response, including errors as `application/problem+json` (`ProducesProblem`, `ProducesValidationProblem` or `[ProducesResponseType]`).
- Add request and response examples for non-trivial bodies (XML `<example>` comments (.NET 10+) or a transformer).
- Declare the security schemes and per-operation requirements that match the authorization policies; anonymous operations have none.
- Mark operations, parameters and properties `deprecated` before removing them (see `api-versioning`).
- Produce one document per major API version.
- Exclude internal endpoints from public documents (`ExcludeFromDescription()` or `[ApiExplorerSettings(IgnoreApi = true)]`).

## Spec inputs

- Name, tag, examples and responses of each new or changed operation, and whether the contract change is breaking.

## Review checklist

- [ ] New operations have a unique stable operationId, a summary and a tag.
- [ ] Every response, including errors, is documented with its schema.
- [ ] Security requirements match the endpoint's authorization.
- [ ] Removals were deprecated first; the diff shows no unplanned breaking change.
- [ ] Document and UI exposure matches the configured environments.

## Verification

- Breaking-change diff against the main branch in CI: `oasdiff breaking base.json revision.json --fail-on ERR` (optional).
- Lint with Spectral, `extends: ["spectral:oas"]`, `spectral lint openapi.json` (optional).
- An integration test fetches the document and asserts each new operationId is present.
