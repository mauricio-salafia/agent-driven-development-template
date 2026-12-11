---
name: rest-api
title: REST API design
area: api
version: 1.0.0
target: skill
description: "Core HTTP API rules: resource naming, method semantics, status codes, Problem Details errors, pagination, filtering, JSON and dates, limits, authorization and CORS. Use when designing, adding or changing any HTTP endpoint, whatever framework implements it."
requires: []
conflicts: []
stages: [tech-spec, plan, implement, code-review, tests, docs]
detect: ["[ApiController]", "MapGet(", "MapPost(", "ProblemDetails", "application/problem+json"]
---

# REST API design

The contract every HTTP endpoint follows, independent of controllers or minimal APIs.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `pagination` | How are collections paged? | offset / cursor | offset (simple; use cursor for large or fast-changing sets) |
| `max_page_size` | Largest page a client may request | 100 / 500 / other | 100 |
| `validation_status` | Status for a well-formed request that fails validation | 400 / 422 | 400 (ASP.NET Core default) |

## Rules

- Name resources with plural kebab-case nouns (`/purchase-orders/{orderId}/lines`). No verbs in paths; model actions as sub-resources (`POST /orders/{id}/cancellation`).
- Follow RFC 9110: `GET`, `HEAD` and `OPTIONS` are safe (no state change); `PUT` and `DELETE` are idempotent; `POST` is not (see `idempotency`); `PATCH` updates partially.
- Return `201 Created` with a `Location` header for creations, `204 No Content` for success without a body, `202 Accepted` with a status URL for work that finishes later.
- Return `401` for missing or invalid credentials, `403` for a known caller without permission, `404` for an unknown resource or one the caller may not see, `409` for a conflict or duplicate, `412` for a failed `If-Match`, `413` for a body over the limit, `415` for an unsupported `Content-Type`, `429` with `Retry-After` when throttled (ASP.NET Core's rate limiter defaults to `503`; set `RejectionStatusCode = 429`).
- Return `400` for malformed syntax and `{{validation_status}}` for a well-formed request that fails validation.
- Send every error as Problem Details (RFC 9457, `application/problem+json`), with validation errors per field in `errors`. Never include exception text, SQL, paths or host names.
- Page every collection; never return an unbounded list. Apply a documented default page size and reject a requested size above {{max_page_size}} with `{{validation_status}}`.
- (pagination=offset) Use `offset` and `limit` query parameters; return `items` and `totalCount`.
- (pagination=cursor) Use `limit` and an opaque `cursor`; return `items` and `nextCursor` (`null` on the last page). Never expose raw keys as cursors.
- Filter with query parameters named after fields (`?status=open`). Sort with `sort=name,-createdAt` (`-` descending) plus a unique tie-breaker. Allow-list filter and sort fields; reject others with `400`.
- Use camelCase JSON names and string enums. Write timestamps as ISO 8601 with `Z` or an offset (`2026-03-01T14:30:00Z`), dates as `YYYY-MM-DD`.
- Set an explicit request body size limit; raise it only on upload endpoints.
- Require authorization on every endpoint by default; mark anonymous endpoints explicitly and list them in the spec.
- Configure CORS with an explicit origin allow-list per environment. Never combine a wildcard or a reflected `Origin` with credentials.

## Spec inputs

- Endpoint table: method, route, version, auth policy, request schema, response schema, status codes with problem `type`s, idempotency, pagination, filter and sort fields.

## Review checklist

- [ ] Routes are plural kebab-case nouns and methods match RFC 9110 semantics.
- [ ] Every new endpoint requires authorization, or is explicitly anonymous and listed in the spec.
- [ ] Status codes match the endpoint table; creations return `201` with `Location`; errors are Problem Details without internals.
- [ ] Collections are paged with a default and a maximum size; filter and sort fields are allow-listed.
- [ ] JSON is camelCase and timestamps carry `Z` or an offset.
- [ ] CORS changes name explicit origins.

## Verification

- Integration tests per endpoint (`WebApplicationFactory<TProgram>` in ASP.NET Core): success status and headers, `401`, `403`, `404`, a validation error with per-field `errors`, an oversized page, and a `500` Problem Details body without exception text.
- Lint and diff the OpenAPI document (see `openapi`).
