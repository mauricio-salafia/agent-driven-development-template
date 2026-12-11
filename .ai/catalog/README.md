# Rule catalog

The template's library of **rule packs**. A pack covers one technology, pattern or practice: its rules, the questions that adapt it to a project, a review checklist and how compliance is verified.

Copilot never loads anything from here on its own: `.ai/catalog/` is neither a skills location nor an instructions location. The `project-setup` agent activates the packs a project needs and **instantiates** each one into `.github/skills/<pack>/SKILL.md` or `.github/instructions/<pack>.instructions.md`. Agents load only those instantiated copies, and only the packs that a work item's plan tags (see `.ai/workflow/workflow.md`, "Project profile and rule packs").

The template owns the catalog, and `scripts/ai-template.sh update` overwrites it. Never edit it inside a project that imported the template. To change a rule for one project, run `project-setup` in amend mode. To change it for every project, change the pack in the template repository; the `retrospective` lists such ideas under "Template proposals".

## Layout

```
.ai/catalog/<area>/<pack>/PACK.md       the pack (source)
.ai/catalog/<area>/<pack>/examples.md   optional: short examples, read only when needed
```

Areas: `ui`, `api`, `architecture`, `practices`, `data`, `testing`, `build`. The [index](#index) lists every pack.

## `PACK.md` format

Front matter (YAML). Write a value that contains `: ` (colon and space), and every glob, in double quotes, with no double quote inside.

| Field | Required | Meaning |
|-------|----------|---------|
| `name` | yes | Pack ID: lowercase letters, digits and single hyphens, at most 64 characters, equal to the folder name. It becomes the skill name or the instructions file name. |
| `title` | yes | Human-readable title. |
| `area` | yes | One of the areas above; equals the parent folder. |
| `version` | yes | SemVer of the pack. Bump the minor version for new or stricter rules, the major version for removed rules or changed setup keys, and the patch version for wording. |
| `target` | yes | `instructions` (a file-scoped coding standard, applied automatically to matching files) or `skill` (loaded on demand by the agents the plan names). |
| `applyTo` | for `instructions` | Default glob list, comma-separated in one quoted string. Setup may narrow it to the project's paths. |
| `description` | yes | One or two sentences: what the pack covers and when to use it. At most 1024 characters. It becomes the skill or instructions description, so it must make sense on its own. |
| `requires` | no | Packs that must be active too, for example `[rest-api]`. |
| `conflicts` | no | Packs that cannot be active together with this one, for example `[n-tier]`. Setup asks the user to choose. |
| `stages` | yes | Workflow stages that use the pack: any of `story`, `tech-spec`, `plan`, `implement`, `code-review`, `tests`, `e2e`, `docs`, `guardrails`. |
| `detect` | no | Evidence that the project already uses the pack: file globs, package names, folder names. Setup searches for these. |

Body sections, in this order, with exactly these headings:

1. `# <title>`, then one line on the scope of the pack.
2. `## Setup questions`: a table `| Key | Question | Options | Default |`. Keys are `snake_case`. Options are separated by ` / `. The default is the recommended option, with its reason in a few words. Omit the section when nothing needs asking.
3. `## Rules`: imperative, checkable bullets ("Return `404` when…", not "Consider…"), at most about 25. A rule that depends on an answer starts with a condition, `(key=value)` or `(key!=value)`: `- (version_scheme=url-segment) Put the major version in the path…`. Placeholders use `{{key}}`.
4. `## Spec inputs` (optional): what the `tech-refiner` must specify for this pack in `03-tech-spec.md`, for example the endpoint contract or the event schema.
5. `## Review checklist`: `- [ ]` items that the `code-reviewer` (and the `plan-reviewer`, where relevant) marks pass, fail or n/a. Each item can be checked from the diff.
6. `## Verification`: how compliance is proven: analyzers, tests, tools, commands. Name only tools that exist, and mark optional ones as optional.

`examples.md` has one `# <title> – examples` heading, then at most three short examples (prefer *do* / *don't* pairs), about 40 lines of code in total. It has no setup questions, and no rules that are not in `PACK.md`.

## Instantiation (done by `project-setup`)

1. Resolve every setup key from the user's answers, which are recorded in `.ai/project/profile.md` under "Active packs".
2. Drop each rule whose condition is false, and strip the condition prefix from the rest. Replace each `{{key}}`. Drop `## Setup questions`.
3. Add the project adaptations agreed during setup, each marked `(project: PD-nn)`. An adaptation is an existing convention that replaces a pack rule; `PD-nn` is the decision that approved it.
4. Write the result:
   - `target: instructions` → `.github/instructions/<name>.instructions.md`, with front matter `description` and `applyTo` (narrowed to the project's paths when the area map says so).
   - `target: skill` → `.github/skills/<name>/SKILL.md`, with front matter `name` (equal to the folder name) and `description`.
5. The first body line is a comment: `<!-- Generated by project-setup from .ai/catalog/<area>/<name>/PACK.md v<version>. Change it with project-setup (amend). -->`. When `examples.md` exists, the last line is `Examples, read only when needed: .ai/catalog/<area>/<name>/examples.md`.
6. Record in the profile: the pack, catalog version, target, output path, options and adaptations.

Size limits, because agents read the whole instantiated file every time the plan tags it: the instantiable sections (`Rules`, `Spec inputs`, `Review checklist`, `Verification`) at most 3,600 characters, about 900 tokens before the false conditions are dropped; the whole `PACK.md` at most 5,400 characters; `examples.md` at most 2,800.

**Local packs.** Rules that belong to one project only (a design system, a naming prefix, a domain glossary) are written by `project-setup` directly into `.github/skills/project-<topic>/SKILL.md` or `.github/instructions/project-<topic>.instructions.md`, with source `local` in the profile. They use the same sections, without setup questions.

## Writing a pack

- One concern per pack. Shared basics go in a core pack that others `require` (for example, `rest-controllers` and `rest-minimal-api` both require `rest-api`).
- Do not repeat what another pack or the generic rules in `.ai/rules/` already say; reference the pack by name.
- Rules must hold for the current stable versions of the tools they name. Name packages and APIs exactly. When behaviour differs by version, say from which version a rule applies.
- Prefer safe, standard defaults (RFC, W3C, official vendor guidance). Cite a standard by number when it helps the reader (RFC 9457, WCAG 2.2 SC 2.4.7).
- No secrets, personal data or project-specific names.
- Before publishing, check the format and size limits above, that every condition and `{{key}}` names a setup key, and that `requires` and `conflicts` name existing packs. Then run `scripts/catalog-index.sh` to regenerate the Index.

## Index

<!-- Generated from the PACK.md front matter by scripts/catalog-index.sh (template repository). Do not edit by hand. -->

| Area | Pack | Target | Requires | Conflicts | Description |
|---|---|---|---|---|---|
| api | `api-versioning` | skill | rest-api | - | Versioning HTTP APIs with Asp.Versioning: scheme, breaking versus additive changes, deprecation and sunset headers, and one OpenAPI document per version. |
| api | `background-workers` | skill | - | - | Background and scheduled work with BackgroundService, Hangfire or Quartz.NET: cancellation, scopes, failure handling, idempotency, retries, single-instance locking and metrics. |
| api | `graphql` | skill | - | - | GraphQL server rules: schema and nullability design, cursor pagination, DataLoader batching, depth and cost limits, errors, introspection, field authorization and deprecation. |
| api | `grpc` | skill | - | - | gRPC services and clients on ASP.NET Core with Grpc.AspNetCore: proto-first contracts, field evolution, deadlines, status codes, interceptors, health checks and streaming. |
| api | `idempotency` | skill | - | - | Making retried requests and redelivered messages safe: the Idempotency-Key header for non-idempotent HTTP calls and inbox deduplication for message consumers. |
| api | `messaging` | skill | - | - | Message-based integration through a broker: contracts, naming, metadata, idempotent consumers, retries and dead-lettering, ordering, schema evolution and limits. |
| api | `openapi` | skill | rest-api | - | Generating, exposing and checking OpenAPI documents for HTTP APIs: generator, UI, operation metadata, responses, security and breaking-change checks. |
| api | `rest-api` | skill | - | - | Core HTTP API rules: resource naming, method semantics, status codes, Problem Details errors, pagination, filtering, JSON and dates, limits, authorization and CORS. |
| api | `rest-controllers` | instructions | rest-api, csharp-conventions | - | Coding rules for ASP.NET Core API controllers: attributes, routing, return types, thin actions, problem details and authorization. |
| api | `rest-minimal-api` | skill | rest-api | - | Rules for ASP.NET Core minimal API endpoints: route groups, typed results, endpoint filters, metadata, validation, problem details and authorization. |
| api | `signalr` | skill | - | - | Real-time messaging with ASP.NET Core SignalR: typed hubs, authorization, user identity, groups, reconnection, message limits and scale-out. |
| api | `traceability` | skill | - | - | Correlation and trace context for HTTP APIs, outgoing calls and messages (X-Correlation-ID, W3C Trace Context). |
| architecture | `clean-architecture` | skill | - | n-tier | Layering into Domain, Application, Infrastructure and Presentation, with dependencies pointing inward and ports and adapters at the boundaries. |
| architecture | `cqrs` | skill | - | - | Separates state-changing commands from side-effect-free queries, with one handler each and cross-cutting concerns in a pipeline. |
| architecture | `data-driven` | skill | - | - | Behaviour configured by validated, versioned metadata (rules, forms, workflows), and features measured with success metrics, analytics events and experiments. |
| architecture | `ddd` | skill | - | - | Tactical domain-driven design with aggregates, entities, value objects, domain events, repositories and a ubiquitous language. |
| architecture | `event-driven` | skill | idempotency, outbox | - | Events as versioned, immutable facts, and how they are published, consumed, ordered and coordinated. |
| architecture | `microservices` | skill | resilience, traceability | - | Independently deployable services that own their data and talk through versioned APIs and events. |
| architecture | `modular-monolith` | skill | architecture-tests | - | One deployable application split into modules with explicit public contracts, private data and in-process integration. |
| architecture | `n-tier` | skill | - | clean-architecture | Classic layering into Presentation, Business and Data Access, where each layer calls only the layer below and passes DTOs. |
| architecture | `vertical-slice` | skill | - | - | Organises code by feature, where each use case is a slice holding its endpoint, request, handler, validator and response. |
| build | `build-dotnet` | skill | - | - | Exact dotnet CLI commands and pass conditions for the guardrail checks (build with warnings as errors, format, vulnerable packages, tests with TRX results, skips, discovery, bypass scan) and the target framework policy of a .NET solution. |
| build | `build-node-npm` | skill | - | - | Exact npm commands and pass conditions for the guardrail checks (install, build, type check, lint, format, dependency audit, tests, skips, discovery, bypass scan) in a Node.js or TypeScript project managed with npm. |
| data | `auditing` | skill | - | - | Append-only audit records of who changed what and when, with before and after values, correlation and retention. |
| data | `concurrency` | skill | - | - | Optimistic concurrency for stored data and HTTP updates (version tokens, ETag and If-Match), plus in-process and distributed locking. |
| data | `dapper` | skill | - | - | Data access with Dapper over ADO.NET connections: parameters, connections and transactions, mapping and large results. |
| data | `db-cosmos` | skill | - | - | Partitioning, request unit, consistency and client rules for Azure Cosmos DB for NoSQL with the .NET SDK or EF Core. |
| data | `db-mongodb` | skill | - | - | Document design, indexing, validation and deployment rules for MongoDB. |
| data | `db-mysql` | skill | - | - | Engine, character set, data type, DDL and provider rules for MySQL 8. |
| data | `db-postgresql` | skill | - | - | Naming, data type, key, indexing and connection rules for PostgreSQL with Npgsql. |
| data | `db-redis` | skill | - | - | Connection, key design, expiry, atomicity and safety rules for Redis with StackExchange.Redis. |
| data | `db-sqlite` | skill | - | - | Rules for SQLite through Microsoft.Data.Sqlite and EF Core: journal mode, concurrency, foreign keys, in-memory databases and migration limits. |
| data | `db-sqlserver` | skill | - | - | Schema, data type, key, indexing and T-SQL rules for Microsoft SQL Server and Azure SQL Database. |
| data | `ef-core-migrations` | instructions | ef-core | flyway | Rules for creating, reviewing and deploying Entity Framework Core migrations. |
| data | `ef-core` | skill | - | - | Data access with Entity Framework Core (relational providers): context lifetime, queries, raw SQL, mapping and bulk updates. |
| data | `flyway-mongodb` | instructions | flyway, db-mongodb | - | Rules for MongoDB migrations run by Flyway's native MongoDB connector (JSON or JavaScript scripts). |
| data | `flyway-sql` | instructions | flyway | - | Rules for writing Flyway SQL migration scripts for relational databases. |
| data | `flyway` | skill | - | ef-core-migrations | Core rules for versioning and deploying database schema changes with Flyway (naming, configuration, validation, pipeline). |
| data | `mongodb-driver` | skill | - | - | Data access with the MongoDB .NET/C# driver (MongoDB.Driver v3): client lifetime, typed queries and updates, indexes, document size, transactions, serialization and paging. |
| data | `multi-tenancy` | skill | - | - | Tenant isolation for data, caches, messages and jobs: tenant resolution, EF Core query filters, tenant-aware keys and cross-tenant tests. |
| data | `outbox` | skill | messaging | - | Reliable message publishing with a transactional outbox: messages are stored with the state change and dispatched afterwards. |
| data | `transactions` | skill | - | - | Unit-of-work boundaries, transaction scope and isolation for relational databases with EF Core and ADO.NET. |
| practices | `async` | skill | - | - | Task-based async code in .NET: no blocking, cancellation tokens, ConfigureAwait, ValueTask, concurrency and async streams. |
| practices | `caching` | skill | - | - | Data caching (IMemoryCache, IDistributedCache, HybridCache) and HTTP response caching (output caching, Cache-Control, ETag) with safe keys, expiration and invalidation. |
| practices | `csharp-conventions` | instructions | - | - | C# coding and naming conventions based on the Microsoft C# coding conventions and .NET naming guidelines, enforced by .editorconfig and analyzers. Use for every C# file that is written or reviewed. |
| practices | `dependency-injection` | skill | - | - | Service registration, lifetimes, options and HttpClient registration with Microsoft.Extensions.DependencyInjection. |
| practices | `error-handling` | skill | - | - | Exception handling in .NET services and front ends: one global IExceptionHandler returning Problem Details, narrow catch blocks, logging once at the boundary and user-safe messages. |
| practices | `feature-flags` | skill | - | - | Release feature flags with safe defaults, an owner and removal date per flag, server-side evaluation and tests for both paths. |
| practices | `localization` | skill | - | - | Translated text with IStringLocalizer and resx or a front-end i18n library, plural rules, culture-aware formatting, invariant machine formats and UTC times. |
| practices | `monitoring-alerting` | skill | observability | - | Operational monitoring: SLOs, symptom-based and burn-rate alerts, alert metadata, health check endpoints, dashboards and alert rule tests. |
| practices | `null-object` | skill | - | - | Null Objects for optional collaborators and empty collections instead of null, and when absence must stay visible instead. |
| practices | `observability` | skill | - | - | Logs, traces and metrics with OpenTelemetry and structured logging, including names, log levels and data that must never reach telemetry. |
| practices | `resilience` | skill | - | - | Timeouts, retries, circuit breakers and rate limits for outbound calls with Microsoft.Extensions.Http.Resilience and Polly v8. |
| practices | `result-pattern` | skill | - | - | Return a Result instead of throwing for expected failures (validation, not found, conflict, business rules), with typed error codes and one mapping to HTTP Problem Details. |
| practices | `solid` | skill | - | - | The five SOLID principles as checkable design rules with warning signs, plus limits that prevent over-engineering. |
| practices | `typescript-conventions` | instructions | - | - | TypeScript compiler, lint, formatting and naming conventions (strict mode, typescript-eslint type-checked rules, Prettier). Use for every TypeScript file that is written or reviewed. |
| practices | `user-notifications` | skill | - | - | User-facing notifications by e-mail, SMS, push and in-app: preferences and opt-out, localized templates, safe content, deduplication, rate limits, asynchronous idempotent sending and delivery tracking. |
| practices | `validation` | skill | - | - | Validation of input at every trust boundary (HTTP, messages, configuration, files) with field-level 400 responses, normalisation, length limits and allow-lists. |
| testing | `architecture-tests` | skill | - | - | Encodes the active architecture pack's dependency, boundary and naming rules as automated tests that run with the unit tests (ArchUnitNET or NetArchTest for .NET, dependency-cruiser or eslint-plugin-boundaries for TypeScript). |
| testing | `bunit` | instructions | ui-blazor | - | bUnit 2 component tests for Blazor (context per test, parameters, services, JSInterop, selectors, events, async rendering and disposal). |
| testing | `mstest` | instructions | - | xunit, nunit | MSTest conventions for .NET test projects (MSTest.Sdk, data rows, dynamic data, assertions, test life cycle, parallelism and analyzers). |
| testing | `nunit` | instructions | - | xunit, mstest | NUnit conventions for .NET test projects (packages, test cases, constraint assertions, setup and teardown, fixture life cycle, parallelism and analyzers). |
| testing | `playwright-dotnet` | instructions | - | - | End-to-end browser tests with Playwright for .NET (runner integration, locators, web-first assertions, app start and stop, traces, browsers, accessibility scans). |
| testing | `playwright-ts` | instructions | - | - | End-to-end browser tests with Playwright Test in TypeScript (config, web server, locators, web-first assertions, fixtures, projects, authentication state, traces, accessibility scans). |
| testing | `testcontainers` | skill | - | - | Integration tests against real databases, caches and brokers started in throwaway Docker containers with Testcontainers for .NET or Node. |
| testing | `vitest-testing-library` | instructions | - | - | Vitest with Testing Library for front-end unit and component tests (DOM environment, queries, user-event, async waits, jest-dom matchers, network and module mocks, fake timers). |
| testing | `xunit` | instructions | - | nunit, mstest | xUnit.net conventions for .NET test projects (packages, data-driven tests, fixtures, parallelism, assertions, mocks and naming). |
| ui | `accessibility` | skill | - | - | WCAG-based rules for accessible names, keyboard and focus, contrast, reflow, forms, status messages and motion, with axe-core and manual verification. |
| ui | `ui-angular` | instructions | typescript-conventions | - | Component, signal, change detection, template, forms and security rules for Angular standalone components. |
| ui | `ui-blazor` | instructions | csharp-conventions | - | Structure, parameters, lifecycle, rendering, JS interop, security and performance rules for Razor components in Blazor apps and Razor class libraries (.NET 8+). |
| ui | `ui-headless-components` | skill | accessibility | - | Framework-agnostic rules for behaviour-only (unstyled) components that implement WAI-ARIA patterns, keyboard support and focus management. |
| ui | `ui-maui` | instructions | csharp-conventions | - | MVVM, compiled binding, navigation, threading, platform code and accessibility rules for .NET MAUI apps. |
| ui | `ui-razor-pages-mvc` | instructions | csharp-conventions | - | Handler, model binding, antiforgery, validation, encoding and view composition rules for server-rendered ASP.NET Core Razor Pages and MVC views. |
| ui | `ui-react-typescript` | instructions | typescript-conventions | - | Component, hook, effect, state and security rules for React function components written in TypeScript. |
| ui | `ui-vue` | instructions | typescript-conventions | - | Composition API, typing, reactivity, rendering and security rules for Vue 3 single-file components in TypeScript. |
| ui | `ui-winui` | instructions | csharp-conventions | - | x:Bind, MVVM, threading, virtualization, theming and accessibility rules for WinUI 3 desktop apps on the Windows App SDK. |
| ui | `ui-wpf` | instructions | csharp-conventions | - | MVVM, binding, threading, virtualization and accessibility rules for WPF desktop apps on .NET. |
| ui | `ux-design` | skill | - | - | Interaction rules for UI states, forms, feedback, destructive actions, responsive layout, perceived performance, theming, navigation and RTL. |
