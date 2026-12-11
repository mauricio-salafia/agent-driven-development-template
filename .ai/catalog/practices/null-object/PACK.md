---
name: null-object
title: Null Object pattern
area: practices
version: 1.0.0
target: skill
description: "Null Objects for optional collaborators and empty collections instead of null, and when absence must stay visible instead. Use when a dependency is optional, when a member returns a collection, or when reviewing null checks."
requires: []
conflicts: []
stages: [implement, code-review, tests]
detect: ["NullLogger", "NullLoggerFactory", "Array.Empty", "Enumerable.Empty"]
---

# Null Object pattern

How to represent "nothing to do" without `null`, and when not to.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `empty_collection_syntax` | How are empty collections written in C#? | collection-expression / array-empty | collection-expression (C# 12+, shortest, no allocation for arrays) |
| `typescript` | Does the project contain TypeScript code? | yes / no | no (rule only needed with a TypeScript front end) |

## Rules

- Give an optional collaborator a Null Object instead of a nullable field and `if (x is not null)` checks. Use the built-in ones where they exist: `NullLogger<T>.Instance`, `NullLoggerFactory.Instance`, `Stream.Null`, `TextWriter.Null`.
- A Null Object implements the whole interface and is behaviour-neutral: no I/O, no side effects, no exceptions. It returns neutral values: empty collections, `false`, zero, `Task.CompletedTask`.
- A Null Object is stateless and `sealed`, with a private constructor and one `public static readonly` `Instance`. Register it as a singleton.
- Name it `Null` plus the interface name without the `I` (`NullNotificationSender`).
- Never return `null` for a collection; declare collection return types and properties as non-nullable.
- (empty_collection_syntax=collection-expression) Write empty collections as `[]`.
- (empty_collection_syntax=array-empty) Write empty collections as `Array.Empty<T>()` or `Enumerable.Empty<T>()`, never `new T[0]`.
- Do not use a Null Object when the caller must know about absence (lookup by ID, required configuration, a missing file). Return `T?` or a Result instead (see `result-pattern`).
- Do not use a Null Object to hide a failure or a missing required dependency. A required dependency that is not registered must fail at startup (see `dependency-injection`).
- Never use a Null Object for a security decision: no "allow all" authorizer, validator or permission checker as a default.
- Enable nullable reference types so that every remaining `null` is declared (`T?`) and checked.
- In tests, use the Null Object (for example `NullLogger<T>.Instance`) for collaborators whose behaviour the test does not assert, instead of a mock.
- (typescript=yes) In TypeScript, return `[]` rather than `undefined` or `null` for lists, and default optional callbacks to one shared no-op function.

## Review checklist

- [ ] Optional collaborators use a Null Object, not nullable fields with null checks.
- [ ] New Null Objects are stateless singletons without side effects or exceptions.
- [ ] No member that returns a collection can return `null`.
- [ ] Absence the caller must handle is `T?` or a Result, not a Null Object.
- [ ] No Null Object replaces a required dependency or a security check.

## Verification

- Unit test per Null Object: every member returns its neutral value and does not throw.
- Build with `<Nullable>enable</Nullable>` and `<WarningsAsErrors>nullable</WarningsAsErrors>`.
- Analyzer CA1825 (avoid zero-length array allocations) as a warning.
