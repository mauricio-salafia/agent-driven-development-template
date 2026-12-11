---
name: ddd
title: Domain-driven design
area: architecture
version: 1.0.0
target: skill
description: "Tactical domain-driven design with aggregates, entities, value objects, domain events, repositories and a ubiquitous language. Use when adding or changing domain types, business invariants, repositories or the application services that call the domain."
requires: []
conflicts: []
stages: [tech-spec, plan, implement, code-review, tests]
detect: ["AggregateRoot", "IAggregateRoot", "ValueObject", "IDomainEvent", "DomainEvent", "Domain"]
---

# Domain-driven design

How the domain model protects business invariants and speaks the language of the business.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `transaction_scope` | How many aggregates may one transaction change? | strict / pragmatic | strict (no lock contention between aggregates) |
| `id_style` | How are entity IDs typed? | strongly-typed / primitive | strongly-typed (IDs cannot be mixed up) |

## Rules

- Name types, methods and events with terms from the glossary in `.ai/project/overview.md`; add each new term to the glossary in the same change.
- Model each aggregate as a consistency boundary with one root; outside code reaches inner entities only through the root.
- Keep aggregates small: include only the data that one invariant must change atomically.
- Reference other aggregates by ID, never by object reference or navigation property.
- (transaction_scope=strict) Change one aggregate per transaction; update other aggregates in their own transaction from domain events (eventual consistency).
- (transaction_scope=pragmatic) Change several aggregates of one bounded context in a transaction only when the tech spec names the invariant that needs it; never across bounded contexts.
- Give entities an identity and compare them by identity.
- (id_style=strongly-typed) Type IDs as value objects, for example `readonly record struct OrderId(Guid Value)`.
- Make value objects immutable, compare them by value (`record` or `record struct`) and validate them on creation.
- Enforce invariants inside the aggregate: change state only through intention-revealing methods (`order.Ship()`); use `private set` or `init`, never public setters; expose collections as `IReadOnlyCollection<T>`.
- Validate every invariant in constructors or factory methods, so an invalid aggregate cannot exist.
- Raise domain events in the aggregate method that caused them, named in the past tense (`OrderShipped`), and dispatch them when the unit of work saves. Publish events that leave the bounded context as integration events (see `event-driven`, `outbox`).
- Create repositories only for aggregate roots, one per root, with collection-like methods (`GetByIdAsync`, `Add`); never return `IQueryable<T>`.
- Keep the domain layer free of infrastructure: no EF Core, HTTP, logging, serialisation or UI types; map persistence outside the domain.
- Application services load aggregates, call domain methods and save; they make no business decisions.
- Put logic that belongs to no single aggregate in a stateless domain service.

## Spec inputs

- Aggregates touched; new or changed invariants, each with the aggregate that enforces it.
- Domain events raised and handled, with their data.
- New glossary terms.

## Review checklist

- [ ] New or changed domain types have no public setters and no infrastructure dependencies.
- [ ] Aggregates reference other aggregates by ID only.
- [ ] Each transaction changes only as many aggregates as the configured rule allows.
- [ ] Repositories exist only for aggregate roots and return no `IQueryable<T>`.
- [ ] Application services contain no business rules.
- [ ] Names match the glossary, and new terms are added to it.

## Verification

- Architecture tests (see `architecture-tests`): the domain does not depend on infrastructure, `Microsoft.EntityFrameworkCore` or `Microsoft.AspNetCore`; domain types have no public setters; repository interfaces exist only for aggregate roots.
- Unit test per invariant: the method rejects the invalid change, and a valid change raises the expected domain event.
- Domain tests run without a database, container or web host.
