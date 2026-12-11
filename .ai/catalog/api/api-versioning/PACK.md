---
name: api-versioning
title: API versioning
area: api
version: 1.0.0
target: skill
description: "Versioning HTTP APIs with Asp.Versioning: scheme, breaking versus additive changes, deprecation and sunset headers, and one OpenAPI document per version. Use when a change alters an existing API contract, or when adding, deprecating or removing an API version."
requires: [rest-api]
conflicts: []
stages: [tech-spec, plan, implement, code-review, tests, docs]
detect: ["Asp.Versioning.Http", "Asp.Versioning.Mvc", "Microsoft.AspNetCore.Mvc.Versioning", "NewVersionedApi", "[ApiVersion("]
---

# API versioning

When a contract change needs a new version, and how versions are exposed, deprecated and retired.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `scheme` | Where does the client send the version? | url-segment / header / query-string / media-type | url-segment (visible, simple to route and cache) |
| `version_format` | Which version format? | major / major-minor | major (only breaking changes need a version) |
| `deprecation_months` | Minimum months from deprecation to sunset | 6 / 12 / other | 6 (time for clients to migrate) |
| `library` | Which package set? `http` is Asp.Versioning.Http (minimal APIs); `mvc` is Asp.Versioning.Mvc with Asp.Versioning.Mvc.ApiExplorer (controllers) | http / mvc | http (matches the minimal API style; pick mvc for controllers) |
| `default_version` | Is a request without a version accepted? | reject / assume-default | reject (clients always state the version) |

## Rules

- Treat as breaking: removing or renaming an endpoint, field, parameter or enum value; changing a type, format, meaning, status code, error `type` or auth requirement; adding a required input; tightening validation. Adding a response enum value is breaking unless clients are documented to ignore unknown values.
- Ship every breaking change in a new major version. Additive changes (new endpoint, optional input, response field) stay in the current version; clients ignore unknown fields.
- (version_format=major) Use major versions only (`v1`, `v2`).
- (version_format=major-minor) Use `major.minor`: a minor for an opt-in additive feature set, a major for breaking changes.
- (scheme=url-segment) Route as `/v{version:apiVersion}/purchase-orders`.
- (scheme=header) Read a named header (`new HeaderApiVersionReader("api-version")`; it has no default name).
- (scheme=query-string) Read `?api-version=` (`QueryStringApiVersionReader`).
- (scheme=media-type) Read the `v` parameter of the media type (`Accept: application/json; v=1.0`, `MediaTypeApiVersionReader`).
- (library=http) Use `Asp.Versioning.Http`: `AddApiVersioning()`, `app.NewVersionedApi()` and `HasApiVersion(…)` on each group.
- (library=mvc) Use `Asp.Versioning.Mvc` and `Asp.Versioning.Mvc.ApiExplorer`: `AddApiVersioning().AddMvc().AddApiExplorer()` and `[ApiVersion(…)]` on controllers.
- Set `ReportApiVersions = true` so responses carry `api-supported-versions` and `api-deprecated-versions`.
- (default_version=reject) Keep `AssumeDefaultVersionWhenUnspecified = false`.
- (default_version=assume-default) Set `AssumeDefaultVersionWhenUnspecified = true` with an explicit `DefaultApiVersion`, only for clients that predate versioning.
- Deprecate before removing: declare `options.Policies.Deprecate(…)` and `options.Policies.Sunset(…)` with dates and a migration link (Asp.Versioning 10+) so responses carry `Deprecation` (RFC 9745), `Sunset` (RFC 8594) and `Link` headers.
- Keep at least {{deprecation_months}} months between deprecation and sunset; announce both dates in the changelog.
- Keep versions at the edge: separate DTOs and mappings per major version over one application layer.
- Produce one OpenAPI document per version (with the built-in generator, `Asp.Versioning.OpenApi` and `MapOpenApi().WithDocumentPerVersion()`; see `openapi`).

## Spec inputs

- Version impact: affected versions, each change classified as breaking or additive with the reason, and deprecation and sunset dates for replaced versions.

## Review checklist

- [ ] Every contract change is classified; breaking changes go to a new major version.
- [ ] Nothing is removed or renamed inside an existing version.
- [ ] Deprecated versions emit `Deprecation`, `Sunset` and `Link` headers with dates that respect the notice period.
- [ ] Every supported version has its own OpenAPI document and integration tests.

## Verification

- Integration tests per supported version, plus requests with an unsupported version and without a version.
- A test asserts `api-supported-versions`, `Deprecation` and `Sunset` headers on a deprecated version.
- `oasdiff breaking` between the released and the new document of each existing version (optional).
