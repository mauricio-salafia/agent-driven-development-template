---
name: error-handling
title: Error handling
area: practices
version: 1.0.0
target: skill
description: "Exception handling in .NET services and front ends: one global IExceptionHandler returning Problem Details, narrow catch blocks, logging once at the boundary and user-safe messages. Use when writing or reviewing try/catch code, error responses or error UI."
requires: []
conflicts: []
stages: [tech-spec, implement, code-review, tests]
detect: ["IExceptionHandler", "UseExceptionHandler", "AddProblemDetails", "ErrorBoundary"]
---

# Error handling

How unexpected faults are caught, logged and shown. Expected failures are covered by `result-pattern` when it is active.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `strategy` | How are expected failures reported? | exceptions / result-for-expected | exceptions (choose result-for-expected when `result-pattern` is active) |
| `front_end` | Which front end shows errors? | none / blazor / spa | none (API only) |

## Rules

- Register one global handler: a `sealed` class implementing `IExceptionHandler`, added with `AddExceptionHandler<T>()`, plus `AddProblemDetails()` and `app.UseExceptionHandler()` early in the pipeline.
- The handler writes an RFC 9457 Problem Details response through `IProblemDetailsService`: status 500 with a generic title, the `traceId`, and no exception message, type or stack trace (see `traceability`).
- Log each unhandled exception once, at the boundary, at `Error` level with the exception object; never log and rethrow in lower layers. From .NET 10 the middleware does not log exceptions that an `IExceptionHandler` handled, so the handler logs them; on .NET 8 and 9 the middleware logs them already.
- Catch only exceptions you can handle at that point: retry, fall back, translate or add context. Never catch `Exception` except in the global handler and at the top of background loops.
- Use exception filters (`catch (HttpRequestException ex) when (ex.StatusCode == HttpStatusCode.NotFound)`) instead of catching and rethrowing.
- Rethrow with `throw;`, never `throw ex;`. When translating, pass the original as `innerException`.
- Never swallow an exception: an empty `catch`, or one that only returns `null`, is a defect.
- Treat `OperationCanceledException` after the request was aborted as a client abort, not an error: never log it as an error (the middleware logs it at debug level and sets status 499).
- Throw the most specific built-in exception for programming errors (`ArgumentException`, `ArgumentNullException.ThrowIfNull`, `InvalidOperationException`); define custom exceptions only when a caller catches them.
- Background services catch, log and continue per work item, so one failure does not stop the host.
- (strategy=exceptions) Map each expected-failure exception type to one status code (400, 404, 409) in the global handler, with a stable `code` extension; never derive the status from the message text.
- (strategy=result-for-expected) Do not throw for validation, not found, conflict or business rule failures; return a Result (see `result-pattern`). Exceptions reaching the global handler always return 500.
- (front_end=blazor) Wrap page content in a narrowly scoped `<ErrorBoundary>` with an `<ErrorContent>` message and a retry that calls `Recover()`; keep the `blazor-error-ui` element.
- (front_end=spa) Wrap every API call so that network errors and Problem Details responses become a typed error, and show a message with a retry action; never show raw error text.
- Show recoverable errors next to the action that failed and keep the user's input (see `ux-design`).

## Review checklist

- [ ] No `catch (Exception)` outside the global handler or a background loop.
- [ ] No empty `catch`, no `throw ex;`, no log-and-rethrow.
- [ ] Error responses are Problem Details without exception details.
- [ ] Cancelled requests are not logged as errors.
- [ ] New UI paths show a user-safe message with a way to recover.

## Verification

- Integration test: an endpoint that throws returns 500 with `application/problem+json`, a `traceId` and no stack trace.
- Integration test: one log entry per unhandled exception, using `FakeLogger` (Microsoft.Extensions.Diagnostics.Testing).
- Analyzers: CA1031 (do not catch general exception types) and CA2200 (rethrow to preserve stack details) as warnings.
