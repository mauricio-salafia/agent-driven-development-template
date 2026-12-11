---
name: result-pattern
title: Result pattern
area: practices
version: 1.0.0
target: skill
description: "Return a Result instead of throwing for expected failures (validation, not found, conflict, business rules), with typed error codes and one mapping to HTTP Problem Details. Use when writing or reviewing application services, handlers or endpoints that can fail in expected ways."
requires: []
conflicts: []
stages: [tech-spec, plan, implement, code-review, tests]
detect: ["FluentResults", "ErrorOr", "Ardalis.Result", "OneOf", "Result<"]
---

# Result pattern

How expected failures travel from the domain to the caller without exceptions. Unexpected faults are handled as in `error-handling`.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `result_library` | Which Result type? | own / fluentresults / erroror / ardalis-result / oneof | own (small, no dependency, fits the error model below) |
| `business_rule_status` | HTTP status for a business rule violation | 422 / 409 / 400 | 422 (RFC 9110: request understood but cannot be processed) |

## Rules

- Return a Result for expected failures: invalid input, not found, conflict, business rule violation, operation not allowed. Throw only for unexpected faults (bugs, broken invariants, unavailable infrastructure).
- Never model the same failure both ways: a method that returns a Result does not throw for the failures it models, and callers do not wrap it in `try`/`catch` for them.
- Give every error a stable `Code` (`order.not_found`), a user-safe `Message` and a `Type` from a closed set: `Validation`, `NotFound`, `Conflict`, `BusinessRule`, `Forbidden`.
- Treat codes as API contract: never rename or reuse one; list them in the API documentation.
- Never ignore a returned Result. Check success before reading the value; never read the value of a failure.
- Propagate failures up unchanged, or map them to a higher-level error; never turn them into `null`, `default` or `false`.
- Keep Result and error types free of HTTP and framework types; they live in the domain or application layer.
- Map errors to HTTP in exactly one place (one extension method or filter) as RFC 9457 Problem Details: `Validation` → 400 with field errors (`ValidationProblemDetails`), `NotFound` → 404, `Conflict` → 409, `BusinessRule` → {{business_rule_status}}, `Forbidden` → 403. Add the code as the `code` extension member.
- Endpoints call that mapping; they never build error responses by hand.
- (result_library=own) Define one immutable `Result` and `Result<T>` plus an `Error(Code, Message, Type)` record; factory methods only, no public constructors.
- (result_library=fluentresults) Use `Result.Ok` / `Result.Fail` with one `Error` subclass per error type, and store the code with `WithMetadata("Code", ...)`.
- (result_library=erroror) Return `ErrorOr<T>` and create errors with `Error.Validation`, `Error.NotFound`, `Error.Conflict`, `Error.Forbidden` or `Error.Custom` (business rules), always passing `code`.
- (result_library=ardalis-result) Return `Result<T>` with `Result.Invalid`, `Result.NotFound`, `Result.Conflict` or `Result.Forbidden`; map with `Ardalis.Result.AspNetCore` (`ToMinimalApiResult` / `ToActionResult`) or the single mapping above, not both.
- (result_library=oneof) Return `OneOf<T, ...>` with one error type per case and handle every case with `Match` or `Switch`.

## Spec inputs

- For each operation: its expected failures, with code, type and HTTP status.

## Review checklist

- [ ] Expected failures return a Result; exceptions are used only for faults.
- [ ] No failure is both thrown and returned; no `try`/`catch` around modelled failures.
- [ ] Every returned Result is checked; no value is read from a failure.
- [ ] New errors have a stable code, a user-safe message and a type from the set.
- [ ] HTTP responses come from the single mapping and match the status table.

## Verification

- Unit tests: each expected failure returns the documented code and type, and does not throw.
- Integration tests: each error type produces the documented status and a Problem Details body with `code`.
- Code review: search the diff for ignored Results (a call whose Result is discarded).
