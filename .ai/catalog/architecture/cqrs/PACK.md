---
name: cqrs
title: Command Query Responsibility Segregation
area: architecture
version: 1.0.0
target: skill
description: "Separates state-changing commands from side-effect-free queries, with one handler each and cross-cutting concerns in a pipeline. Use when adding or changing a use case, a handler, the dispatcher, a pipeline behaviour or a read model."
requires: []
conflicts: []
stages: [tech-spec, plan, implement, code-review, tests]
detect: ["MediatR", "WolverineFx", "IRequestHandler", "ICommandHandler", "IQueryHandler", "*Command.cs", "*Query.cs"]
---

# Command Query Responsibility Segregation

How use cases are split into commands that change state and queries that only read, and how they are dispatched.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `dispatcher` | How are commands and queries dispatched? | direct-injection / custom-dispatcher / mediatr / wolverine | direct-injection (no dependency, explicit call sites) |
| `naming` | Which naming suffixes do you use? | command-query / none | command-query (intent visible in the type name) |
| `read_store` | Where do queries read from? | same-store / separate-read-store | same-store (no projection lag) |

## Rules

- Model each state change as a command and each read as a query; no type is both.
- A command handler returns nothing, the new ID or a result (see `result-pattern`); never a read model or an entity.
- A query handler has no side effects: no insert, update, delete, `SaveChanges` or published event. Logging and metrics are allowed.
- Give each command or query exactly one handler. Use events for fan-out (see `event-driven`).
- Make commands and queries immutable `sealed record`s that contain no entities.
- (naming=command-query) Name commands `<Verb><Noun>Command` (`PlaceOrderCommand`), queries `Get<Noun>Query` and handlers `<Request>Handler`.
- (naming=none) Name commands `<Verb><Noun>` and queries `Get<Noun>`, in `Commands` and `Queries` folders.
- Command handlers load the aggregate, call its behaviour and save; business rules stay in the domain (see `ddd`).
- Query handlers may bypass the domain model and project straight to DTOs (`AsNoTracking()` with `Select`, Dapper, views); never load aggregates for a read model.
- Never call a handler or the dispatcher from another handler; move shared logic into a domain or application service.
- Put validation, logging, authorization and transactions in behaviours or decorators, not in handlers (see `validation`, `transactions`).
- (dispatcher=direct-injection) Define `ICommandHandler<TCommand, TResult>` and `IQueryHandler<TQuery, TResult>`; endpoints inject them; register decorators in the composition root.
- (dispatcher=custom-dispatcher) Define the same interfaces and one `IDispatcher` that resolves exactly one handler from DI.
- (dispatcher=mediatr) Use `IRequestHandler<TRequest, TResponse>`, `ISender.Send` and `IPipelineBehavior<TRequest, TResponse>` (`AddOpenBehavior`). MediatR 13+ is dual-licensed (RPL-1.5 or commercial licence): record the licence decision; read the key from configuration.
- (dispatcher=wolverine) Use `IMessageBus.InvokeAsync<T>()` and middleware added with `opts.Policies.AddMiddleware<T>()`.
- (read_store=same-store) Read from the write database with no-tracking projections.
- (read_store=separate-read-store) Update the read store only from events published through the outbox (see `outbox`); make projections idempotent and rebuildable; state the lag in the acceptance criteria.

## Spec inputs

- Per use case: command or query name, input, result type and behaviours needed.
- (read_store=separate-read-store) Projections touched, the events that feed them and the accepted lag.

## Review checklist

- [ ] New commands return nothing, an ID or a result, never a read model.
- [ ] New query handlers write nothing and publish nothing.
- [ ] Each new command or query has one handler; no handler calls another handler or the dispatcher.
- [ ] New types follow the naming convention.
- [ ] Validation and other cross-cutting code sits in behaviours or decorators.
- [ ] Queries project to DTOs without loading aggregates.

## Verification

- Architecture tests (see `architecture-tests`): naming; one handler per request; handlers do not depend on the dispatcher or other handlers; query handlers do not use write repositories.
- Unit test per command handler: state changed, ID or result returned. Integration test per query handler: expected DTO, and `ChangeTracker.HasChanges()` is `false` afterwards (EF Core).
- DI test: build the provider with `ValidateOnBuild = true` and resolve every handler.
