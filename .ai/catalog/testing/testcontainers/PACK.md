---
name: testcontainers
title: Integration tests with Testcontainers
area: testing
version: 1.0.0
target: skill
description: "Integration tests against real databases, caches and brokers started in throwaway Docker containers with Testcontainers for .NET or Node. Use when a story needs tests that exercise real persistence, messaging or the full HTTP pipeline instead of mocks."
requires: []
conflicts: []
stages: [plan, tests, code-review]
detect: ["Testcontainers", "Testcontainers.PostgreSql", "Testcontainers.MsSql", "testcontainers", "@testcontainers/postgresql", "Respawn"]
---

# Integration tests with Testcontainers

How integration tests start real dependencies in containers, reset them and call the app through its real pipeline; the generic test rules are in `.ai/rules/testing-strategy.md`.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `stack` | Which Testcontainers library do the tests use? | dotnet / node | dotnet |
| `reset_strategy` | How is data reset between tests that share a container? | respawn / recreate-container / transaction-rollback | respawn (fast and works with code that commits) |

## Rules

- Use a real dependency (not an in-memory fake) when the behaviour under test depends on it: SQL, constraints, transactions, serialization, messaging.
- (stack=dotnet) Use the module package: `Testcontainers.PostgreSql`, `Testcontainers.MsSql`, `Testcontainers.MongoDb`, `Testcontainers.Redis` or `Testcontainers.RabbitMq`. Pass the image to the builder (`new PostgreSqlBuilder("postgres:17-alpine")`) and read `GetConnectionString()`.
- (stack=node) Use `testcontainers` and its modules (`@testcontainers/postgresql`: `await new PostgreSqlContainer("postgres:17-alpine").start()`, `getConnectionUri()`); stop containers in `afterAll`.
- Pin every image to a version tag that matches production; never `latest` or an untagged image.
- Start one container per test class or collection through a fixture (`IAsyncLifetime` plus `IClassFixture`/`ICollectionFixture`, `[OneTimeSetUp]`, or `beforeAll`); never one per test.
- Never bind fixed host ports; read the mapped port or connection string from the container.
- Build the schema with the project's real migrations (see `ef-core-migrations` or `flyway`), never `EnsureCreated` or a hand-written script.
- (reset_strategy=respawn) Create a Respawn `Respawner` once after migrating (ignore the migration history table) and call `ResetAsync` before each test.
- (reset_strategy=recreate-container) Start a fresh container per test class; keep classes small, because each start costs seconds.
- (reset_strategy=transaction-rollback) Wrap each test in a transaction that is rolled back; do not use it when the code under test commits or opens its own connections.
- Test HTTP APIs through `WebApplicationFactory<Program>` (`Microsoft.AspNetCore.Mvc.Testing`), passing the container's connection string with `UseSetting` in `ConfigureWebHost`. Before .NET 10, top-level programs need `public partial class Program {}`.
- Replace only external services you do not own (payment, email) with `ConfigureTestServices`; keep the database real.
- A missing Docker daemon (`DockerUnavailableException` in .NET) is an environment failure to report, never a reason to skip or fake the tests.

## Review checklist

- [ ] Image tags are pinned and match production versions.
- [ ] Containers are shared per class or collection and disposed.
- [ ] No fixed host ports or hard-coded connection strings.
- [ ] The schema comes from the real migrations.
- [ ] Data is reset with `{{reset_strategy}}` so tests do not depend on order.
- [ ] Only external services are replaced; the dependency under test is real.

## Verification

- `docker info` succeeds before the run; if not, report an environment failure.
- Run the integration tests twice in a row; both runs pass with no leftover containers (`docker ps`).
