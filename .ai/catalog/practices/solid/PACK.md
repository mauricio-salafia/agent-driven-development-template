---
name: solid
title: SOLID principles
area: practices
version: 1.0.0
target: skill
description: "The five SOLID principles as checkable design rules with warning signs, plus limits that prevent over-engineering. Use when planning or reviewing new classes, interfaces, inheritance or changes that add behaviour to existing types."
requires: []
conflicts: []
stages: [plan, implement, code-review]
detect: []
---

# SOLID principles

Design rules for classes and interfaces in object-oriented code. Layering is in the architecture packs; DI wiring is in `dependency-injection`.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `interface_policy` | When does a class get an interface? | boundaries / every-service | boundaries (only where it pays off) |
| `dependency_limit` | Constructor dependencies that trigger an SRP review | 4 / 5 / 7 | 5 (common review threshold) |

## Rules

- **SRP.** Give each class one reason to change: one actor or concern. Split it when its dependencies form unrelated groups, when its name needs "And" or a vague suffix (`Manager`, `Helper`, `Utils`), or when unrelated changes keep touching it.
- **OCP.** Add a variant by adding a type (strategy, handler, polymorphic override), not by adding a case to a `switch` or `if` chain on a type code. One `switch` that maps external input to a type, at the edge, is fine.
- **LSP.** A subtype honours the whole contract of its base type or interface. Never throw `NotSupportedException` or `NotImplementedException` for a member of that contract, never require more of the input, and never guarantee less in the result.
- **LSP.** Do not inherit only to reuse code. Prefer composition; inherit only for a true "is a" relationship.
- **ISP.** Keep interfaces small and role-based, defined by what the client needs (`IOrderReader`, `IOrderWriter`), not by everything the implementation can do. Split an interface when its clients use disjoint subsets of it.
- **DIP.** High-level policy depends on abstractions it owns. Declare the interface next to its consumer (domain or application), and implement it in the outer layer (infrastructure).
- **DIP.** Never `new` an infrastructure dependency (database, HTTP, clock, file system) inside business logic; inject it.
- (interface_policy=boundaries) Create an interface only for an architectural boundary (I/O, external system, time, randomness) or when two real implementations exist. Inject other classes as concrete types.
- (interface_policy=every-service) Give every service registered in DI an interface; do not add interfaces to entities, value objects or DTOs.
- No speculative abstractions: no interface, base class, generic parameter, factory or extension point without a current second use or a boundary that needs it. Refactor when the second case arrives.
- Treat a class with more than {{dependency_limit}} constructor dependencies, or a method longer than one screen, as an SRP warning: justify it in the review or split it.

## Review checklist

- [ ] New or grown classes have one reason to change; no "And", `Manager` or `Helper` catch-alls.
- [ ] New variants are new types, not new branches on a type code.
- [ ] No subtype throws `NotSupportedException` for a base member or narrows its contract.
- [ ] New interfaces are small, owned by their consumer, and allowed by the interface policy.
- [ ] Business code does not create infrastructure objects directly.
- [ ] No abstraction exists without a current second use or a boundary.

## Verification

- Code review against the checklist; the plan names new abstractions and why each one exists.
- Architecture tests that business code does not reference infrastructure namespaces (see `architecture-tests`) (optional).
- Analyzers: CA1506 (avoid excessive class coupling) and CA1502 (avoid excessive complexity) as warnings (optional).
