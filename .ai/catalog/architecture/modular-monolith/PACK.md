---
name: modular-monolith
title: Modular monolith
area: architecture
version: 1.0.0
target: skill
description: "One deployable application split into modules with explicit public contracts, private data and in-process integration. Use when adding or changing a module, a call or event between modules, module data or module registration."
requires: [architecture-tests]
conflicts: []
stages: [tech-spec, plan, implement, code-review, tests]
detect: ["Modules", "*.Contracts.csproj", "IModule", "*Module.cs"]
---

# Modular monolith

How modules keep their boundaries inside one deployable application.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `module_comm` | How do modules talk to each other? | in-process-events / mediator / contract-calls | in-process-events (loose coupling, ready for extraction) |
| `data_isolation` | How is module data separated? | schema / tables / database | schema (isolation within one database) |

## Rules

- Split the application into modules by business capability under `Modules/<Module>/`; each has a public `<Module>.Contracts` project and internal implementation projects.
- Reference another module only through its `<Module>.Contracts`; make implementation types `internal` (`InternalsVisibleTo` only for the module's own tests).
- Put only DTOs, integration event records and service or request interfaces in Contracts; no entities, persistence types or logic.
- Give each module its own `DbContext` and migrations; never query, join or write another module's tables, and never share entities or a `DbContext` between modules.
- (data_isolation=schema) Use one schema per module: `modelBuilder.HasDefaultSchema("<module>")` and `MigrationsHistoryTable("__EFMigrationsHistory", "<module>")`.
- (data_isolation=tables) Prefix every table with the module name, and give each module its own migrations history table.
- (data_isolation=database) Give each module its own database and connection string.
- Change one module's data per transaction; propagate effects to other modules with integration events published through the outbox (see `outbox`).
- (module_comm=in-process-events) Communicate by publishing integration events (past-tense records in Contracts) on the in-process bus; the consuming module handles them idempotently (see `idempotency`).
- (module_comm=mediator) Communicate by sending requests declared in the other module's Contracts through the mediator; handlers stay internal to the owning module.
- (module_comm=contract-calls) Communicate by calling interfaces declared in the other module's Contracts (`IOrdersModule`), implemented and registered by the owning module.
- Give each module one entry point, `Add<Module>Module(this IServiceCollection, IConfiguration)`, and one `Map<Module>Endpoints(this IEndpointRouteBuilder)`; the host calls only these.
- Keep the shared kernel to technical building blocks; no business concepts.
- Enforce module boundaries with architecture tests (see `architecture-tests`) and add every new module to them.

## Spec inputs

- Modules touched, contract changes (DTOs, events, interfaces) and the module that owns each new piece of data.

## Review checklist

- [ ] References to another module target only its `.Contracts`.
- [ ] No query, join or write touches another module's tables or schema.
- [ ] New contract types are DTOs, events or interfaces without logic or entities.
- [ ] Calls between modules use the configured communication style.
- [ ] Each module registers through its single entry point.
- [ ] New modules are covered by the architecture tests.

## Verification

- Architecture tests (see `architecture-tests`): no module's implementation depends on another module's implementation; Contracts depend only on the BCL and the shared kernel.
- (data_isolation=schema) Test: every entity type in a module's `DbContext` model maps to that module's schema (`entityType.GetSchema()`).
- Integration test: a published integration event reaches the consuming module's handler.
